#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "2834442345b4ed6bc12804c49ec89142006b18b4d28995acfd4f894453eb55f6", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "shell"}
# test_mobile_bridge.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$script_dir/.." && pwd)"
bridge_path="$root/mobile-shared/webview-bridge.js"

src="$(cat "$bridge_path")"

# Syntaxprüfung (vm.Script): nur mit node möglich
if command -v node >/dev/null 2>&1; then
  node --check "$bridge_path"
fi

contains() {
  [[ "$src" == *"$1"* ]]
}

assert_contains() {
  if ! contains "$1"; then
    echo "Assertion failed: expected source to contain: $1" >&2
    exit 1
  fi
}

assert_not_contains() {
  if contains "$1"; then
    echo "Assertion failed: expected source NOT to contain: $1" >&2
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
if [[ -n "${TLC_IOS_ROOT:-}" ]]; then
  ios_root="${TLC_IOS_ROOT%/}"
  copies+=("$ios_root/mobile/ios/Resources/webview-bridge.js")
fi
android_parent="$(cd "$root/.." && pwd)"
copies+=("$android_parent/mobile/android/app/src/main/res/raw/webview_bridge.js")

for copy in "${copies[@]}"; do
  if [[ ! -f "$copy" ]]; then
    echo "Bridge copy drifted: $copy (missing)" >&2
    exit 1
  fi
  if ! cmp -s "$copy" "$bridge_path"; then
    echo "Bridge copy drifted: $copy" >&2
    exit 1
  fi
done

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
