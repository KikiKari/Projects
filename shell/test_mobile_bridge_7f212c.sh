#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "7910e19546d179e563ece817bf2b998903679d0b1e276ff23fc733e5fb431b61", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "shell"}
# test_mobile_bridge.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Bestimme das Stammverzeichnis relativ zum aktuellen Skriptverzeichnis
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && cd .. && pwd)"
bridge_path="$root/mobile-shared/webview-bridge.js"

# Lese den Inhalt der Bridge-Datei
source=$(<"$bridge_path")

# Funktion zur Überprüfung, ob ein Text einen bestimmten Teil enthält
contains() {
    local haystack="$1"
    local needle="$2"
    if [[ "$haystack" == *"$needle"* ]]; then
        return 0
    else
        return 1
    fi
}

# Funktion zur Überprüfung, ob ein Text einen bestimmten Teil nicht enthält
not_contains() {
    local haystack="$1"
    local needle="$2"
    if [[ "$haystack" != *"$needle"* ]]; then
        return 0
    else
        return 1
    fi
}

# Prüfe, ob bestimmte Zeichenketten im Quelltext enthalten sind
contains "$source" 'location.hostname !== "www.tiktok.com"' || { echo "FAIL: location check missing"; exit 1; }
contains "$source" "root.top === root" || { echo "FAIL: top frame check missing"; exit 1; }
contains "$source" "if (!isTop) return" || { echo "FAIL: early return for non-top missing"; exit 1; }
contains "$source" "MAX_MESSAGE_BYTES = 64 * 1024" || { echo "FAIL: message size limit missing"; exit 1; }
contains "$source" "MAX_AUDIO_SECONDS = 12" || { echo "FAIL: audio duration limit missing"; exit 1; }
contains "$source" "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400" || { echo "FAIL: cooldown constant missing"; exit 1; }
contains "$source" "ALLOWED_COMMANDS" || { echo "FAIL: allowed commands list missing"; exit 1; }
contains "$source" '"set-auto-reconnect"' || { echo "FAIL: set-auto-reconnect command missing"; exit 1; }
contains "$source" '"set-limiter"' || { echo "FAIL: set-limiter command missing"; exit 1; }
contains "$source" '"scan-recommendations"' || { echo "FAIL: scan-recommendations command missing"; exit 1; }
contains "$source" '"cancel-recommendation-scan"' || { echo "FAIL: cancel-recommendation-scan command missing"; exit 1; }
contains "$source" "MAX_MEDIA_URLS = 12" || { echo "FAIL: max media URLs constant missing"; exit 1; }
contains "$source" "const mediaUrls = new Map()" || { echo "FAIL: mediaUrls map missing"; exit 1; }
contains "$source" 'emit("media-url"' || { echo "FAIL: emit media-url missing"; exit 1; }
contains "$source" 'addEventListener("message"' || { echo "FAIL: message event listener missing"; exit 1; }

# Prüfe, ob bestimmte unerwünschte Zeichenketten NICHT enthalten sind
not_contains "$source" ".send =" || { echo "FAIL: .send found but should be absent"; exit 1; }
not_contains "$source" "document.cookie" || { echo "FAIL: document.cookie found but should be absent"; exit 1; }
not_contains "$source" "localStorage" || { echo "FAIL: localStorage found but should be absent"; exit 1; }
contains "$source" 'FORCE_RETURN_KEY = "tlc-force-return"' || { echo "FAIL: FORCE_RETURN_KEY missing"; exit 1; }
contains "$source" 'sessionStorage.getItem(FORCE_RETURN_KEY)' || { echo "FAIL: sessionStorage getItem usage missing"; exit 1; }
not_contains "$source" "sessionStorage.clear" || { echo "FAIL: sessionStorage.clear found but should be absent"; exit 1; }
not_contains "$source" "innerHTML" || { echo "FAIL: innerHTML found but should be absent"; exit 1; }

# Liste der Kopien, die überprüft werden sollen
declare -a copies=(
    "$root/../mobile/ios/Resources/webview-bridge.js"
    "$root/../mobile/android/app/src/main/res/raw/webview_bridge.js"
)

# Vergleiche jede Kopie mit dem Original
for copy in "${copies[@]}"; do
    if [[ ! -f "$copy" ]]; then
        echo "FAIL: Bridge copy not found: $copy"
        exit 1
    fi
    copy_content=$(<"$copy")
    if [[ "$copy_content" != "$source" ]]; then
        echo "FAIL: Bridge copy drifted: $copy"
        exit 1
    fi
done

echo "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
