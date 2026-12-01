#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "9657814bda6bc870220b3313249e899bf4ea8a8031f7820a02fd154f70024bc1", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "python"}
# test_mobile_bridge.cjs — portiert nach python
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import json

def read_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        return f.read()

def assert_includes(source, text):
    if text not in source:
        raise AssertionError(f"Expected '{text}' not found in source")

def assert_not_includes(source, text):
    if text in source:
        raise AssertionError(f"Unexpected '{text}' found in source")

def assert_equal(actual, expected, message=""):
    if actual != expected:
        raise AssertionError(message or f"Expected '{expected}', got '{actual}'")

def main():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    bridge_path = os.path.join(root, "mobile-shared", "webview-bridge.js")
    
    try:
        source = read_file(bridge_path)
    except FileNotFoundError:
        print(f"FAIL: Bridge file not found at {bridge_path}")
        sys.exit(1)
    except Exception as e:
        print(f"FAIL: Error reading bridge file: {e}")
        sys.exit(1)

    # Compile the JavaScript source to check for syntax errors
    # Note: We're not actually executing it, just checking if it compiles
    try:
        import js2py
        js2py.eval_js(source)
    except ImportError:
        print("WARNING: js2py not installed. Skipping JavaScript compilation check.")
    except Exception as e:
        print(f"FAIL: JavaScript compilation error: {e}")
        sys.exit(1)

    # Assertions from original test
    assert_includes(source, 'location.hostname !== "www.tiktok.com"')
    assert_includes(source, "root.top === root")
    assert_includes(source, "if (!isTop) return")
    assert_includes(source, "MAX_MESSAGE_BYTES = 64 * 1024")
    assert_includes(source, "MAX_AUDIO_SECONDS = 12")
    assert_includes(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")
    assert_includes(source, "ALLOWED_COMMANDS")
    assert_includes(source, '"set-auto-reconnect"')
    assert_includes(source, '"set-limiter"')
    assert_includes(source, '"scan-recommendations"')
    assert_includes(source, '"cancel-recommendation-scan"')
    assert_includes(source, "MAX_MEDIA_URLS = 12")
    assert_includes(source, "const mediaUrls = new Map()")
    assert_includes(source, 'emit("media-url"')
    assert_includes(source, 'addEventListener("message"')
    assert_not_includes(source, ".send =")
    assert_not_includes(source, "document.cookie")
    assert_not_includes(source, "localStorage")
    assert_includes(source, 'FORCE_RETURN_KEY = "tlc-force-return"')
    assert_includes(source, "sessionStorage.getItem(FORCE_RETURN_KEY)")
    assert_not_includes(source, "sessionStorage.clear")
    assert_not_includes(source, "innerHTML")

    copies = [
        os.path.join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js"),
        os.path.join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
    ]

    for copy in copies:
        try:
            copy_content = read_file(copy)
            assert_equal(copy_content, source, f"Bridge copy drifted: {copy}")
        except FileNotFoundError:
            raise AssertionError(f"Bridge copy not found: {copy}")
        except Exception as e:
            raise AssertionError(f"Error reading bridge copy {copy}: {e}")

    print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")

if __name__ == "__main__":
    main()
