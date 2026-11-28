#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "62f0a773c43ac9e8e21ef9504df8008421f0d26298a6777d685becedfe270911", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "shell"}
# spawn_agent.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Sub-Agent spawner - Einfache CLI für sessions_spawn

WORKSPACE="/home/openclaw/.openclaw/workspace"
if [[ ":$PATH:" != *":$WORKSPACE:"* ]]; then
    PATH="$WORKSPACE:$PATH"
fi

# Verfügbare Modelle (ersetzt configured_models())
# In einer echten Bash-Umsetzung müsste hier eine Funktion stehen,
# die die verfügbaren Modelle aus einer Konfigurationsdatei oder Umgebungsvariablen liest.
MODELS=("openrouter/anthropic/claude-haiku-4.5" "openrouter/google/gemini-pro-1.5" "openai/gpt-4-turbo")

# Hilfsfunktion zur Überprüfung, ob ein Modell gültig ist
is_valid_model() {
    local model="$1"
    for m in "${MODELS[@]}"; do
        if [[ "$m" == "$model" ]]; then
            return 0
        fi
    done
    return 1
}

# Funktion zum Erstellen der Konfiguration
get_spawn_config() {
    local task="$1"
    local label="${2:-}"
    local model="${3:-}"
    local thinking="${4:-}"
    local timeout="${5:-900}"
    local thread="${6:-false}"
    local mode="${7:-run}"

    declare -A config
    config[task]="$task"

    if [[ -n "$label" ]]; then
        config[label]="$label"
    fi
    if [[ -n "$model" ]] && is_valid_model "$model"; then
        config[model]="$model"
    fi
    if [[ -n "$thinking" ]]; then
        config[thinking]="$thinking"
    fi
    if [[ -n "$timeout" ]] && [[ "$timeout" =~ ^[0-9]+$ ]]; then
        config[runTimeoutSeconds]="$timeout"
    fi
    if [[ "$thread" == true ]]; then
        config[thread]=true
        if [[ "$mode" == "run" ]]; then
            config[mode]="session"  # thread requires session mode
        else
            config[mode]="$mode"
        fi
    else
        config[mode]="$mode"
    fi

    # Ausgabe als assoziatives Array (simuliert)
    echo "${config[@]}"
}

# Funktion zum Ausgeben des äquivalenten Tool-Kommandos
print_spawn_command() {
    local -n cfg_ref=$1
    echo ""
    echo "🛠️  Tool-Aufruf:"
    echo "=================================================="
    echo "sessions_spawn("
    for key in "${!cfg_ref[@]}"; do
        value="${cfg_ref[$key]}"
        if [[ "$value" =~ ^[0-9]+$ ]]; then
            echo "    $key=$value"
        else
            echo "    $key=\"$value\""
        fi
    done
    echo ")"
    echo "=================================================="
}

# Funktion zum Ausgeben des äquivalenten Slash-Kommandos
print_slash_command() {
    local -n cfg_ref=$1
    local task="${cfg_ref[task]:-}"
    local label="${cfg_ref[label]:-agent}"
    local model="${cfg_ref[model]:-}"

    local cmd="/subagents spawn $label \"$task\""
    if [[ -n "$model" ]]; then
        cmd+=" --model $model"
    fi
    if [[ -n "${cfg_ref[thinking]:-}" ]]; then
        cmd+=" --thinking ${cfg_ref[thinking]}"
    fi

    echo ""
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
    local timeout=900
    local thread=false
    local mode="run"
    local output="tool"

    # Argumente parsen
    while [[ $# -gt 0 ]]; do
        case $1 in
            -t|--task)
                task="$2"
                shift 2
                ;;
            -l|--label)
                label="$2"
                shift 2
                ;;
            -m|--model)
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
                thread=true
                shift
                ;;
            --mode)
                mode="$2"
                shift 2
                ;;
            -o|--output)
                output="$2"
                shift 2
                ;;
            -h|--help)
                cat <<EOF
Verwendung: $0 [OPTIONEN]

Optionen:
  -t, --task TASK           Aufgabenbeschreibung
  -l, --label LABEL         Optionaler Label
  -m, --model MODEL         KI-Modell (${MODELS[*]})
      --thinking LEVEL     Thinking Level (low, medium, high)
      --timeout SECONDS    Timeout in Sekunden (Standard: 900)
      --thread              Thread-Binding aktivieren
      --mode MODE           Run mode (run, session)
  -o, --output FORMAT       Output format (tool, slash, json)
  -h, --help                Diese Hilfe anzeigen

Beispiele:
  $0 -t "Analyze logs" 
  $0 -t "Code review" -m openrouter/anthropic/claude-haiku-4.5 --timeout 1800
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

    if [[ -z "$task" ]]; then
        echo "Fehler: --task ist erforderlich." >&2
        exit 1
    fi

    # Konfiguration erstellen
    declare -A config
    config[task]="$task"
    if [[ -n "$label" ]]; then
        config[label]="$label"
    fi
    if [[ -n "$model" ]] && is_valid_model "$model"; then
        config[model]="$model"
    fi
    if [[ -n "$thinking" ]]; then
        config[thinking]="$thinking"
    fi
    if [[ -n "$timeout" ]] && [[ "$timeout" =~ ^[0-9]+$ ]]; then
        config[runTimeoutSeconds]="$timeout"
    fi
    if [[ "$thread" == true ]]; then
        config[thread]=true
        if [[ "$mode" == "run" ]]; then
            config[mode]="session"
        else
            config[mode]="$mode"
        fi
    else
        config[mode]="$mode"
    fi

    # Konfiguration ausgeben
    echo "✅ Sub-Agent Konfiguration:"
    echo "{"
    for key in "${!config[@]}"; do
        value="${config[$key]}"
        if [[ "$value" =~ ^[0-9]+$ ]]; then
            echo "  \"$key\": $value,"
        else
            echo "  \"$key\": \"$value\","
        fi
    done | sed '$ s/,$//'
    echo "}"

    # Je nach Output-Format verfahren
    case "$output" in
        tool)
            print_spawn_command config
            ;;
        slash)
            print_slash_command config
            ;;
        json)
            echo ""
            echo "📄 JSON:"
            {
                echo "{"
                for key in "${!config[@]}"; do
                    value="${config[$key]}"
                    if [[ "$value" =~ ^[0-9]+$ ]]; then
                        echo "  \"$key\": $value,"
                    else
                        echo "  \"$key\": \"$value\","
                    fi
                done | sed '$ s/,$//'
                echo "}"
            } > "/tmp/subagent_${config[label]:-spawn}.json"
            cat "/tmp/subagent_${config[label]:-spawn}.json"
            echo "💾 Gespeichert: /tmp/subagent_${config[label]:-spawn}.json"
            ;;
        *)
            echo "Unbekanntes Output-Format: $output" >&2
            exit 1
            ;;
    esac
}

main "$@"
