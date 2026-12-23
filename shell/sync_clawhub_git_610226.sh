#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "a38a5c4557208a56e146a1627e0ef24a434ad51f8534752de984b119f08d018c", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "shell"}
# sync_clawhub_git.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Bidirektionale ClawHub ↔ Git Synchronisation

CLAWHUB_DIR="/home/openclaw/.openclaw/workspace/skills"
GIT_DIR="/home/openclaw/.openclaw/workspace/git/skills"
BACKUP_DIR="/home/openclaw/.openclaw/workspace/backups/sync"
LOG_FILE="/home/openclaw/.openclaw/workspace/logs/sync-agent.log"

mkdir -p "$GIT_DIR" "$BACKUP_DIR" "$(dirname "$LOG_FILE")"

log() {
    local message="$1"
    local level="${2:-INFO}"
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
    local entry="[$timestamp] [$level] $message"
    printf '%s\n' "$entry"
    printf '%s\n' "$entry" >> "$LOG_FILE"
}

validate_skill() {
    local skill_dir="$1"
    if [[ ! -e "$skill_dir/SKILL.md" ]]; then
        log "Validation failed: $(basename "$skill_dir") missing SKILL.md" "ERROR"
        return 1
    fi
}

create_backup() {
    local source="$1"
    local skill_name="$2"
    local timestamp
    timestamp="$(date '+%Y%m%d_%H%M%S')"
    local backup_path="$BACKUP_DIR/${skill_name}_${timestamp}"

    if [[ -e "$backup_path" ]]; then
        if rm -rf -- "$backup_path"; then
            log "Removed existing backup: $backup_path"
        else
            log "Failed to remove existing backup $backup_path: removal failed" "ERROR"
            return 1
        fi
    fi

    if cp -a -- "$source" "$backup_path"; then
        log "Backup created: $backup_path"
        return 0
    else
        log "Backup failed: copying $source failed" "ERROR"
        return 1
    fi
}

get_file_hash() {
    local output
    output="$(sha256sum -- "$1")"
    printf '%s' "${output%% *}"
}

list_changes() {
    local source="$1"
    local target="$2"
    local entry relative target_file source_hash target_hash

    CHANGES=()
    while IFS= read -r -d '' entry; do
        relative="${entry#"$source"/}"
        target_file="$target/$relative"

        if [[ ! -e "$target_file" ]]; then
            if [[ "$relative" == */* ]]; then
                CHANGES+=("ADD $relative")
            else
                CHANGES+=("ADD ./$relative")
            fi
        else
            source_hash="$(get_file_hash "$entry")"
            target_hash="$(get_file_hash "$target_file")"
            if [[ "$source_hash" != "$target_hash" ]]; then
                if [[ "$relative" == */* ]]; then
                    CHANGES+=("UPDATE $relative")
                else
                    CHANGES+=("UPDATE ./$relative")
                fi
            fi
        fi
    done < <(find "$source" \( -type f -o -type l \) -print0)
}

copy_tree_merged() {
    local source="$1"
    local target="$2"
    local entry relative destination

    mkdir -p -- "$target"

    while IFS= read -r -d '' entry; do
        relative="${entry#"$source"/}"
        destination="$target/$relative"

        if [[ -d "$entry" && ! -L "$entry" ]]; then
            mkdir -p -- "$destination"
        else
            mkdir -p -- "$(dirname "$destination")"
            cp -pL -- "$entry" "$destination"
        fi
    done < <(find "$source" -mindepth 1 -name '.git' -prune -o -print0)
}

sync_skill() {
    local skill_name="$1"
    local direction="$2"
    local dry_run="$3"
    local source target change

    if [[ "$direction" == "to-git" ]]; then
        source="$CLAWHUB_DIR/$skill_name"
        target="$GIT_DIR/$skill_name"
    else
        source="$GIT_DIR/$skill_name"
        target="$CLAWHUB_DIR/$skill_name"
    fi

    if ! validate_skill "$source"; then
        return 1
    fi

    if [[ "$dry_run" == "false" && -e "$target" ]]; then
        create_backup "$target" "$skill_name" || true
    fi

    list_changes "$source" "$target"

    if [[ "$dry_run" == "true" ]]; then
        log "DRY-RUN: $skill_name - ${#CHANGES[@]} changes"
        for change in "${CHANGES[@]}"; do
            log "  $change"
        done
        return 0
    fi

    log "SYNC: $skill_name - Applying ${#CHANGES[@]} changes"
    copy_tree_merged "$source" "$target"
    log "SYNC: $skill_name - Complete"
}

usage() {
    printf '%s\n' \
        "usage: $0 --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]" >&2
    exit 2
}

skill=""
direction=""
dry_run=false

while (($#)); do
    case "$1" in
        --skill)
            (($# >= 2)) || usage
            skill="$2"
            shift 2
            ;;
        --skill=*)
            skill="${1#*=}"
            shift
            ;;
        --direction)
            (($# >= 2)) || usage
            direction="$2"
            shift 2
            ;;
        --direction=*)
            direction="${1#*=}"
            shift
            ;;
        --dry-run)
            dry_run=true
            shift
            ;;
        --force)
            shift
            ;;
        --help|-h)
            printf '%s\n' \
                "Bidirektionaler Sync ClawHub ↔ Git" \
                "usage: $0 --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]"
            exit 0
            ;;
        *)
            usage
            ;;
    esac
done

[[ -n "$skill" ]] || usage
[[ "$direction" == "to-git" || "$direction" == "to-clawhub" ]] || usage

log "Starting sync: $skill ($direction)"

if ! sync_skill "$skill" "$direction" "$dry_run"; then
    log "Sync failed" "ERROR"
    exit 1
fi

log "Sync completed"
