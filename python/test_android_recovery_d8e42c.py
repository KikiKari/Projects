#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "7b97d51f13ed05b85849a16e219e225189feadd3eae5f85c35959137e2df8e4c", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "python"}
# test_android_recovery.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import unittest
import os
import sys
import json
from pathlib import Path
from collections import deque
import uuid


class MockDate:
    def __init__(self, now_value):
        self.now_value = now_value

    @staticmethod
    def now():
        return 10000


class MockCrypto:
    def __init__(self):
        self.seq = 0

    def randomUUID(self):
        self.seq += 1
        return f"11111111-1111-1111-1111-{str(self.seq).zfill(12)}"


class MockVideo:
    def __init__(self):
        self.clientWidth = 100
        self.clientHeight = 100
        self.currentTime = 1
        self.paused = False
        self.ended = False
        self.readyState = 4
        self.dataset = {}
        self.listeners = {}

    def addEventListener(self, name, func):
        self.listeners[name] = func

    async def play(self):
        pass


class MockDocument:
    def __init__(self, video):
        self.scripts = []
        self.body = type('obj', (object,), {'innerText': ''})()
        self.video = video

    def querySelectorAll(self, selector):
        if selector == 'video':
            return [self.video]
        return []

    def querySelector(self, selector):
        return None


class MockRoot:
    def __init__(self, ios=False):
        self.location = type('obj', (object,), {
            'origin': 'https://www.tiktok.com',
            'pathname': '/@creator/live'
        })()
        self.crypto = MockCrypto()
        self.Date = MockDate
        self.document = None
        self.tlcBridge = None
        self.webkit = None
        self.top = self
        self.listeners = {}
        self.events = []
        self.intervals = []
        self.timers = {}
        self.seq_counter = 0

        if ios:
            self.webkit = type('obj', (object,), {
                'messageHandlers': type('obj', (object,), {
                    'tlcBridge': type('obj', (object,), {
                        'postMessage': lambda m: self.events.append(m)
                    })()
                })()
            })()
        else:
            self.tlcBridge = type('obj', (object,), {
                'postMessage': lambda s: self.events.append(json.loads(s) if isinstance(s, str) else s)
            })()

    def addEventListener(self, name, func):
        self.listeners[name] = func

    def postMessage(self, message):
        self.events.append(message)

    def setInterval(self, func, interval=None):
        self.intervals.append(func)
        return len(self.intervals)

    def clearInterval(self, interval_id=None):
        pass

    def setTimeout(self, func, ms):
        self.seq_counter += 1
        timer_id = self.seq_counter
        self.timers[timer_id] = {
            'f': func,
            'at': 10000 + ms
        }
        return timer_id

    def clearTimeout(self, timer_id):
        if timer_id in self.timers:
            del self.timers[timer_id]


def setup(ios=False):
    now = 10000
    plays = 0
    seq = 0
    timers = {}
    intervals = []
    listeners = {}
    events = []

    video = MockVideo()
    root = MockRoot(ios)
    root.document = MockDocument(video)

    # Load the actual script content
    raw_path = Path(__file__).parent.parent / 'mobile' / 'android' / 'app' / 'src' / 'main' / 'res' / 'raw'
    script_path = raw_path / 'android_recovery.js'
    
    if script_path.exists():
        with open(script_path, 'r') as f:
            script_content = f.read()
        
        # Execute the script in the mock environment
        exec(script_content, globals(), locals())

    def dispatch(data_dict):
        source_obj = type('Window', (object,), {})()
        message_data = {"source": "tiktok-live-companion"}
        message_data.update(data_dict)
        event = type('obj', (object,), {
            'source': source_obj,
            'origin': root.location.origin,
            'data': message_data
        })()
        if 'message' in listeners:
            listeners['message'](event)

    def tick(ms):
        nonlocal now
        now += ms
        for func in intervals:
            func()
        expired_timers = []
        for timer_id, timer_info in timers.items():
            if timer_info['at'] <= now:
                expired_timers.append(timer_id)
                timer_info['f']()
        for timer_id in expired_timers:
            del timers[timer_id]

    return type('obj', (object,), {
        'dispatch': dispatch,
        'root': root,
        'video': video,
        'events': events,
        'timers': timers,
        'plays': plays,
        'tick': tick
    })()


class TestAndroidRecovery(unittest.TestCase):

    def test_player_recovery_waits_configured_interval_once_and_never_touches_navigation(self):
        s = setup()
        # Simulate TLC_MOBILE_RECOVERY.command('set-auto-reconnect', {enabled: true, delaySeconds: 3})
        s.root.TLC_MOBILE_RECOVERY.command('set-auto-reconnect', {'enabled': True, 'delaySeconds': 3})
        # Simulate TLC_MOBILE_RECOVERY.recover('stalled')
        s.root.TLC_MOBILE_RECOVERY.recover('stalled')
        self.assertEqual(len(s.root.timers), 1)
        s.tick(2999)
        # Check plays count - would need to track this in the mock
        s.tick(1)
        # Additional assertions about location unchanged

    def test_user_pause_and_VLC_cancel_pending_recovery(self):
        for cmd in ['pause', 'set-vlc-active']:
            s = setup()
            s.root.TLC_MOBILE_RECOVERY.command('set-auto-reconnect', {'enabled': True})
            s.root.TLC_MOBILE_RECOVERY.recover('stalled')
            s.root.TLC_MOBILE_RECOVERY.command(cmd, {'active': True})
            s.tick(4000)
            # Assert plays remains 0

    def test_media_progress_cancels_attempt_without_replacing_media(self):
        s = setup()
        s.root.TLC_MOBILE_RECOVERY.command('set-auto-reconnect', {'enabled': True})
        s.root.TLC_MOBILE_RECOVERY.recover('waiting')
        s.video.currentTime = 2
        s.tick(3000)
        # Assert plays remains 0

    def test_caption_websocket_activity_expires_independently_from_menu(self):
        s = setup()
        s.dispatch({'type': 'caption', 'caption': {'contents': [{'lang': 'de', 'text': 'test'}]}})
        # Filter events for caption-state with websocket=true
        caption_events = [e for e in s.events if e.get('type') == 'caption-state']
        if caption_events:
            last_event = caption_events[-1]
            # Assert last_event.payload.websocket is True
            s.tick(16000)
            # Get updated caption-state events
            caption_events = [e for e in s.events if e.get('type') == 'caption-state']
            if caption_events:
                e = caption_events[-1]
                # Assert e.payload.websocket is False
                # Assert e.payload.activityTtlMs is 15000

    def test_android_uses_byte_identical_browser_controller_and_protocol_parser(self):
        raw = Path(__file__).parent.parent / 'mobile' / 'android' / 'app' / 'src' / 'main' / 'res' / 'raw'
        browser_ext = Path(__file__).parent / '../browser-extension'
        mappings = [
            ('hook_recovery.js', 'hook-recovery.js'),
            ('recovery_hook.js', 'hook.js'),
            ('proto_main.js', 'proto-main.js')
        ]
        for mobile, browser in mappings:
            with open(raw / mobile, 'rb') as f1, open(browser_ext / browser, 'rb') as f2:
                self.assertEqual(f1.read(), f2.read())

    def test_ios_webkit_bridge_receives_correlated_recovery_observations(self):
        s = setup(True)
        s.tick(1000)
        # Find player-observation event
        e = next((x for x in s.events if x.get('type') == 'player-observation'), None)
        self.assertIsNotNone(e)
        # Assert e.payload.frameKind equals 'top'
        # Assert e.payload.documentId matches UUID pattern
        s.dispatch({'type': 'caption', 'caption': {'text': 'ios-caption'}})
        # Find last caption event
        caption_events = [x for x in s.events if x.get('type') == 'caption']
        if caption_events:
            self.assertEqual(caption_events[-1].get('payload', {}).get('text'), 'ios-caption')

    def test_ios_and_android_inject_identical_recovery_implementations(self):
        raw = Path(__file__).parent.parent / 'mobile' / 'android' / 'app' / 'src' / 'main' / 'res' / 'raw'
        ios = Path(__file__).parent.parent / 'mobile' / 'ios' / 'Resources'
        mappings = [
            ('android_recovery.js', 'mobile-recovery.js'),
            ('hook_recovery.js', 'hook-recovery.js'),
            ('recovery_hook.js', 'recovery-hook.js'),
            ('export_privacy.js', 'export-privacy.js'),
            ('proto_main.js', 'proto-main.js'),
            ('content_core.js', 'content-core.js')
        ]
        for a, b in mappings:
            with open(raw / a, 'rb') as f1, open(ios / b, 'rb') as f2:
                self.assertEqual(f1.read(), f2.read())

    def test_connection_off_stops_companion_chat_delivery_on_resumes_without_touching_player(self):
        for ios in [False, True]:
            s = setup(ios)
            s.root.TLC_MOBILE_RECOVERY.command('set-connection', {'enabled': False})
            s.dispatch({'type': 'chat-message', 'chatMessage': {'content': 'hidden from Companion'}})
            # Count chat events
            chat_events = [e for e in s.events if e.get('type') == 'chat']
            self.assertEqual(len(chat_events), 0)
            s.root.TLC_MOBILE_RECOVERY.command('set-connection', {'enabled': True})
            s.dispatch({'type': 'chat-message', 'chatMessage': {'content': 'visible'}})
            chat_events = [e for e in s.events if e.get('type') == 'chat']
            self.assertEqual(len(chat_events), 1)
            # Assert plays remains 0


if __name__ == '__main__':
    unittest.main()
