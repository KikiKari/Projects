#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "79e411e05927a56b437f9843ece1a2a8525f87f92dce9c15927baece0408df3b", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "shell"}
# test_external_speech_filter.cjs — portiert nach shell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Emuliere grundlegende Node.js-ähnliche Funktionen

# Da Bash keine direkte Unterstützung für Unit-Tests wie node:test hat,
# emulieren wir das Verhalten durch einfache Funktionen und Vergleiche.

# Importierte Funktionen (simuliert)
# In einer echten Umgebung würden diese aus einer externen Datei kommen
shouldFilterExternalSpeechTrigger() {
    local text="$1"
    local enabled="$2"
    local prefixes="${3:-.}" # Standardmäßig nur Punkt

    if [[ "$enabled" != "true" ]]; then
        echo "false"
        return
    fi

    # Entferne führende Leerzeichen
    local trimmed_text="${text#"${text%%[![:space:]]*}"}"

    # Prüfe jeden Präfix
    IFS='' # Kein Trennzeichen, wir iterieren über Zeichen
    for (( i=0; i<${#prefixes}; i++ )); do
        prefix_char="${prefixes:$i:1}"
        if [[ "${trimmed_text:0:${#prefix_char}}" == "$prefix_char" ]]; then
            echo "true"
            return
        fi
    done

    echo "false"
}

normalizeExternalSpeechTriggerCharacters() {
    local input="$1"

    # undefined -> '.'
    if [[ "$input" == "undefined" ]]; then
        echo "."
        return
    fi

    # Leerer String bleibt leer
    if [[ -z "$input" ]]; then
        echo ""
        return
    fi

    # Entferne alles außer erlaubten Zeichen
    local allowed_chars=".,-;:!"
    local result=""
    for (( i=0; i<${#input}; i++ )); do
        char="${input:$i:1}"
        case "$allowed_chars" in
            *"$char"*)
                result+="$char"
                ;;
        esac
    done

    # Trimme führende und abschließende Leerzeichen
    result="$(echo "$result" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"

    echo "$result"
}

# Test-Funktion (ähnlich zu node:test)
run_test() {
    local description="$1"
    shift
    local expected="$1"
    shift
    local actual
    actual=$("$@")
    
    if [[ "$actual" == "$expected" ]]; then
        echo "PASS: $description"
    else
        echo "FAIL: $description (expected: $expected, got: $actual)"
        exit 1
    fi
}

# Haupttests
echo "Running tests..."

# Erste Schleife: Kombinationen von enabled/text
for enabled in false true; do
    for text in ".Text" ". Text" "  .Text" $'\t\n. Text' "Normal" "Ein Satz. Noch einer" ""; do
        expected="false"
        if [[ "$enabled" == "true" ]]; then
            # Entferne führende Leerzeichen und prüfe, ob mit '.' beginnt
            trimmed_text="${text#"${text%%[![:space:]]*}"}"
            if [[ "${trimmed_text:0:1}" == "." ]]; then
                expected="true"
            fi
        fi
        run_test "Test {enabled:$enabled,text:\"$text\"}" "$expected" shouldFilterExternalSpeechTrigger "$text" "$enabled"
    done
done

# Zweiter Block: Individuelle Präfixe
for enabled in false true; do
    # Positive Fälle
    for text in ".Hallo" ",Hallo" "- Hallo" "  , Hallo"; do
        run_test "Individual prefix positive ($text)" "$enabled" shouldFilterExternalSpeechTrigger "$text" "$enabled" ".,-"
    done
    
    # Negative Fälle
    for text in "Hallo, zusammen." "Normal-Text" "Hallo" "."; do
        run_test "Individual prefix negative ($text)" "false" shouldFilterExternalSpeechTrigger "$text" "$enabled" ",-"
    done
    
    # Spezielle Fälle
    run_test "Semicolon prefix" "$enabled" shouldFilterExternalSpeechTrigger ";Hallo" "$enabled" ";"
    run_test "Bracket prefix" "$enabled" shouldFilterExternalSpeechTrigger "[Hallo" "$enabled" "["
    run_test "Bracket non-trigger" "false" shouldFilterExternalSpeechTrigger "Hallo" "$enabled" "["
done

# Dritter Block: Unicode und Normalisierung
run_test "Normalize undefined" "." normalizeExternalSpeechTriggerCharacters "undefined"
run_test "Normalize empty string" "" normalizeExternalSpeechTriggerCharacters ""
run_test "Normalize multiple chars" ".,-;:" normalizeExternalSpeechTriggerCharacters ".,-;:!"
run_test "Normalize with spaces and quotes" ".,-" normalizeExternalSpeechTriggerCharacters " a1 \"'.,- "
run_test "Normalize emojis" "😀😁😂😃😄" normalizeExternalSpeechTriggerCharacters "😀😁😂😃😄😅"

# Unicode Trigger Tests
run_test "Unicode trigger" "true" shouldFilterExternalSpeechTrigger "😀Hallo" "true" "😀"
run_test "Dot without prefix list" "false" shouldFilterExternalSpeechTrigger ".Hallo" "true" ""
run_test "Dot with wrong prefix list" "false" shouldFilterExternalSpeechTrigger ".Hallo" "true" ","

echo "All tests passed!"
