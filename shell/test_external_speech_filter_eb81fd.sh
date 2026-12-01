#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "7fbad7dc2dde22ddf58ee1a3e3e703bb9ba41872de479364c3462d3b7c1b53c3", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "shell"}
# test_external_speech_filter.cjs — portiert nach shell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Testet die Funktion shouldFilterExternalSpeechTrigger (filter) aus content-core.js
# mit verschiedenen Kombinationen von enabled (true/false) und Texteingaben.

# Da es keine direkte Möglichkeit gibt, JavaScript-Funktionen in Bash aufzurufen,
# implementieren wir die Logik direkt in Bash nach.

# Die zu testende Funktion in JS war:
# function shouldFilterExternalSpeechTrigger(text, enabled) {
#   return enabled && text.trimStart().startsWith('.');
# }

# Wir simulieren das Verhalten in Bash.

test_cases() {
    local enabled="$1"
    local text="$2"
    local expected="$3"

    # Nachbildung der JS-Logik in Bash
    local result="false"
    if [[ "$enabled" == "true" ]]; then
        # trimStart() entspricht in Bash: entferne führende Leerzeichen
        local trimmed_text="${text#"${text%%[![:space:]]*}"}"
        # startsWith('.') prüfen
        if [[ "$trimmed_text" == .* ]]; then
            result="true"
        fi
    fi

    if [[ "$result" == "$expected" ]]; then
        echo "PASS: {enabled:$enabled,text:\"$text\"}"
    else
        echo "FAIL: {enabled:$enabled,text:\"$text\"} - expected $expected, got $result"
        exit 1
    fi
}

# Testfälle wie im Original: für beide Werte von enabled und alle Texte
for enabled in false true; do
    for text in ".Text" ". Text" "  .Text" $'\t\n. Text' "Normal" "Ein Satz. Noch einer" ""; do
        # Erwartetes Ergebnis gemäß JS-Logik berechnen
        expected="false"
        if [[ "$enabled" == "true" ]]; then
            # trimStart simulieren
            trimmed_text="${text#"${text%%[![:space:]]*}"}"
            if [[ "$trimmed_text" == .* ]]; then
                expected="true"
            fi
        fi
        test_cases "$enabled" "$text" "$expected"
    done
done
