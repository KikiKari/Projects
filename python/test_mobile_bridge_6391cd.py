#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "284acc0e457da690ab5b5dd16016ddff5b105b4badac4b43d69aeb3d553d7fd4", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "python"}
# test_mobile_bridge.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

import os
import subprocess
from pathlib import Path


def assert_ok(condition, message=None):
    if not condition:
        raise AssertionError(message or "Assertion failed")


def assert_strict_equal(actual, expected, message=None):
    if actual != expected:
        raise AssertionError(message or f"{actual!r} != {expected!r}")


root = Path(__file__).resolve().parent.parent
bridge_path = root / "mobile-shared" / "webview-bridge.js"
source = bridge_path.read_text(encoding="utf-8")

# Syntaxprüfung wie new vm.Script(source, { filename: bridgePath })
syntax_check = subprocess.run(
    [
        "node",
        "-e",
        "new (require('vm').Script)(require('fs').readFileSync(0, 'utf8'), { filename: process.argv[1] });",
        str(bridge_path),
    ],
    input=source,
    text=True,
    encoding="utf-8",
    capture_output=True,
)
if syntax_check.returncode != 0:
    raise SyntaxError(syntax_check.stderr.strip() or f"Syntax error in {bridge_path}")

assert_ok('location.hostname !== "www.tiktok.com"' in source)
assert_ok("root.top === root" in source)
assert_ok("if (!isTop) return" in source)
assert_ok("MAX_MESSAGE_BYTES = 64 * 1024" in source)
assert_ok("MAX_AUDIO_SECONDS = 12" in source)
assert_ok("QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400" in source)
assert_ok("ALLOWED_COMMANDS" in source)
assert_ok('"set-auto-reconnect"' in source)
assert_ok('"set-limiter"' in source)
assert_ok('"scan-recommendations"' in source)
assert_ok('"cancel-recommendation-scan"' in source)
assert_ok("MAX_MEDIA_URLS = 12" in source)
assert_ok("const mediaUrls = new Map()" in source)
assert_ok('emit("media-url"' in source)
assert_ok('addEventListener("message"' in source)
assert_ok(".send =" not in source)
assert_ok("document.cookie" not in source)
assert_ok("localStorage" not in source)
assert_ok('FORCE_RETURN_KEY = "tlc-force-return"' in source)
assert_ok("sessionStorage.getItem(FORCE_RETURN_KEY)" in source)
assert_ok("sessionStorage.clear" not in source)
assert_ok("innerHTML" not in source)

copies = []
ios_root = os.environ.get("TLC_IOS_ROOT")
if ios_root:
    copies.append(
        Path(
            os.path.normpath(
                os.path.join(
                    ios_root,
                    "mobile",
                    "ios",
                    "Resources",
                    "webview-bridge.js",
                )
            )
        )
    )
copies.append(
    Path(
        os.path.normpath(
            os.path.join(
                root,
                "..",
                "mobile",
                "android",
                "app",
                "src",
                "main",
                "res",
                "raw",
                "webview_bridge.js",
            )
        )
    )
)

for copy in copies:
    assert_strict_equal(
        copy.read_text(encoding="utf-8"),
        source,
        f"Bridge copy drifted: {copy}",
    )

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
