#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "6f3884b806211fd610b207f56f5b09b3a24ccea50f4d8587259c446ccc3c5016", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "shell"}
# sync_agent.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Permanenter ClawHub ↔ Git Sync Agent
# Multi-Node fähig, stündliche Ausführung

# Konfiguration
readonly CLAWHUB_DIR="/home/openclaw/.openclaw/workspace/skills"
readonly GIT_DIR="/home/openclaw/.openclaw/workspace/git/skills"
readonly STATE_FILE="/home/openclaw/.openclaw/workspace/db/sync_state.json"
readonly SCRIPTS_DIR="/home/openclaw/.openclaw/workspace/scripts"

# Lade externe Funktionen
source "${SCRIPTS_DIR}/sync_clawhub_git.sh"

# Globale Variablen für Statistik
declare -a synced_to_git=()
declare -a synced_to_clawhub=()
declare -a updated_git=()
declare -a updated_clawhub=()
declare -a no_change=()
declare -a errors=()

log() {
    local message="$1"
    local level="${2:-INFO}"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $message" >&2
}

load_state() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo '{"sync_history":[],"pending":[]}'
    fi
}

save_state() {
    local state_content="$1"
    mkdir -p "$(dirname "$STATE_FILE")"
    echo "$state_content" > "$STATE_FILE"
}

get_all_skills() {
    local skills=()
    local skill_name
    
    # Skills aus ClawHub
    while IFS= read -r dir; do
        skill_name=$(basename "$dir")
        if [[ ! "$skill_name" =~ ^\. ]] && [[ ! " ${RESERVED_SKILL_NAMES[@]} " =~ " $skill_name " ]] && [[ -f "$dir/SKILL.md" ]]; then
            skills+=("$skill_name")
        fi
    done < <(find "$CLAWHUB_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null || true)
    
    # Skills aus Git hinzufügen
    while IFS= read -r dir; do
        skill_name=$(basename "$dir")
        if [[ ! "$skill_name" =~ ^\. ]] && [[ ! " ${RESERVED_SKILL_NAMES[@]} " =~ " $skill_name " ]] && [[ -f "$dir/SKILL.md" ]]; then
            # Prüfen ob Skill noch nicht in Liste ist
            local found=false
            for existing in "${skills[@]}"; do
                if [[ "$existing" == "$skill_name" ]]; then
                    found=true
                    break
                fi
            done
            if [[ "$found" == false ]]; then
                skills+=("$skill_name")
            fi
        fi
    done < <(find "$GIT_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null || true)
    
    # Sortieren und ausgeben
    printf '%s\n' "${skills[@]}" | sort -u
}

init_git_repo() {
    local skill_path="$1"
    local skill_name="$2"
    
    if [[ ! -d "$skill_path/.git" ]]; then
        pushd "$skill_path" >/dev/null || return 1
        git init >/dev/null 2>&1
        git add . >/dev/null 2>&1
        git commit -m "Initial commit: $skill_name skill" >/dev/null 2>&1
        popd >/dev/null || return 1
        log "Git initialized for $skill_name"
    fi
}

preview_changes() {
    local source_dir="$1"
    local target_dir="$2"
    local changes=()
    
    while IFS= read -r file_info; do
        local src_file=$(echo "$file_info" | cut -d'|' -f1)
        local rel_path=$(echo "$file_info" | cut -d'|' -f2)
        local tgt_file="$target_dir/$rel_path"
        
        if [[ ! -e "$tgt_file" ]]; then
            changes+=("ADD $rel_path")
        else
            local src_hash
            local tgt_hash
            src_hash=$(get_file_hash "$src_file")
            tgt_hash=$(get_file_hash "$tgt_file")
            
            if [[ "$src_hash" != "$tgt_hash" ]]; then
                changes+=("UPDATE $rel_path")
            fi
        fi
    done < <(iter_sync_files "$source_dir")
    
    printf '%s\n' "${changes[@]}"
}

newest_mtime() {
    local skill_dir="$1"
    local newest=0
    
    while IFS= read -r file_info; do
        local file_path=$(echo "$file_info" | cut -d'|' -f1)
        if [[ -f "$file_path" ]]; then
            local mtime
            mtime=$(stat -c %Y "$file_path" 2>/dev/null || echo "0")
            if (( mtime > newest )); then
                newest=$mtime
            fi
        fi
    done < <(iter_sync_files "$skill_dir")
    
    echo "$newest"
}

sync_skill_bidirectional() {
    local skill_name="$1"
    local clawhub_path="$CLAWHUB_DIR/$skill_name"
    local git_path="$GIT_DIR/$skill_name"
    local result="no_change"
    
    # Fall 1: Nur in ClawHub → zu Git
    if [[ -d "$clawhub_path" ]] && [[ ! -d "$git_path" ]]; then
        log "NEW in ClawHub: $skill_name → syncing to Git"
        if sync_to_git "$skill_name" "false"; then
            init_git_repo "$git_path" "$skill_name"
            result="synced_to_git"
        fi
    
    # Fall 2: Nur in Git → zu ClawHub
    elif [[ -d "$git_path" ]] && [[ ! -d "$clawhub_path" ]]; then
        log "NEW in Git: $skill_name → syncing to ClawHub"
        if sync_to_clawhub "$skill_name" "false"; then
            result="synced_to_clawhub"
        fi
    
    # Fall 3: In beiden vorhanden
    elif [[ -d "$clawhub_path" ]] && [[ -d "$git_path" ]]; then
        # Validierung
        if ! validate_skill "$clawhub_path"; then
            log "Validation failed for ClawHub skill: $skill_name" "ERROR"
            result="error"
            echo "$result"
            return
        fi
        
        if ! validate_skill "$git_path"; then
            log "Validation failed for Git skill: $skill_name" "ERROR"
            result="error"
            echo "$result"
            return
        fi
        
        local clawhub_changes
        local git_changes
        clawhub_changes=$(preview_changes "$clawhub_path" "$git_path")
        git_changes=$(preview_changes "$git_path" "$clawhub_path")
        
        if [[ -z "$clawhub_changes" ]] && [[ -z "$git_changes" ]]; then
            log "Content is identical for: $skill_name"
            result="no_change"
        elif [[ -n "$clawhub_changes" ]] && [[ -z "$git_changes" ]]; then
            log "Content difference detected for: $skill_name"
            log "UPDATE: $skill_name ClawHub content is newer or different → syncing to Git"
            if sync_to_git "$skill_name" "false"; then
                pushd "$git_path" >/dev/null || return 1
                git add . >/dev/null 2>&1
                git commit -m "Sync from ClawHub content diff: $(date '+%Y-%m-%d %H:%M')" >/dev/null 2>&1
                popd >/dev/null || return 1
                result="updated_git"
            else
                log "Failed to sync $skill_name to Git after content diff" "ERROR"
                result="error"
            fi
        elif [[ -z "$clawhub_changes" ]] && [[ -n "$git_changes" ]]; then
            log "Content difference detected for: $skill_name"
            log "UPDATE: $skill_name Git content is newer or different → syncing to ClawHub"
            if sync_to_clawhub "$skill_name" "false"; then
                result="updated_clawhub"
            else
                log "Failed to sync $skill_name to ClawHub after content diff" "ERROR"
                result="error"
            fi
        else
            log "Content difference detected for: $skill_name"
            local clawhub_mtime
            local git_mtime
            clawhub_mtime=$(newest_mtime "$clawhub_path")
            git_mtime=$(newest_mtime "$git_path")
            
            if (( clawhub_mtime >= git_mtime )); then
                log "UPDATE: $skill_name ClawHub content is newer or different → syncing to Git"
                if sync_to_git "$skill_name" "false"; then
                    pushd "$git_path" >/dev/null || return 1
                    git add . >/dev/null 2>&1
                    git commit -m "Sync from ClawHub content diff: $(date '+%Y-%m-%d %H:%M')" >/dev/null 2>&1
                    popd >/dev/null || return 1
                    result="updated_git"
                else
                    log "Failed to sync $skill_name to Git after content diff" "ERROR"
                    result="error"
                fi
            else
                log "UPDATE: $skill_name Git content is newer or different → syncing to ClawHub"
                if sync_to_clawhub "$skill_name" "false"; then
                    result="updated_clawhub"
                else
                    log "Failed to sync $skill_name to ClawHub after content diff" "ERROR"
                    result="error"
                fi
            fi
        fi
    fi
    
    echo "$result"
}

main() {
    log "=== ClawHub ↔ Git Sync Agent gestartet ==="
    
    # Load previous state
    local state
    state=$(load_state)
    local all_skills
    mapfile -t all_skills < <(get_all_skills)
    log "Gefundene Skills: ${#all_skills[@]}"
    
    # Dry-Run Phase: only report changes, no actual modifications
    log "--- Dry-Run Phase Start ---"
    for skill in "${all_skills[@]}"; do
        sync_to_git "$skill" "true"
        sync_to_clawhub "$skill" "true"
    done
    log "--- Dry-Run Phase End ---"
    
    # Actual Sync Phase
    for skill in "${all_skills[@]}"; do
        local result
        result=$(sync_skill_bidirectional "$skill") || {
            log "ERROR syncing $skill: $?" "ERROR"
            errors+=("$skill")
            continue
        }
        
        case "$result" in
            "synced_to_git")
                synced_to_git+=("$skill")
                ;;
            "synced_to_clawhub")
                synced_to_clawhub+=("$skill")
                ;;
            "updated_git")
                updated_git+=("$skill")
                ;;
            "updated_clawhub")
                updated_clawhub+=("$skill")
                ;;
            "no_change")
                no_change+=("$skill")
                ;;
            "error")
                errors+=("$skill")
                ;;
        esac
    done
    
    # Zusammenfassung
    log "\n=== SYNC ZUSAMMENFASSUNG ==="
    log "Neu in Git: ${#synced_to_git[@]} - ${synced_to_git[*]:-}"
    log "Neu in ClawHub: ${#synced_to_clawhub[@]} - ${synced_to_clawhub[*]:-}"
    log "Git aktualisiert: ${#updated_git[@]} - ${updated_git[*]:-}"
    log "ClawHub aktualisiert: ${#updated_clawhub[@]} - ${updated_clawhub[*]:-}"
    log "Keine Änderung: ${#no_change[@]}"
    log "Fehler: ${#errors[@]} - ${errors[*]:-}"
    
    # State speichern
    local timestamp
    timestamp=$(date -Iseconds)
    
    # JSON für Ergebnisse erstellen
    local results_json="{\"synced_to_git\":[\"$(IFS='","'; echo "${synced_to_git[*]}")\"],\"synced_to_clawhub\":[\"$(IFS='","'; echo "${synced_to_clawhub[*]}")\"],\"updated_git\":[\"$(IFS='","'; echo "${updated_git[*]}")\"],\"updated_clawhub\":[\"$(IFS='","'; echo "${updated_clawhub[*]}")\"],\"no_change\":[\"$(IFS='","'; echo "${no_change[*]}")\"],\"errors\":[\"$(IFS='","'; echo "${errors[*]}")\"]}"
    
    # History aktualisieren (vereinfachte Version)
    local new_entry="{\"timestamp\":\"$timestamp\",\"results\":$results_json}"
    
    # State aktualisieren (vereinfachte Logik)
    local updated_state="{\"sync_history\":[{\"timestamp\":\"$timestamp\",\"results\":{\"synced_to_git\":[\"$(IFS='","'; echo "${synced_to_git[*]}")\"],\"synced_to_clawhub\":[\"$(IFS='","'; echo "${synced_to_clawhub[*]}")\"],\"updated_git\":[\"$(IFS='","'; echo "${updated_git[*]}")\"],\"updated_clawhub\":[\"$(IFS='","'; echo "${updated_clawhub[*]}")\"],\"no_change\":[\"$(IFS='","'; echo "${no_change[*]}")\"],\"errors\":[\"$(IFS='","'; echo "${errors[*]}")\"]}}],\"pending\":[]}"
    
    save_state "$updated_state"
    
    log "=== Sync Agent beendet ==="
}

# Hauptprogramm aufrufen
main "$@"
