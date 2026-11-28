#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "e4b4e23cf5c68f51b9b51b309cff377228e41467f5f2481e5a6ebebd72ef0942", "source_sha256": "b01e2f07edfb8ddf536da2b96f6dbfe6fbd2dc368e850cf39570a33b70b84102", "target_language": "shell"}
# package_artifacts.py — portiert nach shell
# Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/package_artifacts.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Globale Variablen
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$ROOT")"

# Ausschlussmuster fuer Dateien/Verzeichnisse
EXCLUDED_PARTS=("__pycache__" ".gradle" ".kotlin" ".cxx" "build" "DerivedData" "xcuserdata" "Pods")
EXCLUDED_EXTENSIONS=(".pyc" ".aar")

# Funktion zur Pruefung, ob ein Pfad ausgeschlossen ist
is_excluded() {
    local path="$1"
    local part

    # Pruefe auf ausgeschlossene Teile im Pfad
    for part in "${EXCLUDED_PARTS[@]}"; do
        if [[ "$path" == *"/$part/"* ]] || [[ "$path" == */"$part" ]]; then
            return 0
        fi
    done

    # Pruefe auf ausgeschlossene Dateiendungen
    for ext in "${EXCLUDED_EXTENSIONS[@]}"; do
        if [[ "$path" == *"$ext" ]]; then
            return 0
        fi
    done

    return 1
}

# Funktion zum Hinzufuegen eines Verzeichnisbaums zu einem ZIP-Archiv
add_tree() {
    local archive="$1"
    local source="$2"
    local prefix="${3:-}"

    # Finde alle Dateien rekursiv
    find "$source" -type f | while read -r file; do
        # Pruefe Ausschlusskriterien
        if is_excluded "$file"; then
            continue
        fi

        # Berechne relativen Pfad
        local relative_path="${file#$source/}"
        
        # Fuege Praefix hinzu falls vorhanden
        if [[ -n "$prefix" ]]; then
            relative_path="$prefix/$relative_path"
        fi

        # Setze spezielle Rechte fuer gradlew
        local mode="644"
        if [[ "$(basename "$file")" == "gradlew" ]]; then
            mode="755"
        fi

        # Fuege Datei zum ZIP hinzu mit festem Datum
        zip --quiet --junk-paths --compression-method deflate \
            --compression-level 9 --external-attr "0100$mode" \
            --absolute-timestamps \
            --timestamp 315532800 \  # 1980-01-01 00:00:00 UTC
            "$archive" "$file"
    done
}

# Standardwerte
OUTPUT_DIR=""
ANDROID_APK=""
ANDROID_SOURCE="$PROJECT_ROOT/mobile/android"
IOS_SOURCE="$PROJECT_ROOT/mobile/ios"
NATIVE_SHARED_SOURCE="$PROJECT_ROOT/mobile/shared"

# Argumente parsen
while [[ $# -gt 0 ]]; do
    case $1 in
        --output-dir)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        --android-apk)
            ANDROID_APK="$2"
            shift 2
            ;;
        --android-source)
            ANDROID_SOURCE="$2"
            shift 2
            ;;
        --ios-source)
            IOS_SOURCE="$2"
            shift 2
            ;;
        --native-shared-source)
            NATIVE_SHARED_SOURCE="$2"
            shift 2
            ;;
        *)
            echo "Unbekanntes Argument: $1" >&2
            exit 1
            ;;
    esac
done

# Validierung der erforderlichen Argumente
if [[ -z "$OUTPUT_DIR" ]]; then
    echo "Fehler: --output-dir ist erforderlich" >&2
    exit 1
fi

# Erstelle Ausgabeverzeichnis
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(realpath "$OUTPUT_DIR")"

# Lese Version aus manifest.json
VERSION=$(jq -r '.version' "$ROOT/browser-extension/manifest.json")

# Definiere Artefaktpfade
EXTENSION_ZIP="$OUTPUT_DIR/tiktok-live-companion-extension-$VERSION.zip"
PLUGIN_ZIP="$OUTPUT_DIR/tiktok-live-companion-plugin-$VERSION.zip"
SERVICE_ZIP="$OUTPUT_DIR/tiktok-live-companion-service-$VERSION.zip"
IOS_SOURCE_ZIP="$OUTPUT_DIR/tiktok-live-companion-ios-$VERSION-source.zip"
ANDROID_SOURCE_ZIP="$OUTPUT_DIR/tiktok-live-companion-android-$VERSION-source.zip"
ANDROID_APK_PATH="$OUTPUT_DIR/tiktok-live-companion-android-$VERSION.apk"
EXTENSION_DIR="$OUTPUT_DIR/tiktok-live-companion-extension-$VERSION"
CHECKSUM_FILE="$OUTPUT_DIR/tiktok-live-companion-$VERSION-SHA256.txt"

# Validierung der Extension-Verzeichnishierarchie
if [[ "$(dirname "$EXTENSION_DIR")" != "$OUTPUT_DIR" ]]; then
    echo "Fehler: Refusing to package outside the requested output directory" >&2
    exit 1
fi

# Loesche bestehendes Extension-Verzeichnis
if [[ -d "$EXTENSION_DIR" ]]; then
    rm -rf "$EXTENSION_DIR"
fi

# Kopiere Browser-Erweiterungsverzeichnis
cp -r "$ROOT/browser-extension" "$EXTENSION_DIR"
cp -r "$ROOT/companion-service" "$EXTENSION_DIR/companion-service"

# Erstelle Windows-Batchdatei
cat > "$EXTENSION_DIR/Sprachdienst-reparieren.cmd" << 'EOF'
@echo off
call "%~dp0companion-service\Sprachdienst-reparieren.cmd"
EOF

# Erstelle package.json
jq -n --arg version "$VERSION" '{
    name: "tiktok-live-companion-extension-package",
    private: true,
    version: $version,
    scripts: {
        setup: "npm --prefix companion-service run setup --",
        start: "npm --prefix companion-service start",
        test: "npm --prefix companion-service test"
    }
}' > "$EXTENSION_DIR/package.json"

# Erstelle Extension-ZIP
rm -f "$EXTENSION_ZIP"
cd "$EXTENSION_DIR"
zip -r "$EXTENSION_ZIP" . -q

# Erstelle Plugin-ZIP
rm -f "$PLUGIN_ZIP"
cd "$ROOT"
zip -r "$PLUGIN_ZIP" . -q -x "*/.*" "*/__pycache__/*" "*.pyc" "*.aar" "*/build/*" "*/.gradle/*" "*/.kotlin/*" "*/.cxx/*" "*/DerivedData/*" "*/xcuserdata/*" "*/Pods/*"

# Erstelle Service-ZIP
rm -f "$SERVICE_ZIP"
cd "$ROOT/companion-service"
zip -r "$SERVICE_ZIP" . -q -x "*/.*" "*/__pycache__/*" "*.pyc"

# Validiere Quellverzeichnisse
if [[ ! -d "$IOS_SOURCE" ]] || [[ ! -d "$ANDROID_SOURCE" ]]; then
    echo "Fehler: --ios-source und --android-source muessen auf existierende Verzeichnisse zeigen" >&2
    exit 1
fi

# Validiere gemeinsame native Quellen
if [[ ! -f "$NATIVE_SHARED_SOURCE/native/tlc_peak_limiter.h" ]]; then
    echo "Fehler: Shared native limiter source is required for both mobile source packages" >&2
    exit 1
fi

# Erstelle iOS-Quell-ZIP
rm -f "$IOS_SOURCE_ZIP"
cd "$(dirname "$IOS_SOURCE")"
zip -r "$IOS_SOURCE_ZIP" "$(basename "$IOS_SOURCE")" -q -x "*/.*" "*/__pycache__/*" "*.pyc" "*.aar" "*/build/*" "*/.gradle/*" "*/.kotlin/*" "*/.cxx/*" "*/DerivedData/*" "*/xcuserdata/*" "*/Pods/*"
cd "$NATIVE_SHARED_SOURCE"
zip -r "$IOS_SOURCE_ZIP" . -q -x "*/.*" "*/__pycache__/*" "*.pyc" --prefix shared/

# Erstelle Android-Quell-ZIP
rm -f "$ANDROID_SOURCE_ZIP"
cd "$(dirname "$ANDROID_SOURCE")"
zip -r "$ANDROID_SOURCE_ZIP" "$(basename "$ANDROID_SOURCE")" -q -x "*/.*" "*/__pycache__/*" "*.pyc" "*.aar" "*/build/*" "*/.gradle/*" "*/.kotlin/*" "*/.cxx/*"
cd "$NATIVE_SHARED_SOURCE"
zip -r "$ANDROID_SOURCE_ZIP" . -q -x "*/.*" "*/__pycache__/*" "*.pyc" --prefix shared/

# Behandle optionale APK
if [[ -n "$ANDROID_APK" ]] && [[ -f "$ANDROID_APK" ]]; then
    if [[ "${ANDROID_APK,,}" != *.apk ]]; then
        echo "Fehler: --android-apk muss auf eine APK-Datei zeigen" >&2
        exit 1
    fi
    
    if [[ "$(realpath "$ANDROID_APK")" != "$(realpath "$ANDROID_APK_PATH")" ]]; then
        cp "$ANDROID_APK" "$ANDROID_APK_PATH"
    fi
fi

# Erstelle SHA256-Pruefsummen
ARTIFACTS=("$EXTENSION_ZIP" "$PLUGIN_ZIP" "$SERVICE_ZIP" "$IOS_SOURCE_ZIP" "$ANDROID_SOURCE_ZIP")
if [[ -f "$ANDROID_APK_PATH" ]]; then
    ARTIFACTS+=("$ANDROID_APK_PATH")
fi

> "$CHECKSUM_FILE"
for artifact in "${ARTIFACTS[@]}"; do
    if [[ -f "$artifact" ]]; then
        sha256sum "$artifact" >> "$CHECKSUM_FILE"
    fi
done

# Gebe JSON-Ausgabe aus
jq -n \
    --arg extension_dir "$(realpath "$EXTENSION_DIR")" \
    --arg extension_zip "$(realpath "$EXTENSION_ZIP")" \
    --arg plugin_zip "$(realpath "$PLUGIN_ZIP")" \
    --arg service_zip "$(realpath "$SERVICE_ZIP")" \
    --arg ios_source_zip "$(realpath "$IOS_SOURCE_ZIP")" \
    --arg android_source_zip "$(realpath "$ANDROID_SOURCE_ZIP")" \
    --arg android_apk "$([[ -f "$ANDROID_APK_PATH" ]] && realpath "$ANDROID_APK_PATH" || echo "null")" \
    --arg checksum_file "$(realpath "$CHECKSUM_FILE")" \
    --arg version "$VERSION" \
    '{
        extension_dir: $extension_dir,
        extension_zip: $extension_zip,
        plugin_zip: $plugin_zip,
        service_zip: $service_zip,
        ios_source_zip: $ios_source_zip,
        android_source_zip: $android_source_zip,
        android_apk: ($android_apk | if . == "null" then null else . end),
        checksum_file: $checksum_file,
        version: $version
    }'
