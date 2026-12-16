#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "552280d6afa629bf632f5000b0900a0d41119a1594bee0d4c3516a63892af2a6", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "shell"}
# validate_tool_output.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
# auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Validiert Tool-Outputs gegen ein JSON-Schema.
# Für OpenClaw Tool-Call-Validierung.

# Hilfsfunktionen
die() {
    echo "$*" >&2
    exit 1
}

usage() {
    cat <<EOF
Usage: $0 <json_input> --schema <schema_file> [-f] [-r] [--strict]

Validiert Tool-Output gegen ein JSON-Schema.

Options:
  -s, --schema FILE   JSON schema file (required)
  -f, --file          Input ist eine Datei (sonst JSON-String)
  -r, --repair        Versuche Reparatur (Standard: aktiviert)
  --strict            Strikte Validierung
  -h, --help          Diese Hilfe anzeigen
EOF
}

# Argumente parsen
json_input=""
schema_file=""
is_file=false
repair=true
strict=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -s|--schema)
            schema_file="$2"
            shift 2
            ;;
        -f|--file)
            is_file=true
            shift
            ;;
        -r|--repair)
            repair=true
            shift
            ;;
        --strict)
            strict=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            die "Unbekannter Parameter: $1"
            ;;
        *)
            if [[ -z "$json_input" ]]; then
                json_input="$1"
            else
                die "Zu viele Argumente"
            fi
            shift
            ;;
    esac
done

# Prüfen, ob erforderliche Argumente fehlen
if [[ -z "$json_input" ]]; then
    die "Fehlendes Argument: json_input"
fi
if [[ -z "$schema_file" ]]; then
    die "Fehlendes Argument: --schema"
fi

# Prüfen, ob jq installiert ist
if ! command -v jq &>/dev/null; then
    die "Error: jq nicht installiert"
fi

# Prüfen, ob jq --argjson verfügbar ist (jq >= 1.6)
if ! jq --argjson x 1 'true' &>/dev/null; then
    die "Error: jq Version zu alt (benötigt --argjson)"
fi

# Lade Schema
if [[ ! -f "$schema_file" ]]; then
    die "Error: Schema-Datei nicht gefunden: $schema_file"
fi

schema_json=$(jq '.' "$schema_file" 2>/dev/null) || die "Error: Konnte Schema nicht laden: $schema_file"

# Lade Input
if [[ "$is_file" == true ]]; then
    if [[ ! -f "$json_input" ]]; then
        die "Error: Input-Datei nicht gefunden: $json_input"
    fi
    raw_input=$(cat "$json_input")
else
    raw_input="$json_input"
fi

# Validierung und Reparatur mit jq
# Wir simulieren die Pydantic-Validierung mit jq
# Da jq keine komplexen Typen wie Optional[...] kennt, nutzen wir eine vereinfachte Logik

# Erstelle eine temporäre jq-Funktion für Validierung
validate_and_repair() {
    local input_json="$1"
    local schema_json="$2"
    local repair_flag="$3"
    local strict_flag="$4"

    # jq-Programm zur Validierung und Reparatur
    jq --argjson input "$input_json" --argjson schema "$schema_json" \
       --arg repair "$repair_flag" --arg strict "$strict_flag" '
    # Hilfsfunktionen
    def to_type($t):
        if $t == "integer" then tonumber?
        elif $t == "number" then tonumber?
        elif $t == "boolean" then
            if . == "true" then true
            elif . == "false" then false
            else null
            end
        elif $t == "array" then
            if type == "array" then .
            elif type == "string" then split(",")
            else null
            end
        elif $t == "object" then
            if type == "object" then .
            elif type == "string" then try fromjson catch null
            else null
            end
        else
            if type == "string" then . else tostring end
        end;

    def validate_field($field_name; $field_schema):
        ($schema.required // []) as $required |
        if ($field_name | IN($required[])) then
            # Pflichtfeld
            if .[$field_name] == null then
                if ($repair == "true") then
                    if ($field_schema.default != null) then
                        .[$field_name] = $field_schema.default
                    else
                        .[$field_name] = (if $field_schema.type == "string" then "" else null end)
                    end
                else
                    error("Fehlendes Pflichtfeld: \($field_name)")
                end
            else
                # Typkonvertierung
                .[$field_name] = (.[$field_name] | to_type($field_schema.type // "string"))
            end
        else
            # Optionales Feld
            if .[$field_name] != null then
                .[$field_name] = (.[$field_name] | to_type($field_schema.type // "string"))
            else
                if ($repair == "true" and $field_schema.default != null) then
                    .[$field_name] = $field_schema.default
                end
            end
        end;

    # Hauptvalidierung
    . as $input |
    $schema.properties as $props |
    reduce ($props | keys[]) as $key ($input;
        validate_field($key; $props[$key])
    )
    ' <<< "$raw_input"
}

# Validierung durchführen
if [[ "$strict" == true ]]; then
    # Strikte Validierung: keine Reparatur
    repair="false"
fi

# Validierung und Ausgabe
result=$(validate_and_repair "$raw_input" "$schema_json" "$repair" "$strict" 2>&1) || {
    # Prüfen, ob es ein Validierungsfehler war
    if echo "$result" | grep -q "Fehlendes Pflichtfeld\|Cannot iterate over null\|Invalid input"; then
        echo "Validation error: $result" >&2
        exit 1
    else
        die "Validation error: $result"
    fi
}

# Ausgabe formatiert
echo "$result" | jq '.' 2>/dev/null || die "Error: Konnte Ergebnis nicht formatieren"
