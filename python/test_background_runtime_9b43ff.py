#!/usr/bin/env python3.12
# abstraction-provenance: {"artifact_sha256": "650b017c9413a564dbf924d39b73c5ddb373f5fbb920819560cc5fb5d20809ae", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "python"}
# test_background_runtime.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import asyncio
import copy
import datetime
import json
import pathlib
import re
import time
import unittest
import uuid
from dataclasses import dataclass
from typing import Any, Callable, Dict, List, Optional, Set, Tuple, Union
from unittest.mock import AsyncMock, MagicMock, patch

# Mock the core and export-privacy modules since they're not ported
class MockCore:
    @staticmethod
    def new_embed_session(handle: str, creator: str, started_at_ms: int) -> Dict:
        return {
            "phase": "loading",
            "handle": handle,
            "creator": creator,
            "startedAtMs": started_at_ms,
            "attempt": 1,
            "nextAttemptAtMs": None,
            "reason": None
        }

    @staticmethod
    def advance_embed_session(session: Dict, observation: Dict, now: int) -> Dict:
        status = observation["status"]
        document_id = observation["documentId"]
        document_started_at_ms = observation["documentStartedAtMs"]
        
        if session["phase"] == "cancelled":
            return {"session": session, "action": "none"}
        
        if document_started_at_ms <= session["startedAtMs"]:
            return {"session": session, "action": "none"}
        
        if status == "playing":
            return {"session": {**session, "phase": "playing", "nextAttemptAtMs": None}, "action": "none"}
        
        if status in ["login-required", "ended", "awaiting-gesture"]:
            return {"session": {**session, "nextAttemptAtMs": None}, "action": "none"}
        
        if status in ["server-error", "unavailable"]:
            if session["phase"] == "loading":
                next_attempt = now + (2 ** session["attempt"]) * 1000
                if session["attempt"] >= 3:
                    return {"session": {**session, "phase": "failed", "reason": "max-attempts"}, "action": "none"}
                return {"session": {**session, "phase": "retry-wait", "nextAttemptAtMs": next_attempt, "attempt": session["attempt"] + 1}, "action": "none"}
            
            if session["phase"] == "retry-wait" and now >= session["nextAttemptAtMs"]:
                return {"session": {**session, "phase": "loading"}, "action": "reload"}
        
        return {"session": session, "action": "none"}

    @staticmethod
    def classify_embed_observation(observation: Dict) -> str:
        if observation.get("text"):
            text = observation["text"]
            if "Server error" in text:
                return "server-error"
            if "LIVE is unavailable" in text:
                return "unavailable"
            if "Melde dich an" in text:
                return "login-required"
        if observation.get("playing") and observation.get("readyState") == 4:
            return "playing"
        if observation.get("paused") and observation.get("readyState") == 4:
            return "awaiting-gesture"
        return "unknown"

    @staticmethod
    def media_recovery_reason(video: Optional[Dict], context: Optional[Dict] = None) -> str:
        if not video:
            return ""
        if context and context.get("userPaused"):
            return ""
        if video.get("error"):
            return "video-error"
        if video.get("ended"):
            return "video-ended"
        if video.get("paused") and not context.get("graceElapsed", True):
            return "video-paused"
        if not video.get("paused") and video.get("readyState", 0) < 4:
            return "video-not-ready"
        return ""

    @staticmethod
    def observe_caption_source(sources: Optional[Dict], caption: Dict, now: int) -> Dict:
        if sources is None:
            sources = {"websocket": {"active": False, "lastObservedAtUtc": None}, "dom": {"active": False, "lastObservedAtUtc": None}, "metadata": {"present": False, "open": None}}
        
        source_type = "websocket" if caption.get("method") == "WebcastCaptionMessage" else "dom"
        sources[source_type] = {"active": True, "lastObservedAtUtc": datetime.datetime.fromtimestamp(now/1000).isoformat()}
        return sources

    @staticmethod
    def summarize_caption_sources(sources: Dict, now: int) -> Dict:
        result = {"observed": False}
        for source_type in ["websocket", "dom"]:
            if sources.get(source_type, {}).get("lastObservedAtUtc"):
                last_observed = datetime.datetime.fromisoformat(sources[source_type]["lastObservedAtUtc"]).timestamp() * 1000
                if now - last_observed <= 15000:
                    result["observed"] = True
                    break
        return result

class MockExportPrivacy:
    @staticmethod
    def debug_entry(entry: Dict) -> Dict:
        sanitized = copy.deepcopy(entry)
        if "detail" in sanitized:
            for key in list(sanitized["detail"].keys()):
                if "private" in key.lower() or any(secret in str(sanitized["detail"][key]).lower() for secret in ["secret", "password", "token"]):
                    sanitized["detail"][key] = "[REDACTED]"
        return sanitized

    @staticmethod
    def diagnostic_report(report: Dict) -> Dict:
        sanitized = copy.deepcopy(report)
        # Remove sensitive fields
        for key in list(sanitized.keys()):
            if any(secret in key.lower() for secret in ["private", "secret", "password", "token"]):
                del sanitized[key]
        
        # Sanitize URLs
        if "media" in sanitized:
            for media_item in sanitized["media"]:
                if "url" in media_item:
                    media_item["url"] = MockExportPrivacy.url(media_item["url"])
        
        return sanitized

    @staticmethod
    def url(url_str: str) -> Optional[str]:
        try:
            from urllib.parse import urlparse
            parsed = urlparse(url_str)
            if parsed.scheme in ["data", "blob"]:
                return None
            return f"{parsed.scheme}://{parsed.netloc}"
        except:
            return None

core = MockCore()
export_privacy = MockExportPrivacy()

class TestBackgroundRuntime(unittest.IsolatedAsyncioTestCase):
    async def test_0PE_170_startup_retry_backs_off_caps_at_three_attempts_and_ignores_stale_documents(self):
        state = core.new_embed_session("test", "creator", 1000)
        
        def observe(now, status, document_id="a", document_started_at_ms=1000):
            nonlocal state
            result = core.advance_embed_session(state, {"status": status, "documentId": document_id, "documentStartedAtMs": document_started_at_ms}, now)
            state = result["session"]
            return result["action"]
        
        self.assertEqual(observe(2000, "server-error"), "none")
        self.assertEqual(state["nextAttemptAtMs"], 4000)
        self.assertEqual(observe(3999, "server-error"), "none")
        self.assertEqual(observe(4000, "server-error"), "reload")
        self.assertEqual(state["attempt"], 2)
        self.assertEqual(observe(5000, "playing"), "none")
        self.assertEqual(state["phase"], "loading")
        observe(6000, "unavailable", "b", 4500)
        self.assertEqual(state["nextAttemptAtMs"], 10000)
        self.assertEqual(observe(10000, "unavailable", "b", 4500), "reload")
        observe(11000, "server-error", "c", 10500)
        self.assertEqual(state["phase"], "failed")
        self.assertEqual(state["attempt"], 3)
        self.assertEqual(observe(100000, "server-error", "c", 10500), "none")

    async def test_0PE_170_playback_before_retry_cancels_it_while_login_ended_gesture_never_reload(self):
        def observation(status):
            return {"status": status, "documentId": "a", "documentStartedAtMs": 1000}
        
        initial = core.new_embed_session("test", "creator", 1000)
        waiting = core.advance_embed_session(initial, observation("server-error"), 2000)["session"]
        recovered = core.advance_embed_session(waiting, observation("playing"), 3000)
        self.assertEqual(recovered["session"]["phase"], "playing")
        self.assertEqual(recovered["session"]["nextAttemptAtMs"], None)
        
        for status in ["login-required", "ended", "awaiting-gesture"]:
            result = core.advance_embed_session(waiting, observation(status), 6000)
            self.assertEqual(result["action"], "none")
            self.assertEqual(result["session"]["nextAttemptAtMs"], None)
        
        self.assertEqual(core.advance_embed_session({**initial, "phase": "cancelled"}, observation("server-error"), 100000)["action"], "none")
        self.assertEqual(core.classify_embed_observation({"text": "Server error"}), "server-error")
        self.assertEqual(core.classify_embed_observation({"text": "LIVE is unavailable"}), "unavailable")
        self.assertEqual(core.classify_embed_observation({"text": "Melde dich an für das vollständige Erlebnis"}), "login-required")
        self.assertEqual(core.classify_embed_observation({"playing": True, "readyState": 4}), "playing")
        self.assertEqual(core.classify_embed_observation({"paused": True, "readyState": 4}), "awaiting-gesture")

    async def test_0PE_177_percentage_reaches_content_and_persists_only_after_successful_activation(self):
        async def tab_reply_activated(*args):
            return {"activated": True}
        
        w = await self.create_worker(tab_reply=tab_reply_activated)
        await w["send"]("TLC_PLAYER_ACTION", 7, {"action": "set-limiter", "enabled": True, "strength": 75})
        self.assertEqual(w["sent"][-1]["strength"], 75)
        self.assertEqual(w["local"].get("tlc-settings", {}).get("limiterStrength"), 75)
        
        async def tab_reply_rejected(*args):
            return {"activated": False, "reason": "AudioWorklet unavailable"}
        
        rejected = await self.create_worker(local=w["local"], tab_reply=tab_reply_rejected)
        await rejected["send"]("TLC_PLAYER_ACTION", 7, {"action": "set-limiter", "enabled": True, "strength": 100})
        self.assertEqual(rejected["local"].get("tlc-settings", {}).get("limiterStrength"), 75)
        
        await w["send"]("TLC_PLAYER_ACTION", 7, {"action": "set-limiter", "enabled": True, "thresholdDbfs": -30})
        self.assertEqual(w["local"].get("tlc-settings", {}).get("limiterStrength"), 100)

    async def test_0PE_170_worker_wake_restores_active_Embed_deadlines_without_another_navigation(self):
        session_data = {
            "tlc-embed-7": {"phase": "loading", "startedAtMs": 1000},
            "tlc-embed-8": {"phase": "playing", "startedAtMs": 1000},
            "tlc-embed-9": {"phase": "retry-wait", "startedAtMs": -100000}
        }
        w = await self.create_worker(now=5000, session=session_data)
        await asyncio.sleep(0)  # Equivalent to setImmediate
        self.assertEqual(w["alarms"].get("tlc-embed-deadline-7", {}).get("when"), 91000)
        self.assertFalse("tlc-embed-deadline-8" in w["alarms"])
        self.assertEqual(w["alarms"].get("tlc-embed-deadline-9", {}).get("when"), 5001)
        self.assertEqual(len(w["tab_actions"]), 0)

    async def test_0PE_170_restored_expired_session_terminates_cancelled_session_stays_cancelled(self):
        initial = core.new_embed_session("restart-test", "creator", 1000)
        tabs = [{"id": 7, "url": "https://www.tiktok.com/embed/live/@creator"}]
        session_data = {"tlc-embed-7": initial, "tlc-embed-8": {**initial, "phase": "cancelled"}}
        w = await self.create_worker(now=95000, tabs=tabs, session=session_data)
        await asyncio.sleep(0)
        await w["fire_alarm"]("tlc-embed-deadline-7")
        self.assertEqual(w["session"]["tlc-embed-7"]["phase"], "failed")
        self.assertEqual(w["session"]["tlc-embed-7"]["reason"], "timeout")
        self.assertFalse("tlc-embed-deadline-7" in w["alarms"])
        self.assertFalse("tlc-embed-deadline-8" in w["alarms"])
        await w["fire_alarm"]("tlc-embed-deadline-8")
        self.assertEqual(w["session"]["tlc-embed-8"]["phase"], "cancelled")
        self.assertEqual(len(w["tab_actions"]), 0)

    async def test_0PE_167_explicit_user_pause_suppresses_media_recovery_without_hiding_genuine_failures_after_resume(self):
        video = {"paused": True, "readyState": 4, "error": None, "ended": False}
        self.assertEqual(core.media_recovery_reason(video, {"userPaused": True}), "")
        self.assertEqual(core.media_recovery_reason(video), "video-paused")
        self.assertEqual(core.media_recovery_reason({**video, "paused": False}), "")
        self.assertEqual(core.media_recovery_reason({**video, "error": {}}), "video-error")
        self.assertEqual(core.media_recovery_reason({**video, "ended": True}), "video-ended")
        self.assertEqual(core.media_recovery_reason({**video, "paused": False, "readyState": 1}), "video-not-ready")
        self.assertEqual(core.media_recovery_reason(video, {"graceElapsed": False}), "")
        self.assertEqual(core.media_recovery_reason(None), "")

    async def test_0PE_170_missing_playback_times_out_on_observations_and_stale_or_invalid_observations_do_nothing(self):
        state = core.new_embed_session("test", "creator", 1000)
        observation = {"status": "waiting", "documentId": "a", "documentStartedAtMs": 1000}
        self.assertEqual(core.advance_embed_session(state, observation, 15999)["session"]["phase"], "loading")
        self.assertEqual(core.advance_embed_session(state, observation, 16000)["session"]["phase"], "retry-wait")
        self.assertEqual(core.advance_embed_session(state, observation, 91000)["session"]["phase"], "failed")
        
        for invalid in [{**observation, "status": "unknown"}, {**observation, "documentStartedAtMs": 999}]:
            result = core.advance_embed_session(state, invalid, 16000)
            self.assertEqual(result["session"], state)
            self.assertEqual(result["action"], "none")

    async def test_0PE_172_unknown_report_keys_malformed_URL_protocols_and_unknown_metadata_values_fail_closed(self):
        input_data = {
            "raw": {"password": "PRIVATE-KEY"},
            "cookie": "PRIVATE-COOKIE",
            "media": [{"url": "data:PRIVATE-PAYLOAD", "source": "PRIVATE-SOURCE"}],
            "components": {"captions": {"sources": ["PRIVATE-SOURCE"], "languages": ["PRIVATE-LANGUAGE"], "unknown": "PRIVATE-CONTENT"}}
        }
        result = export_privacy.diagnostic_report(input_data)
        result_str = json.dumps(result)
        self.assertNotIn("PRIVATE-", result_str)
        self.assertIsNone(export_privacy.url("not a url"))
        self.assertIsNone(export_privacy.url("blob:https://example.com/private"))

    async def create_worker(self, seed: Optional[Dict] = None) -> Dict:
        if seed is None:
            seed = {}
        
        clock = {"now": seed.get("now", int(time.time() * 1000))}
        
        class TestDate(datetime.datetime):
            @classmethod
            def now(cls):
                return datetime.datetime.fromtimestamp(clock["now"] / 1000)
        
        session = copy.deepcopy(seed.get("session", {}))
        local = copy.deepcopy(seed.get("local", {}))
        sent = []
        broadcasts = []
        browser_tabs = {tab["id"]: copy.deepcopy(tab) for tab in seed.get("tabs", [])}
        tab_actions = []
        next_tab_id = 100
        listeners = {}
        alarms = {}
        
        async def storage_get(data, key=None):
            if key is None:
                return copy.deepcopy(data)
            return {key: copy.deepcopy(data.get(key))}
        
        async def storage_set(data, patch):
            data.update(copy.deepcopy(patch))
        
        async def storage_remove(data, key):
            if key in data:
                del data[key]
        
        chrome = {
            "alarms": {
                "onAlarm": MagicMock(add_listener=lambda fn: listeners.setdefault("alarm", fn)),
                "create": AsyncMock(side_effect=lambda name, info: alarms.update({name: copy.deepcopy(info)})),
                "clear": AsyncMock(side_effect=lambda name: alarms.pop(name, None))
            },
            "storage": {
                "session": MagicMock(
                    get=AsyncMock(side_effect=lambda key=None: storage_get(session, key)),
                    set=AsyncMock(side_effect=lambda patch: storage_set(session, patch)),
                    remove=AsyncMock(side_effect=lambda key: storage_remove(session, key))
                ),
                "local": MagicMock(
                    get=AsyncMock(side_effect=lambda key=None: storage_get(local, key)),
                    set=AsyncMock(side_effect=lambda patch: storage_set(local, patch)),
                    remove=AsyncMock(side_effect=lambda key: storage_remove(local, key))
                )
            },
            "sidePanel": {
                "setPanelBehavior": AsyncMock(),
                "setOptions": AsyncMock()
            },
            "runtime": {
                "onInstalled": MagicMock(add_listener=lambda fn: listeners.setdefault("installed", fn)),
                "onStartup": MagicMock(add_listener=lambda fn: listeners.setdefault("startup", fn)),
                "onMessage": MagicMock(add_listener=lambda fn: listeners.setdefault("message", fn)),
                "getManifest": lambda: {"version": "0.8.2"},
                "getURL": lambda name: f"chrome-extension://test/{name}",
                "sendMessage": AsyncMock(side_effect=lambda message: broadcasts.append(copy.deepcopy(message)))
            },
            "tabs": {
                "onUpdated": MagicMock(add_listener=lambda fn: listeners.setdefault("updated", fn)),
                "onRemoved": MagicMock(add_listener=lambda fn: listeners.setdefault("removed", fn)),
                "get": AsyncMock(side_effect=lambda id: copy.deepcopy(browser_tabs.get(id))),
                "create": AsyncMock(side_effect=lambda options: self._tab_create(browser_tabs, tab_actions, next_tab_id, options)),
                "update": AsyncMock(side_effect=lambda id, options: self._tab_update(browser_tabs, tab_actions, seed.get("failNavigation"), id, options)),
                "remove": AsyncMock(side_effect=lambda id: self._tab_remove(browser_tabs, tab_actions, id)),
                "reload": AsyncMock(side_effect=lambda id: self._tab_reload(browser_tabs, tab_actions, id)),
                "sendMessage": AsyncMock(side_effect=lambda id, message: self._tab_send_message(sent, seed.get("tabReply"), id, message))
            },
            "scripting": {"executeScript": AsyncMock(return_value=[])},
            "webRequest": {"onBeforeRequest": MagicMock(add_listener=lambda fn: listeners.setdefault("request", fn))}
        }
        
        async def send_message(type, tab_id, extra=None):
            if extra is None:
                extra = {}
            message = {"type": type, "tabId": tab_id, **extra}
            response = await chrome["tabs"]["sendMessage"](tab_id, message)
            return response
        
        return {
            "context": {"chrome": chrome, "core": core, "export_privacy": export_privacy},
            "send": send_message,
            "session": session,
            "local": local,
            "sent": sent,
            "broadcasts": broadcasts,
            "browser_tabs": browser_tabs,
            "tab_actions": tab_actions,
            "clock": clock,
            "alarms": alarms,
            "fire_alarm": lambda name: listeners.get("alarm", lambda: None)({"name": name})
        }

    def _tab_create(self, browser_tabs, tab_actions, next_tab_id, options):
        tab = {"id": next_tab_id, **copy.deepcopy(options)}
        browser_tabs[tab["id"]] = tab
        tab_actions.append({"action": "create", **tab})
        return copy.deepcopy(tab)

    def _tab_update(self, browser_tabs, tab_actions, fail_navigation, id, options):
        if id not in browser_tabs:
            raise ValueError("Tab not found")
        if fail_navigation and fail_navigation(id, options):
            raise ValueError("Navigation failed")
        browser_tabs[id].update(copy.deepcopy(options))
        tab_actions.append({"action": "update", "id": id, **copy.deepcopy(options)})
        return copy.deepcopy(browser_tabs[id])

    def _tab_remove(self, browser_tabs, tab_actions, id):
        if id in browser_tabs:
            del browser_tabs[id]
        tab_actions.append({"action": "remove", "id": id})

    def _tab_reload(self, browser_tabs, tab_actions, id):
        if id not in browser_tabs:
            raise ValueError("Tab not found")
        tab_actions.append({"action": "reload", "id": id})

    def _tab_send_message(self, sent, tab_reply, id, message):
        sent.append({"id": id, **copy.deepcopy(message)})
        if tab_reply:
            return tab_reply(id, message)
        if message.get("type") == "TLC_RECOVERY_PREFLIGHT":
            return {"shouldReload": True}
        return {}

if __name__ == "__main__":
    unittest.main()
