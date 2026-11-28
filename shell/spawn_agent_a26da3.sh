#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "18e0f6cfb48f0e19f0b06667f11d84e6c1fb74b73335b6a2b34577e74df1a50d", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "shell"}
# spawn_agent.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Sub-Agent spawner - Einfache CLI für sessions_spawn

# Lade Modellkonfiguration
load_models() {
    local config_path="${OPENCLAW_CONFIG:-/home/openclaw/.openclaw/openclaw.json}"
    local config_content
    local model_config
    local primary_model
    local fallback_models
    local -a candidates=()
    local -a unique_models=()
    local -A seen_models=()
    
    # Lies Konfigurationsdatei
    if [[ ! -r "$config_path" ]]; then
        echo "Fehler: Konfigurationsdatei nicht lesbar: $config_path" >&2
        exit 1
    fi
    
    config_content=$(cat "$config_path")
    
    # Extrahiere Model-Konfiguration mit jq
    if ! command -v jq >/dev/null 2>&1; then
        echo "Fehler: jq wird benötigt, um die Konfiguration zu parsen" >&2
        exit 1
    fi
    
    # Prüfe ob jq korrekt funktioniert
    if ! echo "$config_content" | jq -e . >/dev/null 2>&1; then
        echo "Fehler: Ungültiges JSON in Konfigurationsdatei: $config_path" >&2
        exit 1
    fi
    
    # Hole primäres Modell
    primary_model=$(echo "$config_content" | jq -er '.agents.defaults.model.primary // empty' 2>/dev/null || true)
    if [[ -n "$primary_model" ]]; then
        candidates+=("$primary_model")
    fi
    
    # Hole Fallback-Modelle
    while IFS= read -r model; do
        if [[ -n "$model" ]]; then
            candidates+=("$model")
        fi
    done < <(echo "$config_content" | jq -er '.agents.defaults.model.fallbacks[]? // empty' 2>/dev/null || true)
    
    # Filtere Modelle: nur Strings ohne "anthropic/" Prefix
    for model in "${candidates[@]}"; do
        if [[ -n "$model" && "$model" != anthropic/* ]]; then
            if [[ -z "${seen_models[$model]:-}" ]]; then
                seen_models["$model"]=1
                unique_models+=("$model")
            fi
        fi
    done
    
    if [[ ${#unique_models[@]} -eq 0 ]]; then
        echo "Fehler: Keine allgemein verfügbaren Modelle in $config_path" >&2
        exit 1
    fi
    
    # Gebe Modelle als Zeilen aus
    printf '%s\n' "${unique_models[@]}"
}

# Globale Variable für verfügbare Modelle
readarray -t MODELS < <(load_models)

# Hilfsfunktion zur Validierung von Modellen
is_valid_model() {
    local model="$1"
    local valid=false
    
    for m in "${MODELS[@]}"; do
        if [[ "$m" == "$model" ]]; then
            valid=true
            break
        fi
    done
    
    echo "$valid"
}

# Erstellt Konfiguration für sessions_spawn
get_spawn_config() {
    local task="$1"
    local label="$2"
    local model="$3"
    local thinking="$4"
    local timeout="$5"
    local thread="$6"
    local mode="$7"
    
    local -A config=()
    config[task]="$task"
    
    if [[ -n "$label" ]]; then
        config[label]="$label"
    fi
    
    if [[ -n "$model" ]] && [[ "$(is_valid_model "$model")" == "true" ]]; then
        config[model]="$model"
    fi
    
    if [[ -n "$thinking" ]]; then
        config[thinking]="$thinking"
    fi
    
    if [[ -n "$timeout" ]] && [[ "$timeout" =~ ^[0-9]+$ ]]; then
        config[runTimeoutSeconds]="$timeout"
    fi
    
    if [[ "$thread" == "true" ]]; then
        config[thread]="true"
        if [[ "$mode" == "run" ]]; then
            config[mode]="session"  # thread erfordert session mode
        else
            config[mode]="$mode"
        fi
    else
        config[mode]="$mode"
    fi
    
    # Gebe Konfiguration als assoziatives Array zurück
    for key in "${!config[@]}"; do
        echo "$key=${config[$key]}"
    done
}

# Gibt das equivalente Tool-Kommando aus
print_spawn_command() {
    local -A config=()
    while IFS='=' read -r key value; do
        config["$key"]="$value"
    done <<< "$1"
    
    echo
    echo "🛠️  Tool-Aufruf:"
    echo "=================================================="
    echo "sessions_spawn("
    
    for key in "${!config[@]}"; do
        local value="${config[$key]}"
        if [[ "$value" =~ ^[0-9]+$ ]] || [[ "$value" == "true" ]] || [[ "$value" == "false" ]]; then
            echo "    $key=$value"
        else
            echo "    $key=\"$value\""
        fi
    done
    
    echo ")"
    echo "=================================================="
}

# Gibt das equivalente Slash-Kommando aus
print_slash_command() {
    local -A config=()
    while IFS='=' read -r key value; do
        config["$key"]="$value"
    done <<< "$1"
    
    local task="${config[task]:-}"
    local label="${config[label]:-agent}"
    local model="${config[model]:-}"
    
    local cmd="/subagents spawn $label \"$task\""
    
    if [[ -n "$model" ]]; then
        cmd+=" --model $model"
    fi
    
    if [[ -n "${config[thinking]:-}" ]]; then
        cmd+=" --thinking ${config[thinking]}"
    fi
    
    echo
    echo "💬 Slash Command:"
    echo "=================================================="
    echo "$cmd"
    echo "=================================================="
}

# Hauptfunktion
main() {
    local task=""
    local label=""
    local model=""
    local thinking=""
    local timeout="900"
    local thread="false"
    local mode="run"
    local output="tool"
    
    # Parse Kommandozeilenargumente
    while [[ $# -gt 0 ]]; do
        case $1 in
            --task|-t)
                task="$2"
                shift 2
                ;;
            --label|-l)
                label="$2"
                shift 2
                ;;
            --model|-m)
                model="$2"
                shift 2
                ;;
            --thinking)
                thinking="$2"
                shift 2
                ;;
            --timeout)
                timeout="$2"
                shift 2
                ;;
            --thread)
                thread="true"
                shift
                ;;
            --mode)
                mode="$2"
                shift 2
                ;;
            --output|-o)
                output="$2"
                shift 2
                ;;
            -h|--help)
                cat << EOF
Sub-Agent Spawn Helper

Verwendung:
  $0 --task TASK [OPTIONEN]

Optionen:
  --task TASK, -t TASK     Aufgabenbeschreibung
  --label LABEL, -l LABEL  Optionaler Label
  --model MODEL, -m MODEL  KI-Modell (${MODELS[*]})
  --thinking LEVEL         Thinking Level (low, medium, high)
  --timeout SECONDS        Timeout in Sekunden (Standard: 900)
  --thread                 Thread-Binding aktivieren
  --mode MODE              Run mode (run, session)
  --output FORMAT, -o FORMAT Output format (tool, slash, json)
  --help, -h               Diese Hilfe anzeigen

Beispiele:
  $0 -t "Analyze logs" 
  $0 -t "Code review" -m openai/gpt-5.6-sol --timeout 1800
  $0 -t "Batch process" -l "batch-worker" --thread
EOF
                exit 0
                ;;
            *)
                echo "Unbekannte Option: $1" >&2
                exit 1
                ;;
        esac
    done
    
    # Validierung
    if [[ -z "$task" ]]; then
        echo "Fehler: --task ist erforderlich" >&2
        exit 1
    fi
    
    if [[ -n "$model" ]] && [[ "$(is_valid_model "$model")" == "false" ]]; then
        echo "Fehler: Ungültiges Modell: $model" >&2
        echo "Verfügbare Modelle: ${MODELS[*]}" >&2
        exit 1
    fi
    
    if [[ -n "$thinking" ]] && [[ ! "$thinking" =~ ^(low|medium|high)$ ]]; then
        echo "Fehler: Ungültiger thinking Wert: $thinking" >&2
        exit 1
    fi
    
    if [[ -n "$mode" ]] && [[ ! "$mode" =~ ^(run|session)$ ]]; then
        echo "Fehler: Ungültiger mode Wert: $mode" >&2
        exit 1
    fi
    
    if [[ -n "$output" ]] && [[ ! "$output" =~ ^(tool|slash|json)$ ]]; then
        echo "Fehler: Ungültiger output Wert: $output" >&2
        exit 1
    fi
    
    # Erstelle Konfiguration
    local config_lines
    config_lines=$(get_spawn_config "$task" "$label" "$model" "$thinking" "$timeout" "$thread" "$mode")
    
    # Konvertiere zu assoziatives Array für Ausgabe
    local -A config_dict=()
    while IFS='=' read -r key value; do
        config_dict["$key"]="$value"
    done <<< "$config_lines"
    
    # Gebe Konfiguration aus
    echo "✅ Sub-Agent Konfiguration:"
    {
        echo "{"
        local first=true
        for key in "${!config_dict[@]}"; do
            local value="${config_dict[$key]}"
            if [[ "$first" == "true" ]]; then
                first=false
            else
                echo ","
            fi
            
            if [[ "$value" =~ ^[0-9]+$ ]] || [[ "$value" == "true" ]] || [[ "$value" == "false" ]]; then
                printf '  "%s": %s' "$key" "$value"
            else
                printf '  "%s": "%s"' "$key" "$value"
            fi
        done
        echo
        echo "}"
    } | jq '.' 2>/dev/null || {
        # Fallback ohne jq
        echo "{"
        for key in "${!config_dict[@]}"; do
            local value="${config_dict[$key]}"
            if [[ "$value" =~ ^[0-9]+$ ]] || [[ "$value" == "true" ]] || [[ "$value" == "false" ]]; then
                echo "  \"$key\": $value"
            else
                echo "  \"$key\": \"$value\""
            fi
        done
        echo "}"
    }
    
    # Gebe entsprechendes Format aus
    case "$output" in
        tool)
            print_spawn_command "$config_lines"
            ;;
        slash)
            print_slash_command "$config_lines"
            ;;
        json)
            echo
            echo "📄 JSON:"
            {
                echo "{"
                local first=true
                for key in "${!config_dict[@]}"; do
                    local value="${config_dict[$key]}"
                    if [[ "$first" == "true" ]]; then
                        first=false
                    else
                        echo ","
                    fi
                    
                    if [[ "$value" =~ ^[0-9]+$ ]] || [[ "$value" == "true" ]] || [[ "$value" == "false" ]]; then
                        printf '  "%s": %s' "$key" "$value"
                    else
                        printf '  "%s": "%s"' "$key" "$value"
                    fi
                done
                echo
                echo "}"
            } | jq '.' 2>/dev/null || cat
            
            # Speichere als Datei
            local safe_label="${label:-spawn}"
            safe_label="${safe_label//[^a-zA-Z0-9_-]/_}"
            local output_file="/tmp/subagent_${safe_label}.json"
            
            {
                echo "{"
                local first=true
                for key in "${!config_dict[@]}"; do
                    local value="${config_dict[$key]}"
                    if [[ "$first" == "true" ]]; then
                        first=false
                    else
                        echo ","
                    fi
                    
                    if [[ "$value" =~ ^[0-9]+$ ]] || [[ "$value" == "true" ]] || [[ "$value" == "false" ]]; then
                        printf '  "%s": %s' "$key" "$value"
                    else
                        printf '  "%s": "%s"' "$key" "$value"
                    fi
                done
                echo
                echo "}"
            } > "$output_file"
            
            echo "💾 Gespeichert: $output_file"
            ;;
    esac
}

# Starte Hauptprogramm
main "$@"
