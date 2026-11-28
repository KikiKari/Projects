#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "0442ed3013aee6278e2506e56f3b137132a03bdebf42fbb0522b08179690f574", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "shell"}
# sync_clawhub_git.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
# auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Bidirektionale ClawHub ↔ Git Synchronisation

# Konfiguration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(dirname "$SCRIPT_DIR")"
CLAWHUB_DIR="$WORKSPACE_ROOT/skills"
GIT_DIR="$WORKSPACE_ROOT/git/skills"
BACKUP_DIR="$WORKSPACE_ROOT/backups/sync"
LOG_FILE="$WORKSPACE_ROOT/logs/sync-agent.log"

# Ignorierte Namen
IGNORED_NAMES=(".git" ".clawhub" "node_modules" "__pycache__" ".pytest_cache")
RESERVED_SKILL_NAMES=("github-clones" "skills" "backups" ".restore" "git" "Abstraktionen")
PRESERVED_TARGET_NAMES=(".git" ".clawhub" "node_modules" "__pycache__" ".pytest_cache")

# Erstelle Verzeichnisse
mkdir -p "$GIT_DIR" "$BACKUP_DIR" "$(dirname "$LOG_FILE")"

# Logging
log() {
    local message="$1"
    local level="${2:-INFO}"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local entry="[$timestamp] [$level] $message"
    echo "$entry"
    echo "$entry" >> "$LOG_FILE"
}

# Prüft ob ein Name in einem Array enthalten ist
contains_element() {
    local element="$1"
    shift
    local array=("$@")
    for item in "${array[@]}"; do
        if [[ "$item" == "$element" ]]; then
            return 0
        fi
    done
    return 1
}

# Validierung
validate_skill() {
    local skill_dir="$1"
    local skill_name
    skill_name=$(basename "$skill_dir")
    
    if contains_element "$skill_name" "${RESERVED_SKILL_NAMES[@]}"; then
        log "Validation failed: $skill_name is reserved and must not be synced as a skill" "ERROR"
        return 1
    fi
    
    if [[ ! -f "$skill_dir/SKILL.md" ]]; then
        log "Validation failed: $skill_name missing SKILL.md" "ERROR"
        return 1
    fi
    
    return 0
}

# Prüft ob ein Pfad ignoriert werden soll
is_ignored_path() {
    local path="$1"
    IFS='/' read -ra PARTS <<< "$path"
    for part in "${PARTS[@]}"; do
        if contains_element "$part" "${IGNORED_NAMES[@]}" || [[ "$part" == __pycache__* ]] || [[ "$part" == *.pyc ]]; then
            return 0
        fi
    done
    return 1
}

# Erkennt generierte Duplikatordner
is_generated_duplicate_path() {
    local root="$1"
    local rel_path="$2"
    
    if [[ -z "$rel_path" ]]; then
        return 1
    fi
    
    IFS='/' read -ra PARTS <<< "$rel_path"
    local first_part="${PARTS[0]}"
    local root_name
    root_name=$(basename "$root")
    
    if [[ "$first_part" == "$root_name" ]]; then
        return 0
    fi
    
    local prev_part=""
    for part in "${PARTS[@]}"; do
        if [[ "$part" == "$prev_part" ]]; then
            return 0
        fi
        prev_part="$part"
    done
    
    return 1
}

# Findet Dateien die am Sync teilnehmen sollen
iter_sync_files() {
    local root="$1"
    local current_root
    local rel_root
    local dir
    local file
    local file_path
    local rel_path
    
    while IFS= read -r -d '' current_root; do
        rel_root="${current_root#$root}"
        if [[ "$rel_root" == "/"* ]]; then
            rel_root="${rel_root#/}"
        fi
        
        if is_ignored_path "$rel_root"; then
            continue
        fi
        
        # Verarbeite Dateien im aktuellen Verzeichnis
        while IFS= read -r -d '' file_path; do
            file=$(basename "$file_path")
            
            if contains_element "$file" "${IGNORED_NAMES[@]}" || [[ "$file" == *.pyc ]]; then
                continue
            fi
            
            rel_path="${file_path#$root}"
            if [[ "$rel_path" == "/"* ]]; then
                rel_path="${rel_path#/}"
            fi
            
            if is_ignored_path "$rel_path"; then
                continue
            fi
            
            if is_generated_duplicate_path "$root" "$rel_path"; then
                continue
            fi
            
            if [[ "$file" == "SKILL.md" ]] && [[ "$rel_path" != "SKILL.md" ]]; then
                continue
            fi
            
            if [[ -f "$file_path" ]]; then
                echo "$file_path|$rel_path"
            fi
        done < <(find "$current_root" -maxdepth 1 -type f -print0 2>/dev/null || true)
    done < <(find "$root" -type d -print0 2>/dev/null || true)
}

# Entfernt alte synchronisierte Inhalte
reset_sync_target() {
    local target="$1"
    mkdir -p "$target"
    
    for child in "$target"/*; do
        if [[ ! -e "$child" ]]; then
            continue
        fi
        
        local child_name
        child_name=$(basename "$child")
        
        if contains_element "$child_name" "${PRESERVED_TARGET_NAMES[@]}"; then
            continue
        fi
        
        if [[ -d "$child" ]] && [[ ! -L "$child" ]]; then
            rm -rf "$child"
        elif [[ -f "$child" ]] || [[ -L "$child" ]]; then
            rm -f "$child"
        fi
    done
}

# Kopiert Sync-Dateien
copy_sync_files() {
    local source="$1"
    local target="$2"
    
    reset_sync_target "$target"
    
    local line
    while IFS= read -r line; do
        if [[ -n "$line" ]]; then
            local src_file="${line%%|*}"
            local rel_path="${line##*|}"
            local dest_file="$target/$rel_path"
            local dest_dir
            dest_dir=$(dirname "$dest_file")
            mkdir -p "$dest_dir"
            cp -f "$src_file" "$dest_file"
        fi
    done < <(iter_sync_files "$source")
}

# Erstellt Backup eines Skills
create_backup() {
    local source="$1"
    local skill_name="$2"
    local timestamp
    timestamp=$(date '+%Y%m%d_%H%M%S')
    local backup_path="$BACKUP_DIR/${skill_name}_${timestamp}"
    
    # Backup verzeichnis löschen falls es existiert
    if [[ -d "$backup_path" ]]; then
        if rm -rf "$backup_path"; then
            log "Removed existing backup: $backup_path"
        else
            log "Failed to remove existing backup $backup_path" "ERROR"
            return 1
        fi
    fi
    
    # Erstelle Backup
    if cp -r "$source" "$backup_path"; then
        log "Backup created: $backup_path"
        return 0
    else
        log "Backup failed" "ERROR"
        return 1
    fi
}

# SHA256-Hash einer Datei
get_file_hash() {
    local file_path="$1"
    
    if [[ ! -f "$file_path" ]]; then
        echo ""
        return
    fi
    
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$file_path" 2>/dev/null | cut -d' ' -f1 || echo ""
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$file_path" 2>/dev/null | cut -d' ' -f1 || echo ""
    else
        echo ""
    fi
}

# Synchronisiert ClawHub Skill zu Git
sync_to_git() {
    local skill_name="$1"
    local dry_run="${2:-true}"
    local source="$CLAWHUB_DIR/$skill_name"
    local target="$GIT_DIR/$skill_name"
    
    if ! validate_skill "$source"; then
        return 1
    fi
    
    # Backup vor Änderungen (nur wenn target existiert)
    if [[ "$dry_run" == "false" ]] && [[ -d "$target" ]]; then
        create_backup "$target" "$skill_name" || return 1
    fi
    
    # Änderungen erkennen
    local changes=()
    local line
    while IFS= read -r line; do
        if [[ -n "$line" ]]; then
            local src_file="${line%%|*}"
            local rel_path="${line##*|}"
            local tgt_file="$target/$rel_path"
            
            if [[ ! -e "$tgt_file" ]]; then
                changes+=("ADD $rel_path")
            elif [[ "$(get_file_hash "$src_file")" != "$(get_file_hash "$tgt_file")" ]]; then
                changes+=("UPDATE $rel_path")
            fi
        fi
    done < <(iter_sync_files "$source")
    
    # Dry-Run Report
    if [[ "$dry_run" == "true" ]]; then
        log "DRY-RUN: $skill_name - ${#changes[@]} changes"
        for change in "${changes[@]}"; do
            log "  $change"
        done
        return 0
    fi
    
    # Echte Synchronisation
    log "SYNC: $skill_name - Applying ${#changes[@]} changes"
    copy_sync_files "$source" "$target"
    log "SYNC: $skill_name - Complete"
    return 0
}

# Synchronisiert Git Skill zu ClawHub
sync_to_clawhub() {
    local skill_name="$1"
    local dry_run="${2:-true}"
    local source="$GIT_DIR/$skill_name"
    local target="$CLAWHUB_DIR/$skill_name"
    
    if ! validate_skill "$source"; then
        return 1
    fi
    
    # Backup vor Änderungen (nur wenn target existiert)
    if [[ "$dry_run" == "false" ]] && [[ -d "$target" ]]; then
        create_backup "$target" "$skill_name" || return 1
    fi
    
    # Änderungen erkennen
    local changes=()
    local line
    while IFS= read -r line; do
        if [[ -n "$line" ]]; then
            local src_file="${line%%|*}"
            local rel_path="${line##*|}"
            local tgt_file="$target/$rel_path"
            
            if [[ ! -e "$tgt_file" ]]; then
                changes+=("ADD $rel_path")
            elif [[ "$(get_file_hash "$src_file")" != "$(get_file_hash "$tgt_file")" ]]; then
                changes+=("UPDATE $rel_path")
            fi
        fi
    done < <(iter_sync_files "$source")
    
    # Dry-Run Report
    if [[ "$dry_run" == "true" ]]; then
        log "DRY-RUN: $skill_name - ${#changes[@]} changes"
        for change in "${changes[@]}"; do
            log "  $change"
        done
        return 0
    fi
    
    # Echte Synchronisation
    log "SYNC: $skill_name - Applying ${#changes[@]} changes"
    copy_sync_files "$source" "$target"
    log "SYNC: $skill_name - Complete"
    return 0
}

# Hauptfunktion
main() {
    local skill=""
    local direction=""
    local dry_run=true
    local force=false
    
    # Parse Argumente
    while [[ $# -gt 0 ]]; do
        case $1 in
            --skill)
                skill="$2"
                shift 2
                ;;
            --direction)
                direction="$2"
                shift 2
                ;;
            --dry-run)
                dry_run=true
                shift
                ;;
            --force)
                force=true
                dry_run=false
                shift
                ;;
            *)
                echo "Unbekannte Option: $1" >&2
                exit 1
                ;;
        esac
    done
    
    if [[ -z "$skill" ]] || [[ -z "$direction" ]]; then
        echo "Fehlende erforderliche Argumente: --skill und --direction sind erforderlich" >&2
        exit 1
    fi
    
    log "Starting sync: $skill ($direction)"
    
    local success=1
    if [[ "$direction" == "to-git" ]]; then
        sync_to_git "$skill" "$dry_run"
        success=$?
    elif [[ "$direction" == "to-clawhub" ]]; then
        sync_to_clawhub "$skill" "$dry_run"
        success=$?
    else
        echo "Ungültige Richtung: $direction" >&2
        exit 1
    fi
    
    if [[ $success -ne 0 ]]; then
        log "Sync failed" "ERROR"
        exit 1
    fi
    
    log "Sync completed"
}

# Starte Hauptfunktion wenn das Skript direkt ausgeführt wird
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
