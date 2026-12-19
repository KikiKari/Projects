#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "6ef32a777690ddedbaaecb448550044a7539b7230a9ee2596519d38430fb6628", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "shell"}
# test_mobile_bridge.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$script_dir/.." && pwd)"
bridge_path="$root/mobile-shared/webview-bridge.js"

node --check "$bridge_path"

assert_contains() {
  local needle="$1"
  if ! grep -Fq -- "$needle" "$bridge_path"; then
    echo "Assertion failed: expected to contain: $needle" >&2
    exit 1
  fi
}

assert_not_contains() {
  local needle="$1"
  if grep -Fq -- "$needle" "$bridge_path"; then
    echo "Assertion failed: expected NOT to contain: $needle" >&2
    exit 1
  fi
}

assert_contains 'location.hostname !== "www.tiktok.com"'
assert_contains "root.top === root"
assert_contains "if (!isTop) return"
assert_contains "MAX_MESSAGE_BYTES = 64 * 1024"
assert_contains "MAX_AUDIO_SECONDS = 12"
assert_contains "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"
assert_contains "ALLOWED_COMMANDS"
assert_contains '"set-auto-reconnect"'
assert_contains '"set-limiter"'
assert_contains '"scan-recommendations"'
assert_contains '"cancel-recommendation-scan"'
assert_contains "MAX_MEDIA_URLS = 12"
assert_contains "const mediaUrls = new Map()"
assert_contains 'emit("media-url"'
assert_contains 'addEventListener("message"'
assert_not_contains ".send ="
assert_not_contains "document.cookie"
assert_not_contains "localStorage"
assert_contains 'FORCE_RETURN_KEY = "tlc-force-return"'
assert_contains "sessionStorage.getItem(FORCE_RETURN_KEY)"
assert_not_contains "sessionStorage.clear"
assert_not_contains "innerHTML"

default_base="$(dirname "$root")"
ios_base="${TLC_IOS_ROOT:-$default_base}"
android_base="${TLC_ANDROID_ROOT:-$default_base}"

copies=(
  "$ios_base/mobile/ios/Resources/webview-bridge.js"
  "$android_base/mobile/android/app/src/main/res/raw/webview_bridge.js"
)

for copy in "${copies[@]}"; do
  if ! cmp -s "$copy" "$bridge_path"; then
    echo "Bridge copy drifted: $copy" >&2
    exit 1
  fi
done

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
