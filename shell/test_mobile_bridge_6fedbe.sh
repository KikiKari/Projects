#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "77d6c0c91fb3d54e3ec047476a1907e0c8bddc97fa09d07ec9a372d63ca1652b", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "shell"}
# test_mobile_bridge.cjs — portiert nach shell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Bestimme das Stammverzeichnis relativ zum Verzeichnis dieses Skripts
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
BRIDGE_PATH="$ROOT_DIR/mobile-shared/webview-bridge.js"

# Lies den Inhalt der Bridge-Datei
SOURCE=$(cat "$BRIDGE_PATH")

# Funktion zur Überprüfung, ob ein Text im Quellcode enthalten ist
assert_contains() {
  local text="$1"
  if ! echo "$SOURCE" | grep -qF "$text"; then
    echo "FEHLER: '$text' nicht gefunden in $BRIDGE_PATH" >&2
    exit 1
  fi
}

# Funktion zur Überprüfung, dass ein Text NICHT im Quellcode enthalten ist
assert_not_contains() {
  local text="$1"
  if echo "$SOURCE" | grep -qF "$text"; then
    echo "FEHLER: '$text' unerwartet gefunden in $BRIDGE_PATH" >&2
    exit 1
  fi
}

# Prüfe, ob bestimmte Zeichenketten im Quellcode enthalten sind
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

# Liste der Kopien, die überprüft werden sollen
COPY_PATHS=(
  "$ROOT_DIR/../mobile/ios/Resources/webview-bridge.js"
  "$ROOT_DIR/../mobile/android/app/src/main/res/raw/webview_bridge.js"
)

# Vergleiche jede Kopie mit dem Original
for COPY in "${COPY_PATHS[@]}"; do
  if [ ! -f "$COPY" ]; then
    echo "FEHLER: Kopie existiert nicht: $COPY" >&2
    exit 1
  fi

  COPY_CONTENT=$(cat "$COPY")
  if [ "$COPY_CONTENT" != "$SOURCE" ]; then
    echo "FEHLER: Bridge-Kopie abgewichen: $COPY" >&2
    exit 1
  fi
done

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
