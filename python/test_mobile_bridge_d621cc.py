#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "dae2259e5d743ee9cc30991d0fe107dc3f585f73129d1fd1bcf915322cc21f3e", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "python"}
# test_mobile_bridge.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import os
import subprocess
from pathlib import Path

script_dir = Path(__file__).resolve().parent
root = (script_dir / "..").resolve()
bridge_path = root / "mobile-shared" / "webview-bridge.js"
source = bridge_path.read_text(encoding="utf-8")

# Syntax check equivalent to new vm.Script(source, { filename: bridgePath })
subprocess.run(["node", "--check", str(bridge_path)], check=True)

assert 'location.hostname !== "www.tiktok.com"' in source
assert "root.top === root" in source
assert "if (!isTop) return" in source
assert "MAX_MESSAGE_BYTES = 64 * 1024" in source
assert "MAX_AUDIO_SECONDS = 12" in source
assert "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400" in source
assert "ALLOWED_COMMANDS" in source
assert '"set-auto-reconnect"' in source
assert '"set-limiter"' in source
assert '"scan-recommendations"' in source
assert '"cancel-recommendation-scan"' in source
assert "MAX_MEDIA_URLS = 12" in source
assert "const mediaUrls = new Map()" in source
assert 'emit("media-url"' in source
assert 'addEventListener("message"' in source
assert ".send =" not in source
assert "document.cookie" not in source
assert "localStorage" not in source
assert 'FORCE_RETURN_KEY = "tlc-force-return"' in source
assert "sessionStorage.getItem(FORCE_RETURN_KEY)" in source
assert "sessionStorage.clear" not in source
assert "innerHTML" not in source

default_base = root.parent
ios_base = os.environ.get("TLC_IOS_ROOT") or str(default_base)
android_base = os.environ.get("TLC_ANDROID_ROOT") or str(default_base)

for copy in [
    Path(ios_base) / "mobile" / "ios" / "Resources" / "webview-bridge.js",
    Path(android_base) / "mobile" / "android" / "app" / "src" / "main" / "res" / "raw" / "webview_bridge.js",
]:
    assert copy.read_text(encoding="utf-8") == source, f"Bridge copy drifted: {copy}"

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
