#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "8f5459b3fa872f0523e40828b3df5a58d4535044e358f8ca4095d8990c35e8b6", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "shell"}
# sync_git_to_clawhub.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Sync die 4 Git-Repos zu ClawHub

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

sync_to_clawhub() {
    local repo="$1"
    local dry_run="${2:-false}"
    local src="/home/openclaw/.openclaw/workspace/git/$repo"
    local dest="/home/openclaw/.openclaw/workspace/clawhub/$repo"

    if [[ "$dry_run" == "true" ]]; then
        log "Dry run: würde $src nach $dest synchronisieren"
        return 0
    fi

    if [[ ! -d "$src" ]]; then
        log "Fehler: Quellverzeichnis $src existiert nicht"
        return 1
    fi

    mkdir -p "$dest"

    if command -v rsync >/dev/null 2>&1; then
        rsync -a --delete --exclude='.git' "$src/" "$dest/"
    else
        rm -rf "$dest"
        mkdir -p "$dest"
        cp -r "$src/." "$dest/"
        rm -rf "$dest/.git"
    fi
}

git_repos=(
    "abstractions-utils"
    "sub-agents-utils"
    "multi-nodes-utils"
    "Abstraktionen"
)

git_path="/home/openclaw/.openclaw/workspace/git"

for repo in "${git_repos[@]}"; do
    if [[ -e "$git_path/$repo" ]]; then
        log "Syncing $repo from Git to ClawHub..."
        if [[ "$repo" == "Abstraktionen" ]]; then
            continue
        fi
        sync_to_clawhub "$repo" false
        log "✅ $repo synced to ClawHub"
    fi
done
