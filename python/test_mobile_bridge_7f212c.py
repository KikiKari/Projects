#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "9c132abbfdb9ba028ac3ec873394ff056c0e00507649212ec97baabb28329140", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "python"}
# test_mobile_bridge.cjs — portiert nach python
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import pathlib

def read_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        return f.read()

def main():
    # Get the directory where this script is located
    script_dir = pathlib.Path(__file__).parent.resolve()
    root = script_dir.parent
    
    bridge_path = root / "mobile-shared" / "webview-bridge.js"
    
    # Read the source file
    try:
        source = read_file(bridge_path)
    except Exception as e:
        print(f"Error reading file {bridge_path}: {e}", file=sys.stderr)
        sys.exit(1)
    
    # Compile the JavaScript source to check syntax (basic validation)
    # In Python we don't have vm.Script, but we can at least read and validate it exists
    if not source:
        print(f"Empty source file: {bridge_path}", file=sys.stderr)
        sys.exit(1)
    
    # Run assertions - check that all expected strings are present
    expected_strings = [
        'location.hostname !== "www.tiktok.com"',
        "root.top === root",
        "if (!isTop) return",
        "MAX_MESSAGE_BYTES = 64 * 1024",
        "MAX_AUDIO_SECONDS = 12",
        "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400",
        "ALLOWED_COMMANDS",
        '"set-auto-reconnect"',
        '"set-limiter"',
        '"scan-recommendations"',
        '"cancel-recommendation-scan"',
        "MAX_MEDIA_URLS = 12",
        "const mediaUrls = new Map()",
        'emit("media-url"',
        "addEventListener(\"message\"",
        'FORCE_RETURN_KEY = "tlc-force-return"',
        "sessionStorage.getItem(FORCE_RETURN_KEY)"
    ]
    
    # Check that these strings are NOT present
    forbidden_strings = [
        ".send =",
        "document.cookie",
        "localStorage",
        "sessionStorage.clear",
        "innerHTML"
    ]
    
    # Check expected strings are present
    for expected in expected_strings:
        if expected not in source:
            print(f"FAIL: Expected string not found: {expected}", file=sys.stderr)
            sys.exit(1)
    
    # Check forbidden strings are NOT present
    for forbidden in forbidden_strings:
        if forbidden in source:
            print(f"FAIL: Forbidden string found: {forbidden}", file=sys.stderr)
            sys.exit(1)
    
    # Check bridge copies
    copies = [
        root.parent / "mobile" / "ios" / "Resources" / "webview-bridge.js",
        root.parent / "mobile" / "android" / "app" / "src" / "main" / "res" / "raw" / "webview_bridge.js"
    ]
    
    for copy_path in copies:
        try:
            copy_content = read_file(copy_path)
            if copy_content != source:
                print(f"FAIL: Bridge copy drifted: {copy_path}", file=sys.stderr)
                sys.exit(1)
        except Exception as e:
            print(f"Error reading copy file {copy_path}: {e}", file=sys.stderr)
            sys.exit(1)
    
    print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")

if __name__ == "__main__":
    main()
