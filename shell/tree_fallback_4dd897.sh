#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "ed4e618f1f1803bae313cdedb52bc47ca6fae801045ce4083b7551473a8ecae8", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "shell"}
# tree_fallback.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Fallback tree generator for when the `tree` binary is unavailable.
#
# Produces output similar to `tree -a -L <depth>` and writes it to
# important/openclaw-tree.txt with a timestamp header.

export LC_ALL=C

WORKSPACE="/workspace"
DEPTH=6
OUT="$WORKSPACE/important/openclaw-tree.txt"

shopt -s dotglob nullglob

tree_lines=("$WORKSPACE")

walk() {
    local path="$1"
    local prefix="$2"
    local depth="$3"
    local entry name connector suffix extension
    local -a entries directories files

    if (( depth >= DEPTH )); then
        return
    fi

    entries=("$path"/*)
    directories=()
    files=()

    for entry in "${entries[@]}"; do
        name="${entry##*/}"
        case "$name" in
            .git|node_modules|__pycache__|venv|.cache|.npm|.local)
                continue
                ;;
        esac

        if [[ -d "$entry" ]]; then
            directories+=("$entry")
        else
            files+=("$entry")
        fi
    done

    entries=("${directories[@]}" "${files[@]}")
    local count=${#entries[@]}

    for ((i = 0; i < count; i++)); do
        entry="${entries[i]}"
        name="${entry##*/}"

        if (( i == count - 1 )); then
            connector="└── "
            extension="    "
        else
            connector="├── "
            extension="│   "
        fi

        suffix=""
        if [[ -d "$entry" ]]; then
            suffix="/"
        fi

        tree_lines+=("$prefix$connector$name$suffix")

        if [[ -d "$entry" && ! -L "$entry" ]]; then
            walk "$entry" "$prefix$extension" "$((depth + 1))"
        fi
    done
}

walk "$WORKSPACE" "" 0

timestamp="$(date '+%Y-%m-%dT%H:%M:%S.%6N')"

mkdir -p "$(dirname "$OUT")"
{
    printf '# OpenClaw Workspace Tree\n'
    printf '# Generiert: %s\n' "$timestamp"
    printf '# Fallback (tree binary nicht verfuegbar), Tiefe %s\n' "$DEPTH"
    printf '# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n'
    printf '%s\n' "${tree_lines[@]}"
} > "$OUT"

printf 'openclaw-tree.txt aktualisiert (Fallback): %s (%s Eintraege)\n' \
    "$OUT" "${#tree_lines[@]}"
