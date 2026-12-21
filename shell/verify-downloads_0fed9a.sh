#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "b326da8f49320bae1cdaee7d7080e2c475b63f4b680a32bbdcc053a8b03630ff", "source_sha256": "0fed9a52fe39dad803724e2ee35889a4c7781dcd93492784564d895c974ee47b", "target_language": "shell"}
# verify-downloads.py — portiert nach shell
# Quelle: python, Projects@TikTok-Live-Companion:site/scripts/verify-downloads.py
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:site/scripts/verify-downloads.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Überprüft die tatsächlichen HTTP-Downloads des Kandidaten anhand der eingecheckten Dateien.

usage() {
    printf 'Usage: %s --base-url URL --report PATH\n' "$0" >&2
    exit 2
}

base_url=''
report=''

while (($#)); do
    case "$1" in
        --base-url)
            (($# >= 2)) || usage
            base_url=$2
            shift 2
            ;;
        --base-url=*)
            base_url=${1#*=}
            shift
            ;;
        --report)
            (($# >= 2)) || usage
            report=$2
            shift 2
            ;;
        --report=*)
            report=${1#*=}
            shift
            ;;
        *)
            usage
            ;;
    esac
done

[[ -n $base_url && -n $report ]] || usage

for command in curl sha256sum cmp unzip jq; do
    command -v "$command" >/dev/null 2>&1 || {
        printf 'Required command not found: %s\n' "$command" >&2
        exit 1
    }
done

script_path=$(readlink -f -- "${BASH_SOURCE[0]}")
script_dir=$(dirname -- "$script_path")
root=$(cd -- "$script_dir/../.." && pwd -P)
checksum="$root/public/downloads/tiktok-live-companion-0.8.2-SHA256.txt"

temp_dir=$(mktemp -d)
trap 'rm -rf -- "$temp_dir"' EXIT

results_file="$temp_dir/results.jsonl"
: > "$results_file"

while IFS= read -r line || [[ -n $line ]]; do
    [[ $line == *"  "* ]] || {
        printf 'Malformed checksum entry: %s\n' "$line" >&2
        exit 1
    }

    expected=${line%%  *}
    name=${line#*  }
    [[ -n $expected && -n $name ]] || {
        printf 'Malformed checksum entry: %s\n' "$line" >&2
        exit 1
    }

    url="${base_url%/}/downloads/$name"
    download="$temp_dir/download"
    curl --fail --silent --show-error --location --max-time 30 \
        --output "$download" "$url"

    checksum_output=$(sha256sum -- "$download")
    actual=${checksum_output%% *}

    if [[ $actual != "$expected" ]] || ! cmp -s -- "$download" "$root/public/downloads/$name"; then
        printf 'HTTP artifact mismatch: %s\n' "$name" >&2
        exit 1
    fi

    if ! unzip -tqq "$download" >/dev/null 2>&1; then
        printf 'Corrupt archive: %s\n' "$name" >&2
        exit 1
    fi

    if [[ $name == *-extension-* ]]; then
        manifest="$temp_dir/manifest.json"
        if ! unzip -p "$download" manifest.json > "$manifest" ||
            ! jq -e '.version == "0.8.2"' "$manifest" >/dev/null; then
            printf 'Wrong extension version\n' >&2
            exit 1
        fi

        for source in background.js content.js sidepanel.js sidepanel.html; do
            extracted="$temp_dir/$source"
            if ! unzip -p "$download" "$source" > "$extracted" ||
                ! cmp -s -- "$extracted" "$root/../plugin-source/browser-extension/$source"; then
                printf 'Extension source mismatch: %s\n' "$source" >&2
                exit 1
            fi
        done
    fi

    bytes=$(wc -c < "$download")
    jq -cn \
        --arg name "$name" \
        --arg sha256 "$actual" \
        --argjson bytes "$bytes" \
        '{name: $name, sha256: $sha256, bytes: $bytes, verified: true}' \
        >> "$results_file"
done < "$checksum"

jq -as --arg base_url "$base_url" \
    '{base_url: $base_url, artifacts: .}' "$results_file" \
    > "$report"

jq -as '.' "$results_file"】【：】【“】【
