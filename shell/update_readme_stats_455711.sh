#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "c515248f909ed692b94713933996562d73e359978e41c4f373b5178dc1440a03", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "shell"}
# update_readme_stats.py — portiert nach shell
# Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Fetch ClawHub stats and update README.md download counts and security status.

API_BASE="https://clawhub.ai/api/v1"
TOKEN="${CLAWHUB_TOKEN:-}"

declare -a SKILLS=(
    "Cluster Gateway|cluster-gateway"
    "MCP Tool Utils|mcp-tool-utils"
    "Reports Creator|reports-creator"
    "Relay Node|relay-node"
    "JSON Utils|json-utils"
    "Log Collector|log-collector"
    "TikTok Live Monitor|tiktok-live-monitor"
    "Doc Scraper|doc-scraper"
    "Workspace Database Manager|workspace-database-manager"
    "Scripting Utils|scripting-utils"
)

# Temporary file for storing parsed stats
TEMP_STATS=$(mktemp)
trap 'rm -f "$TEMP_STATS"' EXIT

fetch_skill() {
    local slug="$1"
    local url="${API_BASE}/skills/${slug}"
    local response
    local http_code

    # Use curl to fetch data
    response=$(curl -sSf -w "\n%{http_code}" \
        -H "Authorization: Bearer ${TOKEN}" \
        -H "Accept: application/json" \
        "$url" 2>/dev/null) || return 1

    # Extract HTTP code (last line) and body (everything before last newline)
    http_code=$(echo "$response" | tail -n1)
    local body
    body=$(echo "$response" | sed '$d')

    if [[ "$http_code" != "200" ]]; then
        echo "HTTP $http_code" >&2
        return 1
    fi

    echo "$body"
}

parse_skill() {
    local json="$1"
    local downloads version security mod is_malware_blocked

    # Extract downloads (default 0)
    downloads=$(echo "$json" | jq -r '.skill.stats.downloads // 0')

    # Extract version (default "1.0.0")
    version=$(echo "$json" | jq -r '.latestVersion.version // "1.0.0"')

    # Ensure version starts with 'v'
    if [[ ! "$version" =~ ^v ]]; then
        version="v${version}"
    fi

    # Extract moderation status
    mod=$(echo "$json" | jq -r '.moderation // null')
    if [[ "$mod" == "null" ]]; then
        security="✅ Pass"
    else
        is_malware_blocked=$(echo "$mod" | jq -r '.isMalwareBlocked // false')
        if [[ "$is_malware_blocked" == "true" ]]; then
            security="🚫 Blocked"
        else
            security="🔍 Review"
        fi
    fi

    echo "${downloads}|${version}|${security}"
}

main() {
    local errors=0
    local stats_count=0

    # Process each skill
    for entry in "${SKILLS[@]}"; do
        local name slug
        name="${entry%%|*}"
        slug="${entry##*|}"

        local data parsed
        if data=$(fetch_skill "$slug"); then
            parsed=$(parse_skill "$data")
            local dl ver sec
            IFS='|' read -r dl ver sec <<< "$parsed"
            echo "${slug}|${dl}|${ver}|${sec}" >> "$TEMP_STATS"
            echo "  OK  ${slug}: ${dl} downloads, ${ver}, ${sec}"
            ((stats_count++))
        else
            echo "  ERR ${slug}: Fetch failed" >&2
            ((errors++))
        fi
    done

    if [[ $stats_count -eq 0 ]]; then
        echo "No data fetched — aborting." >&2
        exit 1
    fi

    # Read README.md content
    local content
    content=$(cat README.md)

    # Update download counts in README.md
    for entry in "${SKILLS[@]}"; do
        local name slug
        name="${entry%%|*}"
        slug="${entry##*|}"

        # Skip if no stats for this slug
        local stat_line
        stat_line=$(grep "^${slug}|" "$TEMP_STATS" 2>/dev/null) || continue

        local dl
        dl=$(echo "$stat_line" | cut -d'|' -f2)

        # Escape special regex characters in name for use in sed
        local escaped_name
        escaped_name=$(printf '%s' "$name" | sed 's/[[\.*^$()+?{|]/\\&/g')

        # Use sed to replace download count in the matching line
        # Pattern: | [Name] ... | <old_count> |
        # We match the full line and replace only the count field
        local new_content
        new_content=$(printf '%s' "$content" | sed -E "s/(\\|\\s*\\[?${escaped_name}\\]?[^|]*\\|[^|]*\\|)[[:space:]]*[0-9]+([[:space:]]*\\|)/\\1 ${dl}\\2/i")

        if [[ "$new_content" != "$content" ]]; then
            content="$new_content"
            echo "  Updated: ${name} -> ${dl}"
        fi
    done

    # Write updated content back to README.md
    printf '%s\n' "$content" > README.md

    echo "Done: ${stats_count} skills, ${errors} errors."
}

main "$@"
