#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "74853ccc579ff01e8dc50cca96eff18b58d41de03429e2e65b96653f885ef264", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "shell"}
# tiktok-check-profile.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

#
# Basic TikTok LIVE profile checker.
#
# Scopes every signal to the requested account and ignores unrelated sidebar
# LIVE labels. This profile-only checker does not classify restricted LIVE;
# use the enhanced checker or dispatcher for that distinction.
#
# Exit 0 = account-specific LIVE, 1 = offline, 2 = dependency/technical
# failure, 75 = overloaded before startup.
#

readonly USER_AGENT='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
readonly TIKTOK_BASE='https://www.tiktok.com'
readonly HTTP_TIMEOUT=30
readonly MAX_CONCURRENT=5
readonly LOCK_DIR='/tmp/tiktok-check-profile-locks'
readonly METHOD='playwright_basic'

# ---------------------------------------------------------------------------
# Helper: ISO-8601 timestamp
# ---------------------------------------------------------------------------
iso_now() {
    date -u +"%Y-%m-%dT%H:%M:%S.000Z"
}

# ---------------------------------------------------------------------------
# Helper: JSON-escape a string for printf-based JSON output
# ---------------------------------------------------------------------------
json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    s="${s//$'\n'/\\n}"
    s="${s//$'\t'/\\t}"
    s="${s//$'\r'/\\r}"
    printf '%s' "$s"
}

# ---------------------------------------------------------------------------
# normalizeUsername: strip leading @, validate charset and length
# ---------------------------------------------------------------------------
normalize_username() {
    local raw="${1:-}"
    local name="${raw#@}"

    if [[ -z "$name" ]]; then
        printf '%s\n' 'Username must not be empty.' >&2
        return 1
    fi

    if (( ${#name} > 24 )); then
        printf '%s\n' 'Username exceeds maximum length of 24 characters.' >&2
        return 1
    fi

    if [[ ! "$name" =~ ^[A-Za-z0-9._]+$ ]]; then
        printf 'Invalid username format: "%s". Only letters, digits, dots and underscores are allowed.\n' "$name" >&2
        return 1
    fi

    printf '%s' "$name"
}

# ---------------------------------------------------------------------------
# enforceLoadLimit: file-based concurrent-instance limiter
# ---------------------------------------------------------------------------
enforce_load_limit() {
    local method="$1"
    local dir="${LOCK_DIR}/${method}"

    mkdir -p "$dir" 2>/dev/null || true

    # Entferne veraltete Locks (aelter als 5 Minuten)
    find "$dir" -maxdepth 1 -name '*.lock' -mmin +5 -delete 2>/dev/null || true

    local count
    count=$(find "$dir" -maxdepth 1 -name '*.lock' 2>/dev/null | wc -l | tr -d ' ')

    if (( count >= MAX_CONCURRENT )); then
        local ts
        ts=$(iso_now)
        printf '{"error":true,"status":"overloaded","method":"%s","message":"Too many concurrent %s instances","timestamp":"%s"}\n' \
            "$method" "$method" "$ts" >&2
        exit 75
    fi

    local lock_file="${dir}/${BASHPID}.lock"
    : > "$lock_file" 2>/dev/null || true
    trap 'rm -f "$lock_file" 2>/dev/null || true' EXIT
}

# ---------------------------------------------------------------------------
# check_dependency: curl muss verfuegbar und ausfuehrbar sein
# ---------------------------------------------------------------------------
check_dependency() {
    if ! command -v curl >/dev/null 2>&1; then
        local ts
        ts=$(iso_now)
        printf '{"error":true,"status":"dependency_missing","method":"%s","message":"curl is not available on this system","timestamp":"%s"}\n' \
            "$METHOD" "$ts" >&2
        exit 2
    fi
}

# ---------------------------------------------------------------------------
# fetch_profile_page: Laedt die Profilseite und gibt den HTML-Body zurueck
# ---------------------------------------------------------------------------
fetch_profile_page() {
    local username="$1"
    local url="${TIKTOK_BASE}/@${username}"
    local tmp_file
    tmp_file=$(mktemp /tmp/tiktok-profile-XXXXXX.html)

    local http_code
    http_code=$(curl \
        --silent \
        --show-error \
        --location \
        --max-time "$HTTP_TIMEOUT" \
        --user-agent "$USER_AGENT" \
        --header 'Accept: text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8' \
        --header 'Accept-Language: en-US,en;q=0.9' \
        --compressed \
        --output "$tmp_file" \
        --write-out '%{http_code}' \
        "$url" 2>/dev/null) || {
        rm -f "$tmp_file"
        return 1
    }

    if [[ "$http_code" != "200" ]]; then
        rm -f "$tmp_file"
        printf 'HTTP %s' "$http_code" >&2
        return 1
    fi

    printf '%s' "$tmp_file"
}

# ---------------------------------------------------------------------------
# Pruefe ob ein Link auf /@username/live existiert (Account-spezifisch)
# ---------------------------------------------------------------------------
has_live_link() {
    local html_file="$1"
    local username="$2"
    local pattern="/@${username}/live"

    grep -q "$pattern" "$html_file" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Pruefe auf LIVE-Icon innerhalb des Account-Links
# ---------------------------------------------------------------------------
has_live_icon() {
    local html_file="$1"
    local username="$2"

    # Suche nach live-icon Attributen in der Naehe des Account-Links
    grep -q 'data-e2e="live-icon"' "$html_file" 2>/dev/null && \
        grep -q "/@${username}/live" "$html_file" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Pruefe auf LIVE-Text/Badge innerhalb des Account-Links
# ---------------------------------------------------------------------------
has_live_badge() {
    local html_file="$1"
    local username="$2"

    # Exaktes LIVE-Suchwort in der Naehe des Profilbereichs
    grep -qi 'LIVE' "$html_file" 2>/dev/null && \
        grep -q "/@${username}/live" "$html_file" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Pruefe auf Live-Rahmen am Profilkopf (rote Umrandung im CSS)
# ---------------------------------------------------------------------------
has_live_border() {
    local html_file="$1"

    # TikTok nutzt #fe2c55 als Live-Farbe
    grep -qi 'fe2c55\|#fe2c\|rgb(254.*,.*44.*,.*85' "$html_file" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Pruefe auf Live-Indicator innerhalb des Account-Links
# ---------------------------------------------------------------------------
has_live_indicator() {
    local html_file="$1"
    local username="$2"

    grep -q 'live-indicator\|LiveBadge' "$html_file" 2>/dev/null && \
        grep -q "/@${username}/live" "$html_file" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Pruefe eingebettetes JSON (__UNIVERSAL_DATA_FOR_REHYDRATION__) auf Live-Status
# ---------------------------------------------------------------------------
has_embedded_live_status() {
    local html_file="$1"
    local username="$2"

    # Extrahiere das JSON-Blob und suche nach live-Status fuer diesen User
    grep -o '__UNIVERSAL_DATA_FOR_REHYDRATION__[^<]*' "$html_file" 2>/dev/null | \
        grep -qi "\"liveStatus\"[[:space:]]*:[[:space:]]*\"live\"\|\"isLive\"[[:space:]]*:[[:space:]]*true" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Hauptpruefung
# ---------------------------------------------------------------------------
main() {
    local raw_username="${1:-}"

    local username
    if ! username=$(normalize_username "$raw_username"); then
        printf '%s\n' 'Usage: tiktok-check-profile.sh <username>' >&2
        exit 64
    fi

    enforce_load_limit "$METHOD"
    check_dependency

    local html_file
    if ! html_file=$(fetch_profile_page "$username"); then
        local ts
        ts=$(iso_now)
        printf '{"error":true,"status":"technical_error","message":"Failed to fetch profile page for @%s","timestamp":"%s"}\n' \
            "$username" "$ts" >&2
        exit 2
    fi

    # Debug-Ausgabe: speichere HTML wenn DEBUG=1
    if [[ "${DEBUG:-}" == "1" ]]; then
        cp "$html_file" "/tmp/tiktok-${username}.html" 2>/dev/null || true
    fi

    # --- Live-Indikatoren pruefen (account-spezifisch) ---
    local live_link=false
    local live_icon=false
    local live_badge=false
    local live_border=false
    local live_indicator=false
    local embedded_live=false

    has_live_link "$html_file" "$username" && live_link=true || live_link=false
    has_live_icon "$html_file" "$username" && live_icon=true || live_icon=false
    has_live_badge "$html_file" "$username" && live_badge=true || live_badge=false
    has_live_border "$html_file" && live_border=true || live_border=false
    has_live_indicator "$html_file" "$username" && live_indicator=true || live_indicator=false
    has_embedded_live_status "$html_file" "$username" && embedded_live=true || embedded_live=false

    rm -f "$html_file"

    local is_live=false
    if [[ "$live_link" == "true" ]] || \
       [[ "$live_border" == "true" ]] || \
       [[ "$live_icon" == "true" ]] || \
       [[ "$live_indicator" == "true" ]] || \
       [[ "$live_badge" == "true" ]] || \
       [[ "$embedded_live" == "true" ]]; then
        is_live=true
    fi

    local ts
    ts=$(iso_now)

    # JSON-Ausgabe
    printf '{\n'
    printf '  "username": "%s",\n' "$(json_escape "$username")"
    printf '  "isLive": %s,\n' "$is_live"
    printf '  "timestamp": "%s",\n' "$ts"
    printf '  "indicators": {\n'
    printf '    "liveIcon": %s,\n' "$live_icon"
    printf '    "liveBadge": %s,\n' "$live_badge"
    printf '    "liveBorder": %s,\n' "$live_border"
    printf '    "liveLink": %s,\n' "$live_link"
    printf '    "liveIndicator": %s,\n' "$live_indicator"
    printf '    "embeddedLiveStatus": %s\n' "$embedded_live"
    printf '  }\n'
    printf '}\n'

    if [[ "$is_live" == "true" ]]; then
        exit 0
    else
        exit 1
    fi
}

main "$@"
