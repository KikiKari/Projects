#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "c00c3c242951af373e1250f639392adf2a76d361a91f13b63907a5712a1ec301", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "shell"}
# sync_agent.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Permanenter ClawHub ↔ Git Sync Agent
# Multi-Node fähig, stündliche Ausführung

# Konfiguration
CLAWHUB_DIR="/home/openclaw/.openclaw/workspace/skills"
GIT_DIR="/home/openclaw/.openclaw/workspace/git/skills"
STATE_FILE="/home/openclaw/.openclaw/workspace/db/sync_state.json"
BACKUP_ROOT="/home/openclaw/.openclaw/workspace/backups/sync_agent"

# Lade externe Funktionen
SCRIPTS_DIR="/home/openclaw/.openclaw/workspace/scripts"
if [[ ! -d "$SCRIPTS_DIR" ]]; then
    echo "ERROR: Scripts directory not found: $SCRIPTS_DIR" >&2
    exit 1
fi

source "$SCRIPTS_DIR/sync_clawhub_git.sh" || {
    echo "ERROR: Failed to load sync functions from $SCRIPTS_DIR/sync_clawhub_git.sh" >&2
    exit 1
}

# Globale Variablen
DRY_RUN=false

# Lädt den Sync-State
load_state() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo '{"sync_history":[],"pending":[]}'
    fi
}

# Speichert den Sync-State
save_state() {
    local state="$1"
    mkdir -p "$(dirname "$STATE_FILE")"
    echo "$state" | jq '.' > "$STATE_FILE"
}

# Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen
get_all_skills() {
    local skills=()
    
    # Sammle Skills aus ClawHub
    if [[ -d "$CLAWHUB_DIR" ]]; then
        while IFS= read -r dir; do
            local skill_name
            skill_name=$(basename "$dir")
            if [[ ! "$skill_name" =~ ^[._] ]] && [[ -f "$dir/SKILL.md" ]]; then
                skills+=("$skill_name")
            fi
        done < <(find "$CLAWHUB_DIR" -maxdepth 1 -type d -not -path "$CLAWHUB_DIR")
    fi
    
    # Sammle Skills aus Git
    if [[ -d "$GIT_DIR" ]]; then
        while IFS= read -r dir; do
            local skill_name
            skill_name=$(basename "$dir")
            if [[ ! "$skill_name" =~ ^[._] ]] && [[ -f "$dir/SKILL.md" ]]; then
                # Füge hinzu, wenn noch nicht enthalten
                local found=false
                for s in "${skills[@]}"; do
                    if [[ "$s" == "$skill_name" ]]; then
                        found=true
                        break
                    fi
                done
                if [[ "$found" == false ]]; then
                    skills+=("$skill_name")
                fi
            fi
        done < <(find "$GIT_DIR" -maxdepth 1 -type d -not -path "$GIT_DIR")
    fi
    
    printf '%s\n' "${skills[@]}" | sort -u
}

# Initialisiert Git-Repo wenn nötig
init_git_repo() {
    local skill_path="$1"
    local skill_name="$2"
    local git_dir="$skill_path/.git"
    
    if [[ ! -d "$git_dir" ]]; then
        (
            cd "$skill_path" || return 1
            git init >/dev/null 2>&1
            git add . >/dev/null 2>&1
            git commit -m "Initial commit: ${skill_name} skill" >/dev/null 2>&1
        )
        log "Git initialized for $skill_name"
    fi
}

# Creates a timestamped tar.gz backup of a skill directory
backup_skill_dir() {
    local skill_path="$1"
    local skill_name="$2"
    
    if [[ ! -d "$skill_path" ]]; then
        return 0
    fi
    
    local timestamp
    timestamp=$(date +"%Y%m%d%H%M%S")
    local backup_dir="$BACKUP_ROOT/$timestamp"
    mkdir -p "$backup_dir"
    
    local archive_name="${skill_name}_${timestamp}.tar.gz"
    local archive_path="$backup_dir/$archive_name"
    
    tar czf "$archive_path" -C "$skill_path" . >/dev/null 2>&1
    log "Backup created for $skill_name at $archive_path"
}

# Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner
get_hashes() {
    local skill_dir="$1"
    local temp_file
    temp_file=$(mktemp)
    
    find "$skill_dir" -type f -not -path "*/.git/*" | while read -r file; do
        local rel_path
        rel_path="${file#$skill_dir/}"
        local hash
        hash=$(get_file_hash "$file")
        echo "$rel_path:$hash"
    done | sort > "$temp_file"
    
    echo "$temp_file"
}

# Bidirektionale Synchronisation eines Skills
sync_skill_bidirectional() {
    local skill_name="$1"
    local clawhub_path="$CLAWHUB_DIR/$skill_name"
    local git_path="$GIT_DIR/$skill_name"
    
    # Fall 1: Nur in ClawHub → zu Git
    if [[ -d "$clawhub_path" ]] && [[ ! -d "$git_path" ]]; then
        log "NEW in ClawHub: $skill_name → syncing to Git"
        if [[ "$DRY_RUN" == false ]]; then
            backup_skill_dir "$clawhub_path" "${skill_name}_clawhub"
        fi
        if sync_to_git "$skill_name" "$DRY_RUN"; then
            if [[ "$DRY_RUN" == false ]]; then
                init_git_repo "$git_path" "$skill_name"
            fi
            echo "synced_to_git"
            return 0
        fi
    
    # Fall 2: Nur in Git → zu ClawHub
    elif [[ -d "$git_path" ]] && [[ ! -d "$clawhub_path" ]]; then
        log "NEW in Git: $skill_name → syncing to ClawHub"
        if [[ "$DRY_RUN" == false ]]; then
            backup_skill_dir "$git_path" "${skill_name}_git"
        fi
        if sync_to_clawhub "$skill_name" "$DRY_RUN"; then
            echo "synced_to_clawhub"
            return 0
        fi
    
    # Fall 3: In beiden vorhanden → Vergleiche Hashes
    elif [[ -d "$clawhub_path" ]] && [[ -d "$git_path" ]]; then
        # Validiere beide Skills
        if ! validate_skill "$clawhub_path"; then
            log "Validation failed for ClawHub skill: $skill_name" "ERROR"
            echo "error"
            return 0
        fi
        
        if ! validate_skill "$git_path"; then
            log "Validation failed for Git skill: $skill_name" "ERROR"
            echo "error"
            return 0
        fi
        
        # Berechne Hashes
        local clawhub_hashes_file git_hashes_file
        clawhub_hashes_file=$(get_hashes "$clawhub_path")
        git_hashes_file=$(get_hashes "$git_path")
        
        if ! cmp -s "$clawhub_hashes_file" "$git_hashes_file"; then
            log "Content difference detected for: $skill_name"
            
            # Bestimme Richtung basierend auf Modifikationszeit
            local clawhub_mtime git_mtime direction
            clawhub_mtime=$(stat -c %Y "$clawhub_path")
            git_mtime=$(stat -c %Y "$git_path")
            
            if (( clawhub_mtime >= git_mtime )); then
                direction="to-git"
            else
                direction="to-clawhub"
            fi
            
            log "UPDATE: $skill_name → syncing $direction"
            
            if [[ "$DRY_RUN" == false ]]; then
                backup_skill_dir "$clawhub_path" "${skill_name}_clawhub"
                backup_skill_dir "$git_path" "${skill_name}_git"
            fi
            
            local sync_func="sync_to_git"
            if [[ "$direction" == "to-clawhub" ]]; then
                sync_func="sync_to_clawhub"
            fi
            
            if "$sync_func" "$skill_name" "$DRY_RUN"; then
                if [[ "$DRY_RUN" == false ]] && [[ "$direction" == "to-git" ]]; then
                    (
                        cd "$git_path" || return 1
                        git add . >/dev/null 2>&1
                        git commit -m "Sync from ClawHub content diff: $(date '+%Y-%m-%d %H:%M')" >/dev/null 2>&1
                    )
                fi
                echo "${direction/#to-/updated_}"
                rm -f "$clawhub_hashes_file" "$git_hashes_file"
                return 0
            else
                log "Failed to sync $skill_name to Git after content diff" "ERROR"
                rm -f "$clawhub_hashes_file" "$git_hashes_file"
                echo "error"
                return 0
            fi
        else
            log "Content is identical for: $skill_name"
            rm -f "$clawhub_hashes_file" "$git_hashes_file"
            echo "no_change"
            return 0
        fi
        
        rm -f "$clawhub_hashes_file" "$git_hashes_file"
    fi
    
    echo "no_change"
}

# Hauptfunktion des Sync-Agents
main() {
    # Parse Argumente
    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            *)
                echo "Unknown option: $1" >&2
                exit 1
                ;;
        esac
    done
    
    log "=== ClawHub ↔ Git Sync Agent gestartet ==="
    
    # Lade State
    local state
    state=$(load_state)
    
    # Finde alle Skills
    local all_skills
    all_skills=$(get_all_skills)
    local skill_count
    skill_count=$(echo "$all_skills" | wc -l)
    log "Gefundene Skills: $skill_count"
    
    # Initialisiere Ergebnisstruktur
    declare -A results=(
        ["synced_to_git"]=""
        ["synced_to_clawhub"]=""
        ["updated_git"]=""
        ["updated_clawhub"]=""
        ["no_change"]=""
        ["errors"]=""
    )
    
    # Prozessiere jeden Skill
    while IFS= read -r skill; do
        [[ -n "$skill" ]] || continue
        local result
        result=$(sync_skill_bidirectional "$skill") || {
            log "ERROR syncing $skill: $result" "ERROR"
            results["errors"]+="$skill "
            continue
        }
        
        case "$result" in
            synced_to_git)     results["synced_to_git"]+="$skill " ;;
            synced_to_clawhub) results["synced_to_clawhub"]+="$skill " ;;
            updated_git)       results["updated_git"]+="$skill " ;;
            updated_clawhub)   results["updated_clawhub"]+="$skill " ;;
            no_change)         results["no_change"]+="$skill " ;;
            error)             results["errors"]+="$skill " ;;
        esac
    done <<< "$all_skills"
    
    # Zusammenfassung
    log ""
    log "=== SYNC ZUSAMMENFASSUNG ==="
    log "Neu in Git: $(echo "${results[synced_to_git]}" | wc -w) - ${results[synced_to_git]}"
    log "Neu in ClawHub: $(echo "${results[synced_to_clawhub]}" | wc -w) - ${results[synced_to_clawhub]}"
    log "Git aktualisiert: $(echo "${results[updated_git]}" | wc -w) - ${results[updated_git]}"
    log "ClawHub aktualisiert: $(echo "${results[updated_clawhub]}" | wc -w) - ${results[updated_clawhub]}"
    log "Keine Änderung: $(echo "${results[no_change]}" | wc -w)"
    log "Fehler: $(echo "${results[errors]}" | wc -w) - ${results[errors]}"
    
    # Aktualisiere State bei Nicht-Dry-Run
    if [[ "$DRY_RUN" == false ]]; then
        local timestamp
        timestamp=$(date -Iseconds)
        
        # Erstelle JSON für neue Historie
        local new_entry
        new_entry=$(jq -n \
            --arg ts "$timestamp" \
            --argjson synced_to_git "[\"$(echo "${results[synced_to_git]}" | xargs -n1 | tr '\n' '" "')\"]" \
            --argjson synced_to_clawhub "[\"$(echo "${results[synced_to_clawhub]}" | xargs -n1 | tr '\n' '" "')\"]" \
            --argjson updated_git "[\"$(echo "${results[updated_git]}" | xargs -n1 | tr '\n' '" "')\"]" \
            --argjson updated_clawhub "[\"$(echo "${results[updated_clawhub]}" | xargs -n1 | tr '\n' '" "')\"]" \
            --argjson no_change "[\"$(echo "${results[no_change]}" | xargs -n1 | tr '\n' '" "')\"]" \
            --argjson errors "[\"$(echo "${results[errors]}" | xargs -n1 | tr '\n' '" "')\"]" \
            '{
                timestamp: $ts,
                results: {
                    synced_to_git: ($synced_to_git | map(select(length > 0))),
                    synced_to_clawhub: ($synced_to_clawhub | map(select(length > 0))),
                    updated_git: ($updated_git | map(select(length > 0))),
                    updated_clawhub: ($updated_clawhub | map(select(length > 0))),
                    no_change: ($no_change | map(select(length > 0))),
                    errors: ($errors | map(select(length > 0)))
                }
            }')
        
        # Aktualisiere State
        local updated_state
        updated_state=$(echo "$state" | jq \
            --argjson entry "$new_entry" \
            '.sync_history |= (. + [$entry] | .[-100:])')
        
        save_state "$updated_state"
    fi
    
    log "=== Sync Agent beendet ==="
    log ""
}

# Starte Hauptprogramm
main "$@"
