#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "1ac0357f59ddb152113030b77c53a7760287b9f1880163bb8d09d709977b7676", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "shell"}
# sync_agent_cron.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
# auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# ClawHub ↔ Git Sync Agent - Cron Version mit Dry-Run + Auto-Sync

CLAWHUB_DIR="/home/openclaw/.openclaw/workspace/skills"
GIT_DIR="/home/openclaw/.openclaw/workspace/git/skills"
LOG_FILE="/home/openclaw/.openclaw/workspace/logs/sync-agent.log"
STATE_FILE="/home/openclaw/.openclaw/workspace/db/sync_state.json"

# Lade externe Funktionen (simuliert den Python-Import)
source "/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.sh"

file_mtime() {
    local path="$1"
    local files
    files=$(find "$path" -type f -not -path "*/.git/*" 2>/dev/null || true)
    if [[ -z "$files" ]]; then
        echo 0
        return
    fi
    stat -c %Y $files 2>/dev/null | sort -nr | head -1 || echo 0
}

write_to_log() {
    local message="$1"
    local level="${2:-INFO}"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local entry="[${timestamp}] [${level}] ${message}"
    echo "$entry"
    echo "$entry" >> "$LOG_FILE"
}

# Überschreibe die Log-Funktion in den geladenen Funktionen
log() {
    write_to_log "$@"
}

write_to_log "======================================================================"
write_to_log "CLAWHUB ↔ GIT SYNC AGENT - CRON LAUF"
write_to_log "Zeitstempel: $(date --iso-8601=seconds)"
write_to_log "======================================================================"

# Hole Skill-Verzeichnisse
mapfile -t clawhub_skills < <(find "$CLAWHUB_DIR" -maxdepth 1 -type d -not -name ".*" -exec basename {} \; 2>/dev/null || true)
mapfile -t git_skills < <(find "$GIT_DIR" -maxdepth 1 -type d -not -name ".*" -exec basename {} \; 2>/dev/null || true)

# Konvertiere Arrays zu Sets
declare -A clawhub_set git_set
for skill in "${clawhub_skills[@]}"; do clawhub_set["$skill"]=1; done
for skill in "${git_skills[@]}"; do git_set["$skill"]=1; done

# DRY-RUN: Erkenne Änderungen
write_to_log ""
write_to_log "[DRY-RUN] Analysiere Änderungen..."

# Initialisiere Änderungsvariablen
declare -a new_in_clawhub=()
declare -a new_in_git=()
declare -a clawhub_newer=()
declare -a git_newer=()
declare -a synced=()

# 1. Neue Skills finden
for skill in "${clawhub_skills[@]}"; do
    if [[ -z "${git_set[$skill]:-}" ]]; then
        new_in_clawhub+=("$skill")
    fi
done

for skill in "${git_skills[@]}"; do
    if [[ -z "${clawhub_set[$skill]:-}" ]]; then
        new_in_git+=("$skill")
    fi
done

# 2. Existierende prüfen
declare -a in_both=()
for skill in "${clawhub_skills[@]}"; do
    if [[ -n "${git_set[$skill]:-}" ]]; then
        in_both+=("$skill")
    fi
done

for skill in "${in_both[@]}"; do
    c_mtime=$(file_mtime "$CLAWHUB_DIR/$skill")
    g_mtime=$(file_mtime "$GIT_DIR/$skill")
    diff=$((c_mtime - g_mtime))
    
    if (( ${diff#-} > 60 )); then
        if (( diff > 0 )); then
            clawhub_newer+=("$skill:$diff")
        else
            git_newer+=("$skill:${diff#-}")
        fi
    else
        synced+=("$skill")
    fi
done

# Sortiere Arrays
IFS=$'\n' new_in_clawhub=($(sort <<<"${new_in_clawhub[*]}"))
IFS=$'\n' new_in_git=($(sort <<<"${new_in_git[*]}"))
IFS=$'\n' synced=($(sort <<<"${synced[*]}"))
unset IFS

# Report
total_changes=$((${#new_in_clawhub[@]} + ${#new_in_git[@]} + ${#clawhub_newer[@]} + ${#git_newer[@]}))
write_to_log "Neu in ClawHub: ${#new_in_clawhub[@]}"
write_to_log "Neu in Git: ${#new_in_git[@]}"
write_to_log "ClawHub neuer: ${#clawhub_newer[@]}"
write_to_log "Git neuer: ${#git_newer[@]}"
write_to_log "Synchron: ${#synced[@]}"

if (( total_changes == 0 )); then
    write_to_log ""
    write_to_log "✅ Keine Änderungen erkannt. Sync nicht nötig."
    write_to_log "======================================================================"
    exit 0
fi

write_to_log ""
write_to_log "🔄 $total_changes Änderungen erkannt - starte Synchronisation..."

# ECHTE SYNCHRONISATION
declare -a synced_to_git=()
declare -a synced_to_clawhub=()
declare -a up_to_date=()
declare -a errors=()

# 1. NEU in ClawHub → zu Git
for skill in "${new_in_clawhub[@]}"; do
    if validate_skill "$CLAWHUB_DIR/$skill"; then
        write_to_log "→ Synchronisiere $skill zu Git..."
        if sync_to_git "$skill" false; then
            (
                cd "$GIT_DIR/$skill"
                git init -q 2>/dev/null || true
                git add . -f 2>/dev/null || true
                git commit -m "Initial: $skill" -q 2>/dev/null || true
            )
            synced_to_git+=("$skill")
            write_to_log "  ✓ $skill synchronisiert"
        else
            errors+=("$skill (invalid)")
        fi
    else
        write_to_log "  ✗ ERROR: $skill - Validation failed" "ERROR"
        errors+=("$skill")
    fi
done

# 2. NEU in Git → zu ClawHub
for skill in "${new_in_git[@]}"; do
    if validate_skill "$GIT_DIR/$skill"; then
        write_to_log "→ Synchronisiere $skill zu ClawHub..."
        if sync_to_clawhub "$skill" false; then
            synced_to_clawhub+=("$skill")
            write_to_log "  ✓ $skill synchronisiert"
        else
            errors+=("$skill (invalid)")
        fi
    else
        write_to_log "  ✗ ERROR: $skill - Validation failed" "ERROR"
        errors+=("$skill")
    fi
done

# 3. Updates
for item in "${clawhub_newer[@]}"; do
    skill=${item%%:*}
    diff=${item#*:}
    write_to_log "→ Update $skill (ClawHub +${diff%.0f}s neuer)..."
    if sync_to_git "$skill" false; then
        (
            cd "$GIT_DIR/$skill"
            git add . -f 2>/dev/null || true
            dt=$(date '+%Y-%m-%d %H:%M')
            git commit -m "Sync from ClawHub: $dt" -q 2>/dev/null || true
        )
        synced_to_git+=("$skill")
        write_to_log "  ✓ $skill aktualisiert"
    else
        write_to_log "  ✗ ERROR: $skill - Sync failed" "ERROR"
        errors+=("$skill")
    fi
done

for item in "${git_newer[@]}"; do
    skill=${item%%:*}
    diff=${item#*:}
    write_to_log "→ Update $skill (Git +${diff%.0f}s neuer)..."
    if sync_to_clawhub "$skill" false; then
        synced_to_clawhub+=("$skill")
        write_to_log "  ✓ $skill aktualisiert"
    else
        write_to_log "  ✗ ERROR: $skill - Sync failed" "ERROR"
        errors+=("$skill")
    fi
done

up_to_date=("${synced[@]}")

# ZUSAMMENFASSUNG
write_to_log ""
write_to_log "======================================================================"
write_to_log "SYNCHRONISATION ABGESCHLOSSEN"
write_to_log "======================================================================"
write_to_log "Zu Git synchronisiert:     ${#synced_to_git[@]}"
write_to_log "Zu ClawHub synchronisiert: ${#synced_to_clawhub[@]}"
write_to_log "Bereits aktuell:           ${#up_to_date[@]}"
write_to_log "Fehler:                    ${#errors[@]}"
if (( ${#errors[@]} > 0 )); then
    error_list=$(printf "%s, " "${errors[@]}")
    error_list=${error_list%, }
    write_to_log "  Fehlerhafte: $error_list"
fi
write_to_log "======================================================================"

# State speichern
mkdir -p "$(dirname "$STATE_FILE")"

# Erstelle JSON-State manuell
{
    echo "{"
    echo "  \"last_run\": \"$(date --iso-8601=seconds)\","
    echo "  \"results\": {"
    echo "    \"synced_to_git\": [$(printf '"%s", ' "${synced_to_git[@]}" | sed 's/, $//')],"
    echo "    \"synced_to_clawhub\": [$(printf '"%s", ' "${synced_to_clawhub[@]}" | sed 's/, $//')],"
    echo "    \"up_to_date\": [$(printf '"%s", ' "${up_to_date[@]}" | sed 's/, $//')],"
    echo "    \"errors\": [$(printf '"%s", ' "${errors[@]}" | sed 's/, $//')]"
    echo "  },"
    echo "  \"changes_detected\": {"
    echo "    \"new_in_clawhub\": ${#new_in_clawhub[@]},"
    echo "    \"new_in_git\": ${#new_in_git[@]},"
    echo "    \"clawhub_newer\": ${#clawhub_newer[@]},"
    echo "    \"git_newer\": ${#git_newer[@]},"
    echo "    \"synced\": ${#synced[@]}"
    echo "  }"
    echo "}"
} > "$STATE_FILE"

write_to_log "State gespeichert: $STATE_FILE"
