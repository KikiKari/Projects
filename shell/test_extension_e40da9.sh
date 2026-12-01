#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "122d84d10f7986f126ce1652c71680ae29c11ba4fd3f0d8aad7347b99e252996", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "shell"}
# test_extension.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_extension.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_extension.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Test script ported from JavaScript to Bash 5

# Constants
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXTENSION="$ROOT/browser-extension"
MANIFEST_PATH="$EXTENSION/manifest.json"

# Check if files exist
if [[ ! -f "$MANIFEST_PATH" ]]; then
    echo "Missing manifest.json"
    exit 1
fi

# Read and parse manifest
MANIFEST=$(cat "$MANIFEST_PATH")
MANIFEST_VERSION=$(echo "$MANIFEST" | jq -r '.manifest_version')
VERSION=$(echo "$MANIFEST" | jq -r '.version')
PERMISSIONS=$(echo "$MANIFEST" | jq -r '.permissions[]')
HOST_PERMISSIONS=$(echo "$MANIFEST" | jq -r '.host_permissions[]')

# Assertions
if [[ "$MANIFEST_VERSION" != "3" ]]; then
    echo "Assertion failed: manifest_version should be 3"
    exit 1
fi

if [[ "$VERSION" != "0.8.2" ]]; then
    echo "Assertion failed: version should be 0.8.2"
    exit 1
fi

# Check permissions
if ! echo "$PERMISSIONS" | grep -q "sidePanel"; then
    echo "Assertion failed: permissions should include sidePanel"
    exit 1
fi

if ! echo "$PERMISSIONS" | grep -q "webRequest"; then
    echo "Assertion failed: permissions should include webRequest"
    exit 1
fi

if ! echo "$PERMISSIONS" | grep -q "tabCapture"; then
    echo "Assertion failed: permissions should include tabCapture"
    exit 1
fi

if echo "$PERMISSIONS" | grep -q "cookies"; then
    echo "Assertion failed: permissions should not include cookies"
    exit 1
fi

if echo "$PERMISSIONS" | grep -q "webRequestBlocking"; then
    echo "Assertion failed: permissions should not include webRequestBlocking"
    exit 1
fi

if echo "$PERMISSIONS" | grep -q "nativeMessaging"; then
    echo "Assertion failed: permissions should not include nativeMessaging"
    exit 1
fi

# Check host permissions
if ! echo "$HOST_PERMISSIONS" | grep -q "http://127.0.0.1/*"; then
    echo "Assertion failed: host_permissions should include http://127.0.0.1/*"
    exit 1
fi

if ! echo "$HOST_PERMISSIONS" | grep -q "http://localhost/*"; then
    echo "Assertion failed: host_permissions should include http://localhost/*"
    exit 1
fi

# Check content scripts
CONTENT_SCRIPTS=$(echo "$MANIFEST" | jq -r '.content_scripts[0].js[0]')
if [[ "$CONTENT_SCRIPTS" != "vendor-mpegts.js" ]]; then
    echo "Assertion failed: content_scripts[0].js[0] should be vendor-mpegts.js"
    exit 1
fi

# Check vendor files
MPEGTS_VENDOR_PATH="$EXTENSION/vendor-mpegts.js"
MPEGTS_LICENSE_PATH="$EXTENSION/vendor-mpegts.LICENSE.txt"
MPEGTS_NOTICE_PATH="$EXTENSION/vendor-mpegts.NOTICE.md"

if [[ ! -f "$MPEGTS_VENDOR_PATH" ]]; then
    echo "Assertion failed: vendor-mpegts.js should exist"
    exit 1
fi

if [[ ! -f "$MPEGTS_LICENSE_PATH" ]]; then
    echo "Assertion failed: vendor-mpegts.LICENSE.txt should exist"
    exit 1
fi

if [[ ! -f "$MPEGTS_NOTICE_PATH" ]]; then
    echo "Assertion failed: vendor-mpegts.NOTICE.md should exist"
    exit 1
fi

# Check SHA256 hash
MPEGTS_HASH=$(sha256sum "$MPEGTS_VENDOR_PATH" | cut -d' ' -f1 | tr '[:lower:]' '[:upper:]')
EXPECTED_HASH="0786F9AF6780822FF29240259A73B07ED7BC479BC44966E49418DD38213B8064"
if [[ "$MPEGTS_HASH" != "$EXPECTED_HASH" ]]; then
    echo "Assertion failed: SHA256 hash mismatch"
    exit 1
fi

# Check mobile bridge
MOBILE_BRIDGE_PATH="$ROOT/mobile-shared/webview-bridge.js"
if [[ ! -f "$MOBILE_BRIDGE_PATH" ]]; then
    echo "Assertion failed: mobile-shared/webview-bridge.js should exist"
    exit 1
fi

MOBILE_BRIDGE=$(cat "$MOBILE_BRIDGE_PATH")
if ! echo "$MOBILE_BRIDGE" | grep -q 'location.hostname !== "www.tiktok.com"'; then
    echo "Assertion failed: mobile bridge should contain location.hostname check"
    exit 1
fi

if echo "$MOBILE_BRIDGE" | grep -q "document.cookie"; then
    echo "Assertion failed: mobile bridge should not contain document.cookie"
    exit 1
fi

if ! echo "$MOBILE_BRIDGE" | grep -q "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"; then
    echo "Assertion failed: mobile bridge should contain QUICK_RECOVER_RELOAD_COOLDOWN_MS"
    exit 1
fi

if ! echo "$MOBILE_BRIDGE" | grep -q '"set-auto-reconnect"'; then
    echo "Assertion failed: mobile bridge should contain set-auto-reconnect"
    exit 1
fi

if ! echo "$MOBILE_BRIDGE" | grep -q '"set-limiter"'; then
    echo "Assertion failed: mobile bridge should contain set-limiter"
    exit 1
fi

# Check manifest files exist
RELATIVE_FILES=$(echo "$MANIFEST" | jq -r '.background.service_worker, .side_panel.default_path, .content_scripts[].js[]')
while IFS= read -r relative; do
    if [[ -n "$relative" ]]; then
        FILE_PATH="$EXTENSION/$relative"
        if [[ ! -f "$FILE_PATH" ]]; then
            echo "Missing manifest file: $relative"
            exit 1
        fi
    fi
done <<< "$RELATIVE_FILES"

# Check JavaScript files
SCRIPTS=()
while IFS= read -r -d '' script; do
    SCRIPTS+=("$script")
done < <(find "$EXTENSION" -maxdepth 1 -name "*.js" -print0)

for script in "${SCRIPTS[@]}"; do
    SCRIPT_NAME=$(basename "$script")
    SOURCE=$(cat "$script")
    
    # Skip specific checks that require Node.js functionality
    # In Bash, we can only do basic pattern checks
    if echo "$SOURCE" | grep -qE '\beval\s*\('; then
        echo "$SCRIPT_NAME contains eval()"
        exit 1
    fi
    
    if echo "$SOURCE" | grep -qE 'new\s+Function\s*\('; then
        echo "$SCRIPT_NAME contains new Function()"
        exit 1
    fi
    
    if echo "$SOURCE" | grep -qE '\.innerHTML\s*='; then
        echo "$SCRIPT_NAME assigns innerHTML"
        exit 1
    fi
done

# Note: Many JavaScript-specific tests are omitted as they require Node.js runtime
# The original test extensively tests JavaScript functionality that can't be
# easily ported to Bash without a JavaScript engine

echo "PASS: Basic manifest and file structure checks completed"
echo "Note: JavaScript functionality tests require Node.js runtime and are not executed in Bash"
