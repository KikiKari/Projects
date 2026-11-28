#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "3d12e945653e8c017afe7563fa5a25e782a1839a9f4225e4c0cbe161da99490f", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "shell"}
# secret-scan.mjs — portiert nach shell
# Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

root="$(dirname "$(dirname "${BASH_SOURCE[0]}")")"
declare -A skipped
skipped[node_modules]=1
skipped[.next]=1
skipped[.git]=1
skipped[.pytest_cache]=1
skipped[__pycache__]=1
skipped[media-production/raw]=1
skipped[media-production/private]=1

patterns=(
    'sk-\([a-z]\{1,\}[A-Za-z0-9_-]\{19,\}\)'
    '\(nvapi\|lin_api\|ntn\|vcp\)_[A-Za-z0-9_-]\{20,\}'
    'ELEVENLABS_API_KEY[[:space:]]*=[[:space:]]*["'\'']\{0,1\}[A-Za-z0-9]\{20,\}'
    'WAVESPEED_API_KEY[[:space:]]*=[[:space:]]*["'\'']\{0,1\}[A-Za-z0-9]\{20,\}'
)

findings=()

walk() {
    local dir="$1"
    local rel_prefix="${2:-}"

    for entry in "$dir"/*; do
        if [[ ! -e "$entry" ]]; then
            continue
        fi

        local basename_entry
        basename_entry=$(basename "$entry")
        local rel_path="${rel_prefix:+$rel_prefix/}$basename_entry"

        if [[ "$basename_entry" == ".env" ]] || \
           [[ "$basename_entry" == .env.* && "$basename_entry" != ".env.example" ]] || \
           [[ -n "${skipped[$basename_entry]:-}" ]] || \
           [[ -n "${skipped[$rel_path]:-}" ]] || \
           [[ "$rel_path" =~ ^media-production/(raw|private)(/.*)?$ ]]; then
            continue
        fi

        if [[ -d "$entry" ]]; then
            walk "$entry" "$rel_path"
        elif [[ -f "$entry" ]] && [[ $(stat -c %s "$entry" 2>/dev/null || echo 0) -lt 2000000 ]]; then
            local matched=false
            for pattern in "${patterns[@]}"; do
                if grep -qE "$pattern" "$entry" 2>/dev/null; then
                    findings+=("$rel_path")
                    matched=true
                    break
                fi
            done
        fi
    done
}

walk "$root"

if [[ ${#findings[@]} -gt 0 ]]; then
    printf '%s\n' "${findings[@]}" | sort -u >&2
    echo "Secret-Scan fehlgeschlagen." >&2
    exit 1
fi

echo "Secret-Scan bestanden."
