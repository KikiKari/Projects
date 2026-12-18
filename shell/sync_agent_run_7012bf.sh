#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "c9d7c228fd9c81f3bb05bc015d6ba9827384403320e0a8cb02d47005b31b960b", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "shell"}
# sync_agent_run.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
# auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# ClawHub ↔ Git Sync Agent - Produktionslauf

# Importiere Hilfsfunktionen aus sync_clawhub_git.sh
# (Annahme: Diese Datei existiert und exportiert die gleichen Funktionen wie das Python-Modul)
SCRIPTS_DIR="/home/openclaw/.openclaw/workspace/scripts"
source "${SCRIPTS_DIR}/sync_clawhub_git.sh" || {
    echo "Fehler: Konnte ${SCRIPTS_DIR}/sync_clawhub_git.sh nicht laden." >&2
    exit 1
}

CLAWHUB_DIR="/home/openclaw/.openclaw/workspace/skills"
GIT_DIR="/home/openclaw/.openclaw/workspace/git/skills"

# Hilfsfunktion: Modifikationszeit des neuesten Files in einem Verzeichnis (ohne .git)
file_mtime() {
    local path="$1"
    local mtime=0
    local file
    while IFS= read -r -d '' file; do
        if [[ "$file" != *".git"* ]]; then
            local current_mtime
            current_mtime=$(stat -c '%Y' "$file" 2>/dev/null || echo 0)
            if (( current_mtime > mtime )); then
                mtime=$current_mtime
            fi
        fi
    done < <(find "$path" -type f -print0 2>/dev/null)
    echo "$mtime"
}

log() {
    local msg="$1"
    local level="${2:-INFO}"
    if [[ "$level" == "ERROR" ]]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $msg" >&2
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $msg"
    fi
}

log "======================================================================"
log "CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF"
log "Zeitstempel: $(date -Iseconds)"
log "======================================================================"

# Sammle Skill-Namen (Verzeichnisse ohne führende Punkte)
clawhub_skills=()
git_skills=()

if [[ -d "$CLAWHUB_DIR" ]]; then
    while IFS= read -r -d '' dir; do
        name=$(basename "$dir")
        if [[ "$name" != .* ]]; then
            clawhub_skills+=("$name")
        fi
    done < <(find "$CLAWHUB_DIR" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)
fi

if [[ -d "$GIT_DIR" ]]; then
    while IFS= read -r -d '' dir; do
        name=$(basename "$dir")
        if [[ "$name" != .* ]]; then
            git_skills+=("$name")
        fi
    done < <(find "$GIT_DIR" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)
fi

# Sortiere Arrays
IFS=$'\n' clawhub_skills=($(sort <<<"${clawhub_skills[*]}")); unset IFS
IFS=$'\n' git_skills=($(sort <<<"${git_skills[*]}")); unset IFS

# Initialisiere Ergebnis-Arrays
declare -a synced_to_git=()
declare -a synced_to_clawhub=()
declare -a up_to_date=()
declare -a errors=()

# Hilfsfunktion zum Hinzufügen zu Arrays
add_to() {
    local arr_name="$1"
    local value="$2"
    eval "$arr_name+=(\"\$value\")"
}

# 1. NEU in ClawHub → zu Git syncen
log ""
log "[PHASE 1] ClawHub → Git Synchronisation"
log "----------------------------------------"

# Differenz: in ClawHub, aber nicht in Git
for skill in "${clawhub_skills[@]}"; do
    found=false
    for g in "${git_skills[@]}"; do
        if [[ "$skill" == "$g" ]]; then
            found=true
            break
        fi
    done
    if [[ "$found" == "false" ]]; then
        skill_path="$CLAWHUB_DIR/$skill"
        if validate_skill "$skill_path"; then
            log "→ Synchronisiere $skill zu Git..."
            if sync_to_git "$skill" false; then
                git_path="$GIT_DIR/$skill"
                cd "$git_path"
                git init -q 2>/dev/null || true
                git add . -f 2>/dev/null || true
                dt=$(date '+%Y-%m-%d %H:%M')
                git commit -m "Initial: $skill" -q 2>/dev/null || true
                add_to synced_to_git "$skill"
                log "  ✓ $skill synchronisiert & Git initialisiert"
            else
                add_to errors "$skill (sync failed)"
            fi
        else
            add_to errors "$skill (invalid)"
        fi
    fi
done

# 2. In beiden - prüfe Änderungen
log ""
log "[PHASE 2] Prüfe existierende Skills auf Änderungen"
log "--------------------------------------------------"

# Schnittmenge: in beiden Verzeichnissen
for skill in "${clawhub_skills[@]}"; do
    found=false
    for g in "${git_skills[@]}"; do
        if [[ "$skill" == "$g" ]]; then
            found=true
            break
        fi
    done
    if [[ "$found" == "true" ]]; then
        c_mtime=$(file_mtime "$CLAWHUB_DIR/$skill")
        g_mtime=$(file_mtime "$GIT_DIR/$skill")
        diff=$((c_mtime - g_mtime))

        if (( diff > 60 || diff < -60 )); then
            if (( diff > 0 )); then
                log "→ $skill: ClawHub neuer (+${diff}s) → sync zu Git"
                if sync_to_git "$skill" false; then
                    git_path="$GIT_DIR/$skill"
                    cd "$git_path"
                    git add . -f 2>/dev/null || true
                    dt=$(date '+%Y-%m-%d %H:%M')
                    git commit -m "Sync from ClawHub: $dt" -q 2>/dev/null || true
                    add_to synced_to_git "$skill"
                else
                    add_to errors "$skill (update failed)"
                fi
            else
                log "→ $skill: Git neuer (+$((-diff))s) → sync zu ClawHub"
                if sync_to_clawhub "$skill" false; then
                    add_to synced_to_clawhub "$skill"
                else
                    add_to errors "$skill (update failed)"
                fi
            fi
        else
            add_to up_to_date "$skill"
        fi
    fi
done

# ZUSAMMENFASSUNG
log ""
log "======================================================================"
log "SYNCHRONISATION ABGESCHLOSSEN"
log "======================================================================"
log "Zu Git synchronisiert:     ${#synced_to_git[@]}"
if (( ${#synced_to_git[@]} > 0 )); then
    log "  $(IFS=', '; echo "${synced_to_git[*]}")"
fi
log "Zu ClawHub synchronisiert: ${#synced_to_clawhub[@]}"
if (( ${#synced_to_clawhub[@]} > 0 )); then
    log "  $(IFS=', '; echo "${synced_to_clawhub[*]}")"
fi
log "Bereits aktuell:           ${#up_to_date[@]}"
log "Fehler:                    ${#errors[@]}"
if (( ${#errors[@]} > 0 )); then
    log "  $(IFS=', '; echo "${errors[*]}")"
fi
log "======================================================================"

# Speichere State
STATE_DIR="/home/openclaw/.openclaw/workspace/db"
STATE_FILE="$STATE_DIR/sync_state.json"
mkdir -p "$STATE_DIR"

# Erstelle JSON manuell (ohne jq)
last_run=$(date -Iseconds)

{
    echo "{"
    echo "  \"last_run\": \"$last_run\","
    echo "  \"results\": {"
    
    # synced_to_git
    echo -n "    \"synced_to_git\": ["
    first=true
    for item in "${synced_to_git[@]}"; do
        if [[ "$first" == "true" ]]; then
            first=false
        else
            echo -n ", "
        fi
        echo -n "\"$item\""
    done
    echo "],"
    
    # synced_to_clawhub
    echo -n "    \"synced_to_clawhub\": ["
    first=true
    for item in "${synced_to_clawhub[@]}"; do
        if [[ "$first" == "true" ]]; then
            first=false
        else
            echo -n ", "
        fi
        echo -n "\"$item\""
    done
    echo "],"
    
    # up_to_date
    echo -n "    \"up_to_date\": ["
    first=true
    for item in "${up_to_date[@]}"; do
        if [[ "$first" == "true" ]]; then
            first=false
        else
            echo -n ", "
        fi
        echo -n "\"$item\""
    done
    echo "],"
    
    # errors
    echo -n "    \"errors\": ["
    first=true
    for item in "${errors[@]}"; do
        if [[ "$first" == "true" ]]; then
            first=false
        else
            echo -n ", "
        fi
        echo -n "\"$item\""
    done
    echo "]"
    
    echo "  }"
    echo "}"
} > "$STATE_FILE"

log "State gespeichert: $STATE_FILE"
