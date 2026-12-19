#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "99e567370bc2e12d2baf0199bd5345db336008bb1d0b435fdbb640aa2482fd24", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "python"}
# test_mobile_bridge.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import os
import shutil
import subprocess
from pathlib import Path


def _check_js_syntax_fallback(path: Path) -> None:
    source = path.read_text(encoding="utf-8")
    stack = []
    i = 0
    n = len(source)
    state = "normal"
    while i < n:
        ch = source[i]
        nxt = source[i + 1] if i + 1 < n else ""
        if state == "normal":
            if ch == "/" and nxt == "/":
                state = "line_comment"
                i += 2
                continue
            if ch == "/" and nxt == "*":
                state = "block_comment"
                i += 2
                continue
            if ch in ("'", '"', "`"):
                state = ch
                i += 1
                continue
            if ch in "({[":
                stack.append(ch)
            elif ch in ")}]":
                if not stack:
                    raise SyntaxError(f"Unmatched closing delimiter {ch!r} at offset {i}")
                open_ch = stack.pop()
                if (open_ch, ch) not in (("(", ")"), ("{", "}"), ("[", "]")):
                    raise SyntaxError(f"Mismatched delimiter {open_ch!r} and {ch!r} at offset {i}")
            i += 1
        elif state == "line_comment":
            if ch == "\n":
                state = "normal"
            i += 1
        elif state == "block_comment":
            if ch == "*" and nxt == "/":
                state = "normal"
                i += 2
            else:
                i += 1
        else:
            if ch == "\\":
                i += 2
                continue
            if ch == state:
                state = "normal"
            i += 1
    if state in ("'", '"', "`"):
        raise SyntaxError(f"Unterminated string literal ({state})")
    if state == "block_comment":
        raise SyntaxError("Unterminated block comment")
    if stack:
        raise SyntaxError(f"Unclosed delimiter {stack[-1]!r}")


def check_js_syntax(path: Path) -> None:
    node = shutil.which("node")
    if node:
        subprocess.run([node, "--check", str(path)], check=True, capture_output=True, text=True)
    else:
        _check_js_syntax_fallback(path)


root = Path(__file__).resolve().parent.parent
bridge_path = root / "mobile-shared" / "webview-bridge.js"
source = bridge_path.read_text(encoding="utf-8")
check_js_syntax(bridge_path)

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

copies = [root.parent / "mobile" / "ios" / "Resources" / "webview-bridge.js"]
android_root = os.environ.get("TLC_ANDROID_ROOT")
if android_root:
    copies.append(
        Path(android_root)
        / "mobile"
        / "android"
        / "app"
        / "src"
        / "main"
        / "res"
        / "raw"
        / "webview_bridge.js"
    )

for copy in copies:
    copy_source = copy.read_text(encoding="utf-8")
    assert copy_source == source, f"Bridge copy drifted: {copy}"

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
