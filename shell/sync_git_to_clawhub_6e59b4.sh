#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "1a0692bad3481f82ea1aa80fd630c4c1b70d57824f5014fbce8aeb7b6457805b", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "shell"}
# sync_git_to_clawhub.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Sync die aktiven Skill-Repositories zu ClawHub.

SCRIPT_DIR="/home/openclaw/.openclaw/workspace/scripts"
GIT_PATH="/home/openclaw/.openclaw/workspace/git"
CLAWHUB_PATH="${CLAWHUB_PATH:-/home/openclaw/.openclaw/workspace/clawhub}"

# Bash-Pendant zur Bibliothek sync_clawhub_git einbinden, sofern vorhanden.
if [[ -f "${SCRIPT_DIR}/sync_clawhub_git.sh" ]]; then
    # shellcheck source=/dev/null
    source "${SCRIPT_DIR}/sync_clawhub_git.sh"
fi

# log: Meldung mit Zeitstempel ausgeben.
if ! declare -F log >/dev/null 2>&1; then
    log() {
        printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
    }
fi

# sync_to_clawhub: Repository aus Git nach ClawHub uebertragen.
if ! declare -F sync_to_clawhub >/dev/null 2>&1; then
    sync_to_clawhub() {
        local repo="$1"
        local dry_run="${2:-false}"
        local src="${GIT_PATH}/${repo}"
        local dst="${CLAWHUB_PATH}/${repo}"

        if [[ "${dry_run}" == "true" ]]; then
            log "[dry-run] ${src} -> ${dst}"
            return 0
        fi

        mkdir -p -- "${CLAWHUB_PATH}"
        if command -v rsync >/dev/null 2>&1; then
            rsync -a --delete -- "${src}/" "${dst}/"
        else
            rm -rf -- "${dst}"
            cp -a -- "${src}" "${dst}"
        fi
    }
fi

# Nur aktive Skill-Repositories synchronisieren.
git_repos=(
    "sub-agents-utils"
    "multi-nodes-utils"
)

# Pruefen, ob wir in git/ sind.
for repo in "${git_repos[@]}"; do
    if [[ -e "${GIT_PATH}/${repo}" ]]; then
        log "Syncing ${repo} from Git to ClawHub..."
        sync_to_clawhub "${repo}" false
        log "✅ ${repo} synced to ClawHub"
    fi
done
