#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "cb9df43bc16a4c181c3c3a798aa5857d63196f3272439422af943b8d35ac59cf", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "shell"}
# tiktok-common.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Shared TikTok LIVE safety contract: handle normalization, per-CPU load
# preflight, exact account LIVE selectors, strict HTTPS TikTok-CDN FLV
# validation, and normalized extractor statuses.

# Constants
readonly DEFAULT_MAX_LOAD_PER_CPU="1.5"
readonly USERNAME_PATTERN='^[A-Za-z0-9._]{1,24}$'
declare -rA FAILURE_STATUSES=(
    ["offline"]=1
    ["restricted"]=1
    ["overloaded"]=1
    ["dependency_missing"]=1
    ["technical_error"]=1
)

# Normalize username: trim, strip leading @, validate pattern
normalizeUsername() {
    local raw="$1"
    local username
    username=$(printf '%s' "$raw" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | sed 's/^@*//')
    if ! [[ "$username" =~ $USERNAME_PATTERN ]]; then
        echo "Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores" >&2
        return 1
    fi
    printf '%s' "$username"
}

# Get CPU count (fallback to 1 if detection fails)
getCpuCount() {
    local count
    if count=$(nproc 2>/dev/null) && [[ "$count" -gt 0 ]]; then
        printf '%d' "$count"
    else
        printf '1'
    fi
}

# Load state: compute per-CPU load and compare to maximum
loadState() {
    local env_load_per_cpu="${TIKTOK_TEST_LOAD_PER_CPU:-}"
    local env_max_load="${TIKTOK_MAX_LOAD_PER_CPU:-}"
    local cpuCount observed maximum

    cpuCount=$(getCpuCount)
    if [[ -z "$env_load_per_cpu" ]]; then
        # Get 1-minute load average and divide by CPU count
        local loadavg
        loadavg=$(awk '{print $1}' /proc/loadavg 2>/dev/null || echo "0")
        observed=$(awk -v l="$loadavg" -v c="$cpuCount" 'BEGIN {printf "%.6f", l/c}')
    else
        observed="$env_load_per_cpu"
    fi

    if [[ -z "$env_max_load" ]]; then
        maximum="$DEFAULT_MAX_LOAD_PER_CPU"
    else
        maximum="$env_max_load"
    fi

    # Validate numeric values
    if ! awk -v o="$observed" -v m="$maximum" 'BEGIN {
        if (o+0 != o || m+0 != m || m <= 0) exit 1
    }'; then
        echo "Invalid TikTok load configuration" >&2
        return 1
    fi

    # Output JSON-like structure for consumption by caller
    local overloaded="false"
    if awk -v o="$observed" -v m="$maximum" 'BEGIN {exit (o > m ? 0 : 1)}'; then
        overloaded="true"
    fi

    printf 'OVERLOADED=%s\n' "$overloaded"
    printf 'LOAD_PER_CPU=%s\n' "$observed"
    printf 'MAXIMUM=%s\n' "$maximum"
}

# Enforce load limit: exit with code 75 if overloaded
enforceLoadLimit() {
    local method="$1"
    local state_output
    state_output=$(loadState)

    eval "$state_output"

    if [[ "$OVERLOADED" == "false" ]]; then
        return 0
    fi

    local msg
    msg=$(awk -v m="$method" -v l="$LOAD_PER_CPU" -v x="$MAXIMUM" 'BEGIN {
        printf "{\"status\":\"overloaded\",\"method\":\"%s\",\"loadPerCpu\":%.3f,\"maximum\":%s,\"message\":\"Host is overloaded; retry on another node or later\"}", m, l, x
    }')
    printf '%s\n' "$msg" >&2
    exit 75
}

# Return CSS selectors for TikTok live page
liveHrefSelectors() {
    local username="$1"
    local href="/@${username}/live"
    printf '%s\n' "a[href=\"${href}\"]"
    printf '%s\n' "a[href^=\"${href}?\"]"
}

# Check if URL is a valid TikTok CDN FLV stream URL
isAllowedStreamUrl() {
    local value="$1"
    local hostname pathname

    # Extract protocol and hostname using bash parameter expansion
    if [[ ! "$value" =~ ^https:// ]]; then
        return 1
    fi

    # Extract hostname (between :// and next / or end)
    hostname="${value#*://}"
    hostname="${hostname%%/*}"
    hostname="${hostname%%:*}"  # strip port
    hostname=$(printf '%s' "$hostname" | tr '[:upper:]' '[:lower:]')

    # Extract path
    pathname="${value#*://}"
    if [[ "$pathname" == "$value" ]]; then
        return 1
    fi
    if [[ "$pathname" == *"/"* ]]; then
        pathname="${pathname#*/}"
    else
        pathname=""
    fi

    # Check if path contains .flv (case-insensitive)
    if ! printf '%s' "$pathname" | grep -qi '\.flv'; then
        return 1
    fi

    # Validate hostname: must end with .tiktokcdn.com or .tiktokcdn-*.com
    if ! [[ "$hostname" =~ (^|\.)tiktokcdn(-[a-z0-9-]+)?\.com$ ]]; then
        return 1
    fi

    return 0
}

# Check if status code and URL form a successful stream response
isSuccessfulStreamResponse() {
    local status="$1"
    local value="$2"

    # Check status is integer in [200,299]
    if ! [[ "$status" =~ ^[0-9]+$ ]] || [[ "$status" -lt 200 ]] || [[ "$status" -ge 300 ]]; then
        return 1
    fi

    isAllowedStreamUrl "$value"
}

# Extract quality key from stream URL
QUALITY_URL_PATTERN='_(uhd_60|hd_60|origin|hd|sd|ld|ao)\.(flv|m3u8)'

qualityKeyFromUrl() {
    local value="$1"
    local pathname

    # Extract path
    if [[ ! "$value" =~ ^https?:// ]]; then
        printf '%s' ""
        return 0
    fi
    pathname="${value#*://}"
    if [[ "$pathname" == *"/"* ]]; then
        pathname="${pathname#*/}"
    else
        pathname=""
    fi

    # Match pattern (case-insensitive)
    if [[ "${pathname,,}" =~ $QUALITY_URL_PATTERN ]]; then
        printf '%s' "${BASH_REMATCH[1]}"
    else
        printf '%s' ""
    fi
}

# Normalize extractor result object
normalizeExtractorResult() {
    local value="$1"
    local method="$2"
    local username="$3"

    # Check if value is a non-empty object (not array)
    if [[ -z "$value" ]] || [[ "$value" == "["* ]] || [[ "$value" == "{"* ]]; then
        # Try to parse as JSON-like structure (simplified)
        if [[ "$value" != "{"* ]]; then
            printf '{"success":false,"status":"technical_error","method":"%s","username":"%s","message":"invalid extractor result"}' "$method" "$username"
            return 0
        fi
    else
        printf '{"success":false,"status":"technical_error","method":"%s","username":"%s","message":"invalid extractor result"}' "$method" "$username"
        return 0
    fi

    # Check success field
    local success status url
    success=$(printf '%s' "$value" | grep -o '"success"[[:space:]]*:[[:space:]]*true' || true)
    if [[ -n "$success" ]]; then
        status=$(printf '%s' "$value" | grep -o '"status"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' || true)
        url=$(printf '%s' "$value" | grep -o '"url"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' || true)
        if [[ "$status" != "live" ]] || ! isAllowedStreamUrl "$url"; then
            printf '{"success":false,"status":"technical_error","method":"%s","username":"%s","message":"invalid extractor result"}' "$method" "$username"
            return 0
        fi
        printf '%s' "$value" | sed 's/"success"[[:space:]]*:[[:space:]]*true/"success": true, "status": "live"/'
        return 0
    fi

    # Check success is explicitly false
    success=$(printf '%s' "$value" | grep -o '"success"[[:space:]]*:[[:space:]]*false' || true)
    if [[ -z "$success" ]]; then
        printf '{"success":false,"status":"technical_error","method":"%s","username":"%s","message":"invalid extractor result"}' "$method" "$username"
        return 0
    fi

    # Extract fields and normalize
    local orig_status method_val username_val
    orig_status=$(printf '%s' "$value" | grep -o '"status"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' || true)
    method_val=$(printf '%s' "$value" | grep -o '"method"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' || true)
    username_val=$(printf '%s' "$value" | grep -o '"username"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' || true)

    local final_status
    if [[ -n "$orig_status" ]] && [[ -n "${FAILURE_STATUSES[$orig_status]:-}" ]]; then
        final_status="$orig_status"
    else
        final_status="technical_error"
    fi

    # Build result without url, streams, allUrls
    local result
    result=$(printf '%s' "$value" | sed -E 's/"url"[[:space:]]*:[[:space:]]*"[^"]*",?//g; s/"streams"[[:space:]]*:[[:space:]]*"[^"]*",?//g; s/"allUrls"[[:space:]]*:[[:space:]]*"[^"]*",?//g')
    result=$(printf '%s' "$result" | sed -E 's/"success"[[:space:]]*:[[:space:]]*false/"success": false, "status": "'"${final_status}"'"')
    if [[ -z "$method_val" ]]; then
        result=$(printf '%s' "$result" | sed -E 's/("success"[^}]*),/\1, "method": "'"${method}"'",/')
    fi
    if [[ -z "$username_val" ]]; then
        result=$(printf '%s' "$result" | sed -E 's/("method"[^}]*),/\1, "username": "'"${username}"'",/')
    fi

    printf '%s' "$result"
}

# Classify final failure from array of results
classifyFinalFailure() {
    local results="$1"
    local status_list overloaded=false restricted=false technical_error=false offline=false dependency_missing=false

    # Extract statuses
    while IFS= read -r status; do
        [[ -z "$status" ]] && continue
        case "$status" in
            overloaded) overloaded=true ;;
            restricted) restricted=true ;;
            technical_error) technical_error=true ;;
            offline) offline=true ;;
            dependency_missing) dependency_missing=true ;;
        esac
    done < <(printf '%s' "$results" | grep -o '"status"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' | sort -u)

    if [[ "$overloaded" == "true" ]]; then
        printf 'overloaded'
    elif [[ "$restricted" == "true" ]]; then
        printf 'restricted'
    elif [[ "$technical_error" == "true" ]]; then
        printf 'technical_error'
    elif [[ "$offline" == "true" ]]; then
        printf 'offline'
    elif [[ "$dependency_missing" == "true" ]]; then
        printf 'dependency_missing'
    else
        printf 'technical_error'
    fi
}

# Exit code for result
exitCodeForResult() {
    local result="$1"

    # Check success and status
    local success status
    success=$(printf '%s' "$result" | grep -o '"success"[[:space:]]*:[[:space:]]*true' || true)
    status=$(printf '%s' "$result" | grep -o '"status"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/' || true)

    if [[ -n "$success" ]] && [[ "$status" == "live" ]]; then
        printf '0'
        return 0
    fi

    if [[ "$status" == "overloaded" ]]; then
        printf '75'
        return 0
    fi

    if [[ "$status" == "offline" ]] || [[ "$status" == "restricted" ]]; then
        printf '1'
        return 0
    fi

    printf '2'
}

# Classify direct live state from page data
classifyDirectLiveState() {
    local username="$1"
    local currentPath="$2"
    local title="$3"
    local bodyText="$4"
    local successfulStreamResponse="$5"

    local expectedPath="/@${username}/live"
    if [[ "$currentPath" != "$expectedPath" ]]; then
        printf '{"status":"offline","reason":"target live page redirected"}'
        return 0
    fi

    if [[ "$successfulStreamResponse" == "true" ]]; then
        printf '{"status":"live","reason":"successful TikTok CDN stream response"}'
        return 0
    fi

    # Normalize body and title
    local normalizedBody normalizedTitle
    normalizedBody=$(printf '%s' "$bodyText" | tr -s '[:space:]' ' ' | tr '[:upper:]' '[:lower:]')
    normalizedTitle=$(printf '%s' "$title" | tr '[:upper:]' '[:lower:]')

    local accountLiveTitle="false"
    if [[ "$normalizedTitle" == *"(@${username,,}) is live"* ]]; then
        accountLiveTitle="true"
    fi

    # Check ended markers
    local endedMarkers=(
        "live has ended"
        "das live ist beendet"
        "live wurde beendet"
        "dieses live ist beendet"
        "stream has ended"
    )
    for marker in "${endedMarkers[@]}"; do
        if [[ "$normalizedBody" == *"$marker"* ]]; then
            printf '{"status":"offline","reason":"target live page reports ended stream"}'
            return 0
        fi
    done

    # Check restriction markers
    local restrictionMarkers=(
        "dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten"
        "melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen"
        "bei tiktok anmelden"
        "melde dich dich an für das volle live-erlebnis"
        "melde dich an für das vollständige erlebnis"
        "this live may contain content that could be uncomfortable"
        "log in to tiktok"
        "log in for the full live experience"
        "mature content"
        "age-restricted"
        "viewer discretion"
    )
    if [[ "$accountLiveTitle" == "true" ]]; then
        for marker in "${restrictionMarkers[@]}"; do
            if [[ "$normalizedBody" == *"$marker"* ]]; then
                printf '{"status":"restricted","reason":"target live page requires authentication"}'
                return 0
            fi
        done
        printf '{"status":"restricted","reason":"target is live but no accessible media response was available"}'
        return 0
    fi

    printf '{"status":"offline","reason":"no account-specific live signal"}'
}

# Forced offline test mode
forcedOffline() {
    local method="$1"
    local username="$2"

    if [[ "${TIKTOK_TEST_OFFLINE:-}" != "1" ]]; then
        return 1
    fi

    local msg
    msg=$(printf '{"success":false,"status":"offline","method":"%s","username":"%s","message":"forced offline test mode"}' "$method" "$username")
    printf '%s\n' "$msg" >&2
    return 0
}
