#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "f100b97c8b1da15f64367c64f0c9717d45603285fd54d2aba9c4510e6686bb15", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "shell"}
# test_mobile_bridge.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$script_dir/.." && pwd)"
bridge_path="$root/mobile-shared/webview-bridge.js"

# Syntaxprüfung analog zu new vm.Script(source, { filename: bridgePath })
node --check "$bridge_path"

assert_contains() {
  local needle="$1"
  if ! grep -Fq -- "$needle" "$bridge_path"; then
    echo "Assertion failed: expected source to contain: $needle" >&2
    exit 1
  fi
}

assert_not_contains() {
  local needle="$1"
  if grep -Fq -- "$needle" "$bridge_path"; then
    echo "Assertion failed: expected source NOT to contain: $needle" >&2
    exit 1
  fi
}

assert_contains 'location.hostname !== "www.tiktok.com"'
assert_contains 'root.top === root'
assert_contains 'if (!isTop) return'
assert_contains 'MAX_MESSAGE_BYTES = 64 * 1024'
assert_contains 'MAX_AUDIO_SECONDS = 12'
assert_contains 'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400'
assert_contains 'ALLOWED_COMMANDS'
assert_contains '"set-auto-reconnect"'
assert_contains '"set-limiter"'
assert_contains '"scan-recommendations"'
assert_contains '"cancel-recommendation-scan"'
assert_contains 'MAX_MEDIA_URLS = 12'
assert_contains 'const mediaUrls = new Map()'
assert_contains 'emit("media-url"'
assert_contains 'addEventListener("message"'
assert_not_contains '.send ='
assert_not_contains 'document.cookie'
assert_not_contains 'localStorage'
assert_contains 'FORCE_RETURN_KEY = "tlc-force-return"'
assert_contains 'sessionStorage.getItem(FORCE_RETURN_KEY)'
assert_not_contains 'sessionStorage.clear'
assert_not_contains 'innerHTML'

copies=()
copies+=("$root/../mobile/ios/Resources/webview-bridge.js")
if [[ -n "${TLC_ANDROID_ROOT:-}" ]]; then
  copies+=("$TLC_ANDROID_ROOT/mobile/android/app/src/main/res/raw/webview_bridge.js")
fi

for copy in "${copies[@]}"; do
  if [[ ! -f "$copy" ]]; then
    echo "Bridge copy missing: $copy" >&2
    exit 1
  fi
  if ! cmp -s "$copy" "$bridge_path"; then
    echo "Bridge copy drifted: $copy" >&2
    exit 1
  fi
done

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
