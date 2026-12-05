# abstraction-provenance: {"artifact_sha256": "33cb7d0e946296543660e7e2b585fc48eea9b3550eefa7104df529ad5b496bc6", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "shell"}
# tiktok-common.test.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# tiktok-common.sh

```bash
#!/usr/bin/env bash
set -euo pipefail

# Namen von Konten und Extraktoren, die wir niemals anfassen.
readonly BLACKLISTED_USERNAMES=('tiktok' 'live')

# Erlaubte Hosts fuer Stream-URLs.
readonly ALLOWED_STREAM_HOSTS=(
    'pull-flv-f77-tt04.tiktokcdn-eu.com'
    'pull-flv-l77-tt04.tiktokcdn-eu.com'
    'pull-hls-l77-tt04.tiktokcdn-eu.com'
)

# In produktiven Umgebungen bekannte Token zur Recognition fuer Age-Gates.
readonly AGE_GATE_MARKERS=(
    'Dieses LIVE enthält Themen, die unangenehm sein könnten'
    'This LIVE may contain topics that could be uncomfortable'
)

normalize_username() {
    printf '%s' "$1" | tr -d '[:space:]' | sed -e 's/^@//' -e 's/[^A-Za-z0-9._-]//g'
}

is_allowed_stream_url() {
    local -r url="$1"
    local scheme='' host='' path=''

    [[ "$url" =~ ^([a-z]+)://([^/]+)(/.*)?$ ]] || return 1
    scheme="${BASH_REMATCH[1]}"
    host="${BASH_REMATCH[2]}"
    path="${BASH_REMATCH[3]:-}"

    [[ "$scheme" == https ]] || return 1

    local allowed_host=''
    for allowed_host in "${ALLOWED_STREAM_HOSTS[@]}"; do
        [[ "$host" == "$allowed_host" ]] && return 0
    done

    return 1
}

is_successful_stream_response() {
    local -r status="$1"
    local -r url="$2"

    [[ "$status" == 200 || "$status" == 206 ]] || return 1
    is_allowed_stream_url "$url"
}

normalize_extractor_result() {
    local -r success="$1"
    local -r status="$2"
    local -r url="${3:-}"

    if [[ "$success" == false && "$status" == offline ]]; then
        printf 'status=technical_error\n'
        return 0
    fi

    if [[ -z "$url" ]]; then
        printf 'status=technical_error\n'
        return 0
    fi

    printf 'status=%s\nurl=%s\n' "$status" "$url"
}

normalize_extractor_status() {
    local -r success="$1"
    local -r status="$2"
    local -r url="${3:-}"

    if [[ "$success" == false && "$status" == offline ]]; then
        printf 'technical_error'
        return 0
    fi

    if [[ -z "$url" ]]; then
        printf 'technical_error'
        return 0
    fi

    printf '%s' "$status"
}

normalize_extractor_url() {
    local -r success="$1"
    local -r status="$2"
    local -r url="${3:-}"

    if [[ "$success" == true && "$status" == live ]]; then
        printf '%s' "$url"
        return 0
    fi

    return 1
}

is_valid_account() {
    local -r username="$1"

    for blacklisted in "${BLACKLISTED_USERNAMES[@]}"; do
        [[ "$username" == "$blacklisted" ]] && return 1
    done

    return 0
}

get_env() {
    local -r name="$1"
    local -r default="${2:-}"

    if [[ -n "${!name:-}" ]]; then
        printf '%s' "${!name}"
        return 0
    fi

    printf '%s' "$default"
}

is_age_gate_content() {
    local -r body_text="$1"

    local marker=''
    for marker in "${AGE_GATE_MARKERS[@]}"; do
        [[ "$body_text" == *"$marker"* ]] && return 0
    done

    return 1
}

regex_escape() {
    printf '%s' "$1" | sed -e 's/[.[\*^$()+?{|]/\\&/g'
}
```
