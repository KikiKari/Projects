#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "6d378cac6eac0702347999c37b32bc21929ec9e9dc5217e14b0bcf0125bc120d", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "shell"}
# sync_status.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Pfade definieren
CLAWHUB_DIR="/home/openclaw/.openclaw/workspace/skills"
GIT_DIR="/home/openclaw/.openclaw/workspace/git/skills"
STATE_FILE="/home/openclaw/.openclaw/workspace/db/sync_state.json"

# Funktion zum Prüfen des Status eines Skills
check_skill_status() {
    local skill_name="$1"
    local clawhub_path="$CLAWHUB_DIR/$skill_name"
    local git_path="$GIT_DIR/$skill_name"

    # Status initialisieren
    local status=()
    status+=("name: $skill_name")
    status+=("in_clawhub: $([ -d "$clawhub_path" ] && echo "true" || echo "false")")
    status+=("in_git: $([ -d "$git_path" ] && echo "true" || echo "false")")
    status+=("has_git_repo: $([ -d "$git_path/.git" ] && echo "true" || echo "false")")
    status+=("status: unknown")
    status+=("last_modified: {}")

    # Status bestimmen
    if [ "${status[1]}" = "in_clawhub: true" ] && [ "${status[2]}" = "in_git: false" ]; then
        status[3]="status: only_clawhub"
    elif [ "${status[1]}" = "in_clawhub: false" ] && [ "${status[2]}" = "in_git: true" ]; then
        status[3]="status: only_git"
    elif [ "${status[1]}" = "in_clawhub: true" ] && [ "${status[2]}" = "in_git: true" ]; then
        # Timestamps vergleichen
        local clawhub_mtime=$(find "$clawhub_path" -type f -not -path '*/\.*' -exec stat -c %Y {} + | sort -n | tail -1)
        local git_mtime=$(find "$git_path" -type f -not -path '*/\.*' -not -path '*/.git/*' -exec stat -c %Y {} + | sort -n | tail -1)

        if [ -n "$clawhub_mtime" ] && [ -n "$git_mtime" ]; then
            status[4]="last_modified: { \"clawhub\": \"$(date -d "@$clawhub_mtime" '+%Y-%m-%d %H:%M:%S')\", \"git\": \"$(date -d "@$git_mtime" '+%Y-%m-%d %H:%M:%S')\" }"

            if [ $((clawhub_mtime - git_mtime)) -lt 60 ] && [ $((clawhub_mtime - git_mtime)) -gt -60 ]; then
                status[3]="status: synced"
            elif [ "$clawhub_mtime" -gt "$git_mtime" ]; then
                status[3]="status: clawhub_newer"
            else
                status[3]="status: git_newer"
            fi
        else
            status[3]="status: error"
        fi
    fi

    # Status ausgeben
    echo "${status[@]}" | jq -s '.[0] | split(": ") | {key: .[0], value: .[1]} | reduce .[] as $item ({}; .[$item.key] = $item.value)'
}

# Hauptfunktion
main() {
    echo "================================================================================"
    echo "ClawHub ↔ Git Sync Status"
    echo "================================================================================"
    echo "Zeitpunkt: $(date '+%Y-%m-%d %H:%M:%S')"
    echo

    # Alle Skills finden
    local all_skills=()
    if [ -d "$CLAWHUB_DIR" ]; then
        while IFS= read -r -d $'\0' skill; do
            all_skills+=("$(basename "$skill")")
        done < <(find "$CLAWHUB_DIR" -mindepth 1 -maxdepth 1 -type d -not -name '.*' -print0)
    fi
    if [ -d "$GIT_DIR" ]; then
        while IFS= read -r -d $'\0' skill; do
            all_skills+=("$(basename "$skill")")
        done < <(find "$GIT_DIR" -mindepth 1 -maxdepth 1 -type d -not -name '.*' -print0)
    fi
    all_skills=($(printf "%s\n" "${all_skills[@]}" | sort -u))

    # Status-Kategorien
    local categories=()
    categories+=('{ "synced": [] }')
    categories+=('{ "clawhub_newer": [] }')
    categories+=('{ "git_newer": [] }')
    categories+=('{ "only_clawhub": [] }')
    categories+=('{ "only_git": [] }')
    categories+=('{ "error": [] }')

    # Status für jeden Skill prüfen
    for skill in "${all_skills[@]}"; do
        local status=$(check_skill_status "$skill")
        local status_key=$(echo "$status" | jq -r 'to_entries[] | select(.key == "status") | .value')
        categories=$(echo "$categories" | jq --argjson status "$status" --arg status_key "$status_key" '.[$status_key] += [$status]')
    done

    # Ausgabe
    echo "📊 Gesamt: ${#all_skills[@]} Skills"
    echo

    # Synchronisiert
    local synced=$(echo "$categories" | jq -r '.synced | length')
    if [ "$synced" -gt 0 ]; then
        echo "✅ Synchronisiert ($synced)"
        echo "$categories" | jq -r '.synced[] | "   - \(.name)"'
        echo
    fi

    # ClawHub neuer
    local clawhub_newer=$(echo "$categories" | jq -r '.clawhub_newer | length')
    if [ "$clawhub_newer" -gt 0 ]; then
        echo "🔄 ClawHub neuer ($clawhub_newer)"
        echo "$categories" | jq -r '.clawhub_newer[] | "   - \(.name) (ClawHub: \(.last_modified.clawhub))"'
        echo
    fi

    # Git neuer
    local git_newer=$(echo "$categories" | jq -r '.git_newer | length')
    if [ "$git_newer" -gt 0 ]; then
        echo "🔄 Git neuer ($git_newer)"
        echo "$categories" | jq -r '.git_newer[] | "   - \(.name) (Git: \(.last_modified.git))"'
        echo
    fi

    # Nur in ClawHub
    local only_clawhub=$(echo "$categories" | jq -r '.only_clawhub | length')
    if [ "$only_clawhub" -gt 0 ]; then
        echo "📦 Nur in ClawHub ($only_clawhub)"
        echo "$categories" | jq -r '.only_clawhub[] | "   - \(.name)"'
        echo
    fi

    # Nur in Git
    local only_git=$(echo "$categories" | jq -r '.only_git | length')
    if [ "$only_git" -gt 0 ]; then
        echo "📁 Nur in Git ($only_git)"
        echo "$categories" | jq -r '.only_git[] | "   - \(.name)"'
        echo
    fi

    # Fehler
    local error=$(echo "$categories" | jq -r '.error | length')
    if [ "$error" -gt 0 ]; then
        echo "❌ Fehler ($error)"
        echo "$categories" | jq -r '.error[] | "   - \(.name)"'
        echo
    fi

    # State-File Info
    if [ -f "$STATE_FILE" ]; then
        local last_runs=$(jq -r '.last_sync | keys | .[-1]' "$STATE_FILE")
        if [ -n "$last_runs" ]; then
            echo "📅 Letzter automatischer Sync: $last_runs"
        fi
    fi

    echo "================================================================================"
}

main
