#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "097f85e5d7815379cb7ef153a3867f53a6eaf28803b113626edf0306a19a29da", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "python"}
# test_android_recovery.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

import json
import os
from pathlib import Path
import re
import subprocess
import unittest


ROOT = Path(__file__).resolve().parent.parent
ANDROID_ROOT = Path(
    os.environ.get("TLC_ANDROID_ROOT", str(ROOT))
) / "mobile/android/app/src/main/res/raw"
BROWSER_ROOT = Path(
    os.environ.get("TLC_BROWSER_ROOT", str(ROOT))
) / "plugin-source/browser-extension"
IOS_ROOT = Path(
    os.environ.get("TLC_IOS_ROOT", str(ROOT))
) / "mobile/ios/Resources"


NODE_HARNESS = r"""
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

const input = JSON.parse(fs.readFileSync(0, 'utf8'));
const raw = input.raw;
let now = 10000, plays = 0, seq = 0;
const timers = new Map(), intervals = [];
const listeners = {}, events = [];
const video = {
  clientWidth: 100,
  clientHeight: 100,
  currentTime: 1,
  paused: false,
  ended: false,
  readyState: 4,
  dataset: {},
  addEventListener(n, f) { listeners[n] = f; },
  play: async () => { plays++; },
  textTracks: []
};
const root = {
  location: { origin: 'https://www.tiktok.com', pathname: '/@creator/live' },
  crypto: {
    randomUUID: () =>
      `11111111-1111-1111-1111-${String(++seq).padStart(12, '0')}`
  },
  Date: class extends Date {
    static now() { return now; }
  },
  document: {
    addEventListener(n, f) { listeners[n] = f; },
    scripts: [],
    body: { innerText: '' },
    querySelectorAll: s => s === 'video' ? [video] : [],
    querySelector: () => null
  },
  tlcBridge: { postMessage: s => events.push(JSON.parse(s)) },
  addEventListener(n, f) { listeners[n] = f; },
  postMessage(m) { events.push(m); },
  setInterval: f => { intervals.push(f); return intervals.length; },
  clearInterval() {},
  setTimeout: (f, ms) => {
    const id = ++seq;
    timers.set(id, { f, at: now + ms });
    return id;
  },
  clearTimeout: id => timers.delete(id)
};

if (input.ios) {
  delete root.tlcBridge;
  root.webkit = {
    messageHandlers: {
      tlcBridge: { postMessage: m => events.push(m) }
    }
  };
}

root.top = root;
vm.runInNewContext(
  fs.readFileSync(path.join(raw, 'android_recovery.js'), 'utf8'),
  root
);

function dispatch(data) {
  listeners.message({
    source: vm.runInNewContext('globalThis', root),
    origin: root.location.origin,
    data: { source: 'tiktok-live-companion', ...data }
  });
}

function tick(ms) {
  now += ms;
  for (const f of intervals) f();
  for (const [id, timer] of [...timers]) {
    if (timer.at <= now) {
      timers.delete(id);
      timer.f();
    }
  }
}

for (const action of input.actions) {
  switch (action.type) {
    case 'command':
      root.TLC_MOBILE_RECOVERY.command(action.name, action.payload || {});
      break;
    case 'recover':
      root.TLC_MOBILE_RECOVERY.recover(action.reason);
      break;
    case 'dispatch':
      dispatch(action.data);
      break;
    case 'set-video-time':
      video.currentTime = action.value;
      break;
    case 'tick':
      tick(action.ms);
      break;
  }
}

process.stdout.write(JSON.stringify({
  events,
  timerCount: timers.size,
  plays,
  pathname: root.location.pathname
}));
"""


def run_scenario(actions, ios=False):
    result = subprocess.run(
        ["node", "-e", NODE_HARNESS],
        input=json.dumps(
            {"raw": str(ANDROID_ROOT), "ios": ios, "actions": actions}
        ),
        text=True,
        capture_output=True,
        check=True,
    )
    return json.loads(result.stdout)


def command(name, payload=None):
    return {"type": "command", "name": name, "payload": payload or {}}


def dispatch(data):
    return {"type": "dispatch", "data": data}


def tick(milliseconds):
    return {"type": "tick", "ms": milliseconds}


class AndroidRecoveryTests(unittest.TestCase):
    def test_player_recovery_waits_configured_interval_once_and_never_touches_navigation(self):
        result = run_scenario([
            command("set-auto-reconnect", {"enabled": True, "delaySeconds": 3}),
            {"type": "recover", "reason": "stalled"},
            tick(2999),
            tick(1),
        ])
        self.assertEqual(result["plays"], 1)
        self.assertEqual(result["pathname"], "/@creator/live")

    def test_user_pause_and_vlc_cancel_pending_recovery(self):
        for cmd in ("pause", "set-vlc-active"):
            with self.subTest(command=cmd):
                result = run_scenario([
                    command("set-auto-reconnect", {"enabled": True}),
                    {"type": "recover", "reason": "stalled"},
                    command(cmd, {"active": True}),
                    tick(4000),
                ])
                self.assertEqual(result["plays"], 0)

    def test_media_progress_cancels_attempt_without_replacing_media(self):
        result = run_scenario([
            command("set-auto-reconnect", {"enabled": True}),
            {"type": "recover", "reason": "waiting"},
            {"type": "set-video-time", "value": 2},
            tick(3000),
        ])
        self.assertEqual(result["plays"], 0)

    def test_caption_websocket_activity_expires_independently_from_menu(self):
        result = run_scenario([
            dispatch({
                "type": "caption",
                "caption": {"contents": [{"lang": "de", "text": "test"}]},
            }),
            tick(16000),
        ])
        states = [event for event in result["events"] if event.get("type") == "caption-state"]
        self.assertTrue(states[-2]["payload"]["websocket"])
        self.assertFalse(states[-1]["payload"]["websocket"])
        self.assertEqual(states[-1]["payload"]["activityTtlMs"], 15000)

    def test_android_uses_byte_identical_browser_controller_and_protocol_parser(self):
        for mobile, browser in (
            ("hook_recovery.js", "hook-recovery.js"),
            ("recovery_hook.js", "hook.js"),
            ("proto_main.js", "proto-main.js"),
        ):
            with self.subTest(mobile=mobile):
                self.assertEqual(
                    (ANDROID_ROOT / mobile).read_bytes(),
                    (BROWSER_ROOT / browser).read_bytes(),
                )

    def test_ios_webkit_bridge_receives_correlated_recovery_observations(self):
        result = run_scenario([
            tick(1000),
            dispatch({"type": "caption", "caption": {"text": "ios-caption"}}),
        ], ios=True)
        observations = [
            event for event in result["events"]
            if event.get("type") == "player-observation"
        ]
        self.assertTrue(observations)
        observation = observations[0]
        self.assertEqual(observation["payload"]["frameKind"], "top")
        self.assertRegex(
            observation["payload"]["documentId"],
            re.compile(r"^[a-f0-9-]{36}$"),
        )
        captions = [event for event in result["events"] if event.get("type") == "caption"]
        self.assertEqual(captions[-1]["payload"]["text"], "ios-caption")

    def test_ios_and_android_inject_identical_recovery_implementations(self):
        for android, ios in (
            ("android_recovery.js", "mobile-recovery.js"),
            ("hook_recovery.js", "hook-recovery.js"),
            ("recovery_hook.js", "recovery-hook.js"),
            ("export_privacy.js", "export-privacy.js"),
            ("proto_main.js", "proto-main.js"),
            ("content_core.js", "content-core.js"),
        ):
            with self.subTest(android=android):
                self.assertEqual(
                    (ANDROID_ROOT / android).read_bytes(),
                    (IOS_ROOT / ios).read_bytes(),
                )

    def test_connection_off_stops_companion_chat_delivery_and_on_resumes_without_touching_player(self):
        for ios in (False, True):
            with self.subTest(ios=ios):
                result = run_scenario([
                    command("set-connection", {"enabled": False}),
                    dispatch({
                        "type": "chat-message",
                        "chatMessage": {"content": "hidden from Companion"},
                    }),
                    command("set-connection", {"enabled": True}),
                    dispatch({
                        "type": "chat-message",
                        "chatMessage": {"content": "visible"},
                    }),
                ], ios=ios)
                chats = [event for event in result["events"] if event.get("type") == "chat"]
                self.assertEqual(len(chats), 1)
                self.assertEqual(result["plays"], 0)


if __name__ == "__main__":
    unittest.main()
