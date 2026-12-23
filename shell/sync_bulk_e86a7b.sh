#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "20faec441f2abba13ed307cae275a4db72a3b7e3e4084e4ae1b26f76295fd63b", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "shell"}
# sync_bulk.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

CLAWHUB_DIR="/home/openclaw/.openclaw/workspace/skills"
GIT_DIR="/home/openclaw/.openclaw/workspace/git/skills"
SYNC_SCRIPT_DIR="/home/openclaw/.openclaw/workspace/scripts"

DRY_RUN=false
PY_RESULT=""

log() {
    local message="$1"
    local level="${2:-INFO}"

    if ! PYTHONPATH="$SYNC_SCRIPT_DIR${PYTHONPATH:+:$PYTHONPATH}" python3 -c '
import sys
from sync_clawhub_git import log
if len(sys.argv) > 2:
    log(sys.argv[1], sys.argv[2])
else:
    log(sys.argv[1])
' "$message" "$level"; then
        printf '[%s] %s\n' "$level" "$message" >&2
    fi
}

run_dependency() {
    local mode="$1"
    shift
    local output status last_line body

    if output=$(PYTHONPATH="$SYNC_SCRIPT_DIR${PYTHONPATH:+:$PYTHONPATH}" python3 -c '
import sys
from pathlib import Path
from sync_clawhub_git import sync_to_git, sync_to_clawhub, validate_skill

mode = sys.argv[1]
try:
    if mode == "validate":
        result = validate_skill(Path(sys.argv[2]))
    elif mode == "sync_to_git":
        result = sync_to_git(sys.argv[2], sys.argv[3] == "true")
    elif mode == "sync_to_clawhub":
        result = sync_to_clawhub(sys.argv[2], sys.argv[3] == "true")
    else:
        raise ValueError(f"Unknown dependency operation: {mode}")
    print("__BULK_RESULT__" + ("1" if result else "0"))
except Exception as exc:
    print(str(exc), file=sys.stderr)
    sys.exit(2)
' "$mode" "$@"); then
        status=0
    else
        status=$?
    fi

    if (( status != 0 )); then
        [[ -z "$output" ]] || printf '%s\n' "$output"
        return "$status"
    fi

    last_line="${output##*$'\n'}"
    if [[ "$last_line" != __BULK_RESULT__* ]]; then
        [[ -z "$output" ]] || printf '%s\n' "$output"
        return 2
    fi

    body="${output%$'\n'"$last_line"}"
    if [[ "$body" != "$output" && -n "$body" ]]; then
        printf '%s\n' "$body"
    fi

    PY_RESULT="${last_line#__BULK_RESULT__}"
}

validate_skill_path() {
    local path="$1"
    local status

    if run_dependency validate "$path"; then
        [[ "$PY_RESULT" == "1" ]]
    else
        status=$?
        return "$status"
    fi
}

sync_to_git_for_skill() {
    local skill="$1"

    if run_dependency sync_to_git "$skill" "$DRY_RUN"; then
        [[ "$PY_RESULT" == "1" ]]
    else
        return $?
    fi
}

sync_to_clawhub_for_skill() {
    local skill="$1"

    if run_dependency sync_to_clawhub "$skill" "$DRY_RUN"; then
        [[ "$PY_RESULT" == "1" ]]
    else
        return $?
    fi
}

get_max_mtime() {
    local path="$1"
    local exclude_git="$2"

    if [[ "$exclude_git" == "true" ]]; then
        find "$path" -type f -printf '%T@\t%p\n' |
            awk -F '\t' 'index($2, ".git") == 0 { if (!found || $1 > max) max = $1; found = 1 } END { if (found) print max; else exit 1 }'
    else
        find "$path" -type f -printf '%T@\n' |
            awk 'NF { if (!found || $1 > max) max = $1; found = 1 } END { if (found) print max; else exit 1 }'
    fi
}

sync_one() {
    local skill="$1"
    local destination="$2"
    local update="${3:-false}"
    local status
    local suffix=""

    [[ "$update" == "true" ]] && suffix=" (update)"
    log "Syncing $skill to $destination..."

    if [[ "$destination" == "Git" ]]; then
        if sync_to_git_for_skill "$skill"; then
            SYNCED+=("$skill → Git$suffix")
            return 0
        else
            status=$?
        fi
    else
        if sync_to_clawhub_for_skill "$skill"; then
            SYNCED+=("$skill → ClawHub$suffix")
            return 0
        else
            status=$?
        fi
    fi

    if (( status == 2 )); then
        log "Error processing $skill: dependency call failed" "ERROR"
    else
        FAILED+=("$skill")
    fi
    return 1
}

process_skill() {
    local skill="$1"
    local clawhub_path="$CLAWHUB_DIR/$skill"
    local git_path="$GIT_DIR/$skill"
    local status clawhub_mtime git_mtime direction

    if [[ -e "$clawhub_path" && ! -e "$git_path" ]]; then
        if validate_skill_path "$clawhub_path"; then
            sync_one "$skill" "Git"
        else
            status=$?
            if (( status == 1 )); then
                SKIPPED+=("$skill (validation failed)")
            else
                log "Error processing $skill: validation failed with an error" "ERROR"
                FAILED+=("$skill")
            fi
        fi
    elif [[ -e "$git_path" && ! -e "$clawhub_path" ]]; then
        if validate_skill_path "$git_path"; then
            sync_one "$skill" "ClawHub"
        else
            status=$?
            if (( status == 1 )); then
                SKIPPED+=("$skill (validation failed)")
            else
                log "Error processing $skill: validation failed with an error" "ERROR"
                FAILED+=("$skill")
            fi
        fi
    elif [[ -e "$clawhub_path" && -e "$git_path" ]]; then
        if ! clawhub_mtime=$(get_max_mtime "$clawhub_path" false); then
            log "Error processing $skill: unable to determine ClawHub modification time" "ERROR"
            FAILED+=("$skill")
            return
        fi
        if ! git_mtime=$(get_max_mtime "$git_path" true); then
            log "Error processing $skill: unable to determine Git modification time" "ERROR"
            FAILED+=("$skill")
            return
        fi

        if ! direction=$(awk -v clawhub="$clawhub_mtime" -v git="$git_mtime" \
            'BEGIN { difference = clawhub - git; if (difference > 60) print "git"; else if (difference < -60) print "clawhub"; else print "same" }'); then
            log "Error processing $skill: unable to compare modification times" "ERROR"
            FAILED+=("$skill")
            return
        fi

        case "$direction" in
            git)
                sync_one "$skill" "Git" true || true
                ;;
            clawhub)
                sync_one "$skill" "ClawHub" true || true
                ;;
            *)
                SKIPPED+=("$skill (already synced)")
                ;;
        esac
    fi
}

sync_all_skills() {
    local entry skill
    local -A all_skills=()
    local -a sorted_skills=()

    local -a SYNCED=()
    local -a SKIPPED=()
    local -a FAILED=()

    if [[ -d "$CLAWHUB_DIR" ]]; then
        for entry in "$CLAWHUB_DIR"/*; do
            [[ -d "$entry" ]] || continue
            skill="${entry##*/}"
            [[ "$skill" == .* ]] && continue
            all_skills["$skill"]=1
        done
    fi

    if [[ -d "$GIT_DIR" ]]; then
        for entry in "$GIT_DIR"/*; do
            [[ -d "$entry" ]] || continue
            skill="${entry##*/}"
            [[ "$skill" == .* ]] && continue
            all_skills["$skill"]=1
        done
    fi

    if ((${#all_skills[@]} > 0)); then
        mapfile -t sorted_skills < <(printf '%s\n' "${!all_skills[@]}" | LC_ALL=C sort)
    fi

    log "Bulk Sync: ${#all_skills[@]} Skills gefunden"

    for skill in "${sorted_skills[@]}"; do
        process_skill "$skill" || true
    done

    printf '\n%s\n' '============================================================'
    if [[ "$DRY_RUN" == "true" ]]; then
        printf '%s\n' 'Bulk Sync DRY-RUN - Zusammenfassung'
    else
        printf '%s\n' 'Bulk Sync EXECUTED - Zusammenfassung'
    fi
    printf '%s\n' '============================================================'
    printf '✅ Synchronisiert: %d\n' "${#SYNCED[@]}"
    for entry in "${SYNCED[@]}"; do
        printf '   - %s\n' "$entry"
    done

    printf '\n⏭️  Übersprungen: %d\n' "${#SKIPPED[@]}"
    if ((${#SKIPPED[@]} <= 10)); then
        for entry in "${SKIPPED[@]}"; do
            printf '   - %s\n' "$entry"
        done
    else
        printf '   - %d Skills (bereits synchron oder Validierung fehlgeschlagen)\n' "${#SKIPPED[@]}"
    fi

    printf '\n❌ Fehlgeschlagen: %d\n' "${#FAILED[@]}"
    for entry in "${FAILED[@]}"; do
        printf '   - %s\n' "$entry"
    done
    printf '%s\n' '============================================================'
}

main() {
    local dry_run_requested=false
    local execute_requested=false
    local arg

    while (($# > 0)); do
        arg="$1"
        shift
        case "$arg" in
            --dry-run)
                dry_run_requested=true
                ;;
            --execute)
                execute_requested=true
                ;;
            -h|--help)
                printf '%s\n' \
                    'usage: sync_bulk.sh [-h] [--dry-run] [--execute]' \
                    '' \
                    'Bulk Sync für alle Skills' \
                    '' \
                    'options:' \
                    '  -h, --help  show this help message and exit' \
                    '  --dry-run   Nur Änderungen anzeigen' \
                    '  --execute   Sync ausführen'
                return 0
                ;;
            *)
                printf 'usage: sync_bulk.sh [-h] [--dry-run] [--execute]\n' >&2
                printf 'sync_bulk.sh: error: unrecognized arguments: %s\n' "$arg" >&2
                return 2
                ;;
        esac
    done

    if [[ "$dry_run_requested" == "false" && "$execute_requested" == "false" ]]; then
        printf 'Bitte --dry-run oder --execute angeben\n'
        return 1
    fi

    DRY_RUN="$dry_run_requested"
    sync_all_skills
}

main "$@"
