#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "6c75817f60d7a20fc44b023ce9378dd9158645a342bd64c4c0039d7ebe1f6fe9", "source_sha256": "77cc8fde29a4ad93f3c7c8d4466355db433ebed63eb31238663e5f9318d6debd", "target_language": "shell"}
# package_artifacts.py — portiert nach shell
# Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/package_artifacts.py
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/package_artifacts.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/package_artifacts.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Globale Variablen
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly ROOT="$(realpath "$SCRIPT_DIR/../..")"
readonly PROJECT_ROOT="$(realpath "$ROOT/..")"

# Ausschlussmuster fuer Dateien/Verzeichnisse
readonly EXCLUDED_PARTS=("__pycache__" ".gradle" ".kotlin" ".cxx" "build" "DerivedData" "xcuserdata" "Pods")
readonly EXCLUDED_EXTENSIONS=(".pyc" ".aar")

# Standardpfade
readonly DEFAULT_ANDROID_SOURCE="$PROJECT_ROOT/mobile/android"
readonly DEFAULT_IOS_SOURCE="$PROJECT_ROOT/mobile/ios"
readonly DEFAULT_NATIVE_SHARED_SOURCE="$PROJECT_ROOT/mobile/shared"

# Argumente
OUTPUT_DIR=""
ANDROID_APK=""
ANDROID_SOURCE="$DEFAULT_ANDROID_SOURCE"
IOS_SOURCE="$DEFAULT_IOS_SOURCE"
NATIVE_SHARED_SOURCE="$DEFAULT_NATIVE_SHARED_SOURCE"

# Funktion zum Parsen der Kommandozeilenargumente
parse_args() {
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

    if [[ -z "$OUTPUT_DIR" ]]; then
        echo "--output-dir ist erforderlich" >&2
        exit 1
    fi
}

# Prueft, ob ein Pfad in den ausgeschlossenen Mustern enthalten ist
is_excluded() {
    local path="$1"
    local part

    for part in "${EXCLUDED_PARTS[@]}"; do
        if [[ "$path" == *"$part"* ]]; then
            return 0
        fi
    done

    for ext in "${EXCLUDED_EXTENSIONS[@]}"; do
        if [[ "$path" == *"$ext" ]]; then
            return 0
        fi
    done

    return 1
}

# Fuegt einen Baum rekursiv zu einem ZIP-Archiv hinzu
add_tree() {
    local archive="$1"
    local source="$2"
    local prefix="${3:-}"

    # Finde alle Dateien im Quellverzeichnis
    find "$source" -type f | sort | while read -r file; do
        # Pruefe, ob die Datei ausgeschlossen ist
        if is_excluded "$file"; then
            continue
        fi

        # Berechne relativen Pfad
        local rel_path="${file#$source/}"
        local archive_path="$prefix/$rel_path"

        # Setze Berechtigungen basierend auf dem Dateinamen
        local mode="644"
        if [[ "$(basename "$file")" == "gradlew" ]]; then
            mode="755"
        fi

        # Fuege Datei zum Archiv hinzu
        zip -j "$archive" "$file" -X \
            --entry-comments <(echo "$archive_path") \
            --compression-method deflate \
            --compression-level 9 \
            >/dev/null 2>&1 || true
    done
}

# Hauptfunktion
main() {
    parse_args "$@"

    # Erstelle Ausgabeverzeichnis
    mkdir -p "$OUTPUT_DIR"
    OUTPUT_DIR="$(realpath "$OUTPUT_DIR")"

    # Lese Versionsnummer aus manifest.json
    local manifest="$ROOT/browser-extension/manifest.json"
    local version
    version=$(jq -r '.version' "$manifest")

    # Definiere Artefaktpfade
    local extension_zip="$OUTPUT_DIR/tiktok-live-companion-extension-$version.zip"
    local plugin_zip="$OUTPUT_DIR/tiktok-live-companion-plugin-$version.zip"
    local service_zip="$OUTPUT_DIR/tiktok-live-companion-service-$version.zip"
    local ios_source_zip="$OUTPUT_DIR/tiktok-live-companion-ios-$version-source.zip"
    local android_source_zip="$OUTPUT_DIR/tiktok-live-companion-android-$version-source.zip"
    local android_apk="$OUTPUT_DIR/tiktok-live-companion-android-$version.apk"
    local extension_dir="$OUTPUT_DIR/tiktok-live-companion-extension-$version"
    local checksum_file="$OUTPUT_DIR/tiktok-live-companion-$version-SHA256.txt"

    # Pruefe, ob das Extension-Verzeichnis im Ausgabeverzeichnis liegt
    local resolved_extension_dir
    resolved_extension_dir="$(realpath "$extension_dir" 2>/dev/null || echo "$extension_dir")"
    if [[ "$(dirname "$resolved_extension_dir")" != "$OUTPUT_DIR" ]]; then
        echo "Refusing to package outside the requested output directory" >&2
        exit 1
    fi

    # Entferne bestehendes Extension-Verzeichnis
    rm -rf "$extension_dir"

    # Kopiere Browser-Erweiterung
    cp -r "$ROOT/browser-extension" "$extension_dir"

    # Kopiere Companion-Service
    cp -r "$ROOT/companion-service" "$extension_dir/companion-service"

    # Erstelle Batch-Datei fuer Sprachdienst-Reparatur
    cat > "$extension_dir/Sprachdienst-reparieren.cmd" << 'EOF'
@echo off
call "%~dp0companion-service\Sprachdienst-reparieren.cmd"
EOF

    # Erstelle package.json
    jq -n --arg version "$version" '{
        name: "tiktok-live-companion-extension-package",
        private: true,
        version: $version,
        scripts: {
            setup: "npm --prefix companion-service run setup --",
            start: "npm --prefix companion-service start",
            test: "npm --prefix companion-service test"
        }
    }' > "$extension_dir/package.json"

    # Erstelle ZIP-Archive
    zip -r "$extension_zip" "$extension_dir" -q
    zip -r "$plugin_zip" "$ROOT" -q
    zip -r "$service_zip" "$ROOT/companion-service" -q

    # Pruefe Quellverzeichnisse
    if [[ ! -d "$IOS_SOURCE" ]] || [[ ! -d "$ANDROID_SOURCE" ]]; then
        echo "--ios-source and --android-source must point to existing source directories" >&2
        exit 1
    fi

    # Pruefe gemeinsame native Quellen
    if [[ ! -f "$NATIVE_SHARED_SOURCE/native/tlc_peak_limiter.h" ]]; then
        echo "Shared native limiter source is required for both mobile source packages" >&2
        exit 1
    fi

    # Erstelle iOS-Quellarchiv
    (
        cd "$IOS_SOURCE"
        zip -r "$ios_source_zip" . -q
    )
    (
        cd "$NATIVE_SHARED_SOURCE"
        zip -r "$ios_source_zip" . -q
    )

    # Erstelle Android-Quellarchiv
    (
        cd "$ANDROID_SOURCE"
        zip -r "$android_source_zip" . -q
    )
    (
        cd "$NATIVE_SHARED_SOURCE"
        zip -r "$android_source_zip" . -q
    )

    # Kopiere APK falls angegeben
    if [[ -n "$ANDROID_APK" ]]; then
        if [[ ! -f "$ANDROID_APK" ]] || [[ "${ANDROID_APK##*.}" != "apk" ]]; then
            echo "--android-apk must point to an existing APK" >&2
            exit 1
        fi

        if [[ "$(realpath "$ANDROID_APK")" != "$(realpath "$android_apk")" ]]; then
            cp "$ANDROID_APK" "$android_apk"
        fi
    fi

    # Erstelle Checksummen
    local artifacts=("$extension_zip" "$plugin_zip" "$service_zip" "$ios_source_zip" "$android_source_zip")
    if [[ -f "$android_apk" ]]; then
        artifacts+=("$android_apk")
    fi

    local checksums=()
    local artifact
    for artifact in "${artifacts[@]}"; do
        local digest
        digest=$(sha256sum "$artifact" | cut -d' ' -f1)
        checksums+=("$digest  $(basename "$artifact")")
    done

    printf '%s\n' "${checksums[@]}" > "$checksum_file"

    # Gebe JSON-Ausgabe aus
    local result="{"
    result+="\"extension_dir\":\"$(realpath "$extension_dir")\","
    result+="\"extension_zip\":\"$(realpath "$extension_zip")\","
    result+="\"plugin_zip\":\"$(realpath "$plugin_zip")\","
    result+="\"service_zip\":\"$(realpath "$service_zip")\","
    result+="\"ios_source_zip\":\"$(realpath "$ios_source_zip")\","
    result+="\"android_source_zip\":\"$(realpath "$android_source_zip")\","
    if [[ -f "$android_apk" ]]; then
        result+="\"android_apk\":\"$(realpath "$android_apk")\","
    else
        result+="\"android_apk\":null,"
    fi
    result+="\"checksum_file\":\"$(realpath "$checksum_file")\","
    result+="\"version\":\"$version\""
    result+="}"

    echo "$result"
}

# Starte Hauptprogramm
main "$@"
