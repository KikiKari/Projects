#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "be0a8e5f8bd43cee7703dded6b279fc640a7b36379ba840748d62591b9fa10a4", "source_sha256": "923bf738b8c9f14c94d67aa34e68042fd1e5d1a5fac0b6c318ef83a0b6dbeb0d", "target_language": "shell"}
# github_publisher.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/github_publisher.py
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# ============================================================================
# Configuration
# ============================================================================
REPO_OWNER="KikiKari"
REPO_NAME="OpenClaw"
BRANCH="gateway1-abstractions"
REMOTE_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}.git"
API_BASE="https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}"
LANGUAGES=(perl5 powershell perl6 tcl javascript ruby python lua shell go java c cpp php fsharp css)

# ============================================================================
# State handling
# ============================================================================
STATE_FILE="${STATE_FILE:-/tmp/github_publisher_state.json}"

load_state() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo '{}'
    fi
}

save_state() {
    local json="$1"
    printf '%s\n' "$json" > "$STATE_FILE"
}

get_state_value() {
    local json="$1" key="$2"
    echo "$json" | jq -r ".$key // empty"
}

set_state_value() {
    local json="$1" key="$2" value="$3"
    echo "$json" | jq --arg key "$key" --argjson value "$value" '.[$key] = $value'
}

delete_state_key() {
    local json="$1" key="$2"
    echo "$json" | jq "del(.$key)"
}

# ============================================================================
# HTTP helpers
# ============================================================================
http_get() {
    local url="$1" token="$2"
    curl -fsSL -H "Authorization: Bearer $token" \
         -H "Accept: application/vnd.github+json" \
         -H "X-GitHub-Api-Version: 2022-11-28" \
         -H "User-Agent: abstractions-manager" \
         "$url"
}

http_put() {
    local url="$1" token="$2" data="$3"
    curl -fsSL -X PUT -H "Authorization: Bearer $token" \
         -H "Accept: application/vnd.github+json" \
         -H "X-GitHub-Api-Version: 2022-11-28" \
         -H "User-Agent: abstractions-manager" \
         -d "$data" "$url"
}

# ============================================================================
# Observer outbox (replay commit receipts)
# ============================================================================
flush_observer_outbox() {
    local state_json="$1"
    local pending
    pending=$(echo "$state_json" | jq -r '.observer_commit_outbox // [] | @sh')
    eval "pending=($pending)"
    if [[ ${#pending[@]} -eq 0 ]]; then
        echo "$state_json"
        return 0
    fi

    # The original Python code imports a local module. In Bash we cannot do that.
    # We simulate by writing each SHA to a FIFO or calling an external command.
    # Here we just print them; replace with actual observer integration if needed.
    for sha in "${pending[@]}"; do
        echo "Enqueueing commit $sha to observer" >&2
        # Example: observer_enqueue "KikiKari/OpenClaw" "$sha" "gateway1-abstractions"
    done

    # Clear outbox after successful enqueue
    state_json=$(echo "$state_json" | jq 'del(.observer_commit_outbox)')
    echo "$state_json"
}

remember_publication() {
    local response_json="$1" state_json="$2"
    local sha
    sha=$(echo "$response_json" | jq -r '.commit.sha // empty')
    if [[ -z "$sha" || ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
        echo "missing publication commit" >&2
        return 1
    fi

    local pending
    pending=$(echo "$state_json" | jq -r '.observer_commit_outbox // [] | @sh')
    eval "pending=($pending)"
    if [[ ! " ${pending[*]} " =~ " $sha " ]]; then
        pending+=("$sha")
        state_json=$(echo "$state_json" | jq --argjson pending "$(printf '%s\n' "${pending[@]}" | jq -R . | jq -s .)" '.observer_commit_outbox = $pending')
    fi

    flush_observer_outbox "$state_json"
}

# ============================================================================
# Uncertain publications reconciliation
# ============================================================================
reconcile_uncertain() {
    local state_json="$1" token="$2"
    local pending_json
    pending_json=$(echo "$state_json" | jq -r '.observer_uncertain_publications // {}')
    if [[ "$pending_json" == "null" ]]; then
        pending_json='{}'
    fi

    local name digest
    while IFS=$'\t' read -r name digest; do
        [[ -z "$name" ]] && continue
        local query_url="${API_BASE}/commits?sha=${BRANCH}&path=${name}&per_page=1"
        local commits_json
        commits_json=$(http_get "$query_url" "$token") || continue
        local sha
        sha=$(echo "$commits_json" | jq -r '.[0].sha // empty')
        [[ -z "$sha" || ! "$sha" =~ ^[0-9a-f]{40}$ ]] && continue

        local content_url="${API_BASE}/contents/$(printf '%s' "$name" | jq -sRr @uri)?ref=${sha}"
        local item_json
        item_json=$(http_get "$content_url" "$token") || continue
        local encoding content data
        encoding=$(echo "$item_json" | jq -r '.encoding // empty')
        [[ "$encoding" != "base64" ]] && continue
        content=$(echo "$item_json" | jq -r '.content // empty')
        data=$(printf '%s' "$content" | base64 -d)
        local actual_digest
        actual_digest=$(printf '%s' "$data" | sha256sum | awk '{print $1}')
        [[ "$actual_digest" != "$digest" ]] && continue

        # Remember publication
        local receipt_json="{\"commit\":{\"sha\":\"$sha\"}}"
        state_json=$(remember_publication "$receipt_json" "$state_json")
        # Remove from uncertain
        pending_json=$(echo "$pending_json" | jq --arg name "$name" 'del(.[$name])')
        state_json=$(echo "$state_json" | jq --argjson pending "$pending_json" '.observer_uncertain_publications = $pending')
    done < <(echo "$pending_json" | jq -r 'to_entries[] | "\(.key)\t\(.value)"')

    echo "$state_json"
}

mark_uncertain() {
    local name="$1" digest="$2" state_json="$3"
    local existing
    existing=$(echo "$state_json" | jq -r --arg name "$name" '.observer_uncertain_publications[$name] // empty')
    if [[ -n "$existing" && "$existing" != "$digest" ]]; then
        echo "previous publication result remains unknown" >&2
        return 1
    fi
    state_json=$(echo "$state_json" | jq --arg name "$name" --arg digest "$digest" '.observer_uncertain_publications[$name] = $digest')
    echo "$state_json"
}

clear_uncertain() {
    local name="$1" state_json="$2"
    state_json=$(echo "$state_json" | jq --arg name "$name" 'del(.observer_uncertain_publications[$name])')
    echo "$state_json"
}

# ============================================================================
# Synchronize checkout
# ============================================================================
synchronize_checkout() {
    local root="$1"
    root=$(realpath "$root")
    local tmpdir snapshot revision
    tmpdir=$(mktemp -d -t abstractions-snapshot-XXXXXX)
    snapshot="$tmpdir/repo"
    git clone --quiet --depth=1 --single-branch --branch "$BRANCH" "$REMOTE_URL" "$snapshot"
    revision=$(git -C "$snapshot" rev-parse HEAD)

    declare -A counts
    for language in "${LANGUAGES[@]}"; do
        local source="$snapshot/$language"
        local target="$root/$language"
        if [[ -L "$source" || -L "$target" ]]; then
            echo "language directory is a symlink" >&2
            rm -rf "$tmpdir"
            return 1
        fi
        if [[ -e "$source" && ! -d "$source" ]]; then
            echo "invalid remote language directory" >&2
            rm -rf "$tmpdir"
            return 1
        fi
        mkdir -p "$target"

        declare -A known
        while IFS= read -r -d '' file; do
            [[ -f "$file" && ! -L "$file" ]] || continue
            local digest
            digest=$(sha256sum "$file" | awk '{print $1}')
            known["$digest"]=1
        done < <(find "$target" -maxdepth 1 -type f -print0 2>/dev/null)

        local files=()
        if [[ -d "$source" ]]; then
            while IFS= read -r -d '' file; do
                files+=("$file")
            done < <(find "$source" -maxdepth 1 -type f -print0 2>/dev/null)
        fi

        for item in "${files[@]}"; do
            if [[ -L "$item" || ! -f "$item" ]]; then
                echo "invalid remote abstraction" >&2
                rm -rf "$tmpdir"
                return 1
            fi
            local data digest
            data=$(cat "$item")
            digest=$(printf '%s' "$data" | sha256sum | awk '{print $1}')
            if [[ -n "${known[$digest]:-}" ]]; then
                continue
            fi
            local destination="$target/$(basename "$item")"
            if [[ -e "$destination" || -L "$destination" ]]; then
                destination="$target/$(basename "$item" .${item##*.})__pool_$digest.${item##*.}"
            fi
            if [[ -e "$destination" ]]; then
                local existing_data
                existing_data=$(cat "$destination")
                if [[ "$existing_data" != "$data" ]]; then
                    echo "local abstraction conflict" >&2
                    rm -rf "$tmpdir"
                    return 1
                fi
            else
                printf '%s' "$data" > "$destination"
            fi
            known["$digest"]=1
        done
        counts["$language"]=${#files[@]}
    done

    rm -rf "$tmpdir"
    echo "$revision"
    for language in "${LANGUAGES[@]}"; do
        echo "${counts[$language]:-0}"
    done
}

# ============================================================================
# Update STATUS.md counts
# ============================================================================
update_status_counts() {
    local path="$1" revision="$2"
    shift 2
    local counts=("$@")
    local text
    text=$(cat "$path")
    local rows=()
    rows+=("## Bestand")
    rows+=("")
    rows+=("GitHub-Stand: \`$revision\`")
    rows+=("")
    rows+=("| Zielsprache | Dateien |")
    rows+=("|---|---:|")
    local total=0
    for i in "${!LANGUAGES[@]}"; do
        local lang="${LANGUAGES[$i]}"
        local cnt="${counts[$i]}"
        rows+=("| $lang | $cnt |")
        total=$((total + cnt))
    done
    rows+=("| **gesamt** | **$total** |")
    rows+=("")
    rows+=("")

    local new_section
    new_section=$(printf '%s\n' "${rows[@]}")
    local updated
    updated=$(printf '%s\n' "$text" | awk -v new="$new_section" '
        BEGIN { in_section=0; replaced=0 }
        /^## Bestand$/ { in_section=1; print new; replaced=1; next }
        in_section && /^## (Geladene )?Quellen$/ { in_section=0 }
        !in_section { print }
        END { if (!replaced) exit 1 }
    ')
    if [[ $? -ne 0 ]]; then
        echo "status inventory section missing" >&2
        return 1
    fi
    printf '%s\n' "$updated" > "$path"
}

# ============================================================================
# Queue artifact
# ============================================================================
queue_artifact() {
    local state_json="$1" root="$2" artifact_path="$3"
    root=$(realpath "$root")
    artifact_path=$(realpath "$artifact_path")
    if [[ -L "$artifact_path" ]]; then
        echo "artifact must not be a symlink" >&2
        return 1
    fi
    local relative
    relative=$(realpath --relative-to="$root" "$artifact_path")
    if [[ "$relative" != "STATUS.md" ]]; then
        local first_part="${relative%%/*}"
        local found=0
        for lang in "${LANGUAGES[@]}"; do
            if [[ "$first_part" == "$lang" ]]; then
                found=1
                break
            fi
        done
        if [[ $found -eq 0 ]]; then
            echo "artifact is outside a language directory" >&2
            return 1
        fi
    fi
    local digest
    digest=$(sha256sum "$artifact_path" | awk '{print $1}')
    state_json=$(echo "$state_json" | jq --arg rel "$relative" --arg digest "$digest" '.ausstehende_veroeffentlichungen[$rel] = $digest')
    echo "$state_json"
}

# ============================================================================
# Publish pending
# ============================================================================
publish_pending() {
    local root="$1" state_json="$2" token="$3"
    root=$(realpath "$root")
    state_json=$(flush_observer_outbox "$state_json")

    local pending_json
    pending_json=$(echo "$state_json" | jq -r '.ausstehende_veroeffentlichungen // {}')
    if [[ "$pending_json" == "null" ]]; then
        pending_json='{}'
    fi

    local uncertain_json
    uncertain_json=$(echo "$state_json" | jq -r '.observer_uncertain_publications // {}')
    [[ "$uncertain_json" == "null" ]] && uncertain_json='{}'

    if [[ "$pending_json" == "{}" && -z "${4:-}" && "$uncertain_json" == "{}" ]]; then
        echo "$state_json"
        return 0
    fi

    if [[ -z "$token" || -z "${token// }" ]]; then
        echo "$state_json"
        return 1
    fi

    state_json=$(reconcile_uncertain "$state_json" "$token")

    local success=1
    local synced=0

    # Sort entries: STATUS.md last
    local entries
    entries=$(echo "$pending_json" | jq -r 'to_entries | sort_by(.key == "STATUS.md") | .[] | "\(.key)\t\(.value)"')

    while IFS=$'\t' read -r name expected; do
        [[ -z "$name" ]] && continue
        local path="$root/$name"
        if [[ -L "$path" ]]; then
            echo "invalid queued path" >&2
            success=0
            continue
        fi
        local real_path
        real_path=$(realpath "$path")
        local rel_check
        rel_check=$(realpath --relative-to="$root" "$real_path")
        if [[ "$rel_check" != "$name" ]]; then
            echo "invalid queued path" >&2
            success=0
            continue
        fi
        local data
        data=$(cat "$path")
        local actual_digest
        actual_digest=$(printf '%s' "$data" | sha256sum | awk '{print $1}')
        if [[ "$actual_digest" != "$expected" ]]; then
            echo "queued artifact changed" >&2
            success=0
            continue
        fi

        if [[ "$name" == "STATUS.md" && -n "${4:-}" ]]; then
            if [[ $success -eq 0 ]]; then
                echo "artifact publication incomplete" >&2
                success=0
                continue
            fi
            local revision counts_arr
            mapfile -t counts_arr < <(synchronize_checkout "$root")
            revision="${counts_arr[0]}"
            counts_arr=("${counts_arr[@]:1}")
            update_status_counts "$path" "$revision" "${counts_arr[@]}"
            data=$(cat "$path")
            expected=$(printf '%s' "$data" | sha256sum | awk '{print $1}')
            pending_json=$(echo "$pending_json" | jq --arg name "$name" --arg digest "$expected" '.[$name] = $digest')
            state_json=$(echo "$state_json" | jq --argjson pending "$pending_json" '.ausstehende_veroeffentlichungen = $pending')
            synced=1
        fi

        local endpoint="${API_BASE}/contents/$(printf '%s' "$name" | jq -sRr @uri)"
        local existing_json
        existing_json=$(http_get "$endpoint?ref=$BRANCH" "$token" 2>/dev/null || echo 'null')

        same_content() {
            local existing="$1"
            local enc content
            enc=$(echo "$existing" | jq -r '.encoding // empty')
            [[ "$enc" != "base64" ]] && return 1
            content=$(echo "$existing" | jq -r '.content // empty')
            local decoded
            decoded=$(printf '%s' "$content" | base64 -d)
            [[ "$decoded" == "$data" ]]
        }

        if [[ "$name" == "STATUS.md" && "$existing_json" != "null" && ! $(same_content "$existing_json") ]]; then
            local sha
            sha=$(echo "$existing_json" | jq -r '.sha // empty')
            if [[ -z "$sha" ]]; then
                echo "missing remote status version" >&2
                success=0
                continue
            fi
            local body
            body=$(jq -n --arg msg "Update abstraction status" --arg branch "$BRANCH" --arg content "$(printf '%s' "$data" | base64)" --arg sha "$sha" '{message:$msg, branch:$branch, content:$content, sha:$sha}')
            state_json=$(mark_uncertain "$name" "$expected" "$state_json")
            local receipt_json
            receipt_json=$(http_put "$endpoint" "$token" "$body")
            state_json=$(remember_publication "$receipt_json" "$state_json")
            state_json=$(clear_uncertain "$name" "$state_json")
        elif [[ "$existing_json" != "null" && ! $(same_content "$existing_json") ]]; then
            # Conflict: try alternate name
            local candidate="$name"
            local stem="${candidate%.*}"
            local ext="${candidate##*.}"
            local alternate="${stem}_${expected:0:12}.${ext}"
            local alt_endpoint="${API_BASE}/contents/$(printf '%s' "$alternate" | jq -sRr @uri)"
            local alt_existing
            alt_existing=$(http_get "$alt_endpoint?ref=$BRANCH" "$token" 2>/dev/null || echo 'null')
            if [[ "$alt_existing" != "null" && ! $(same_content "$alt_existing") ]]; then
                echo "remote artifact conflict" >&2
                success=0
                continue
            fi
            endpoint="$alt_endpoint"
            name="$alternate"
        fi

        if [[ "$existing_json" == "null" ]]; then
            local published_name
            published_name=$(printf '%s' "$endpoint" | sed 's/.*\/contents\///')
            published_name=$(printf '%s' "$published_name" | jq -Rr @uri | sed 's/%2F/\//g')
            local body
            body=$(jq -n --arg msg "Publish script abstraction" --arg branch "$BRANCH" --arg content "$(printf '%s' "$data" | base64)" '{message:$msg, branch:$branch, content:$content}')
            state_json=$(mark_uncertain "$published_name" "$expected" "$state_json")
            local receipt_json
            receipt_json=$(http_put "$endpoint" "$token" "$body")
            state_json=$(remember_publication "$receipt_json" "$state_json")
            state_json=$(clear_uncertain "$published_name" "$state_json")
        fi

        pending_json=$(echo "$pending_json" | jq --arg name "$name" 'del(.[$name])')
        state_json=$(echo "$state_json" | jq --argjson pending "$pending_json" '.ausstehende_veroeffentlichungen = $pending')
    done <<< "$entries"

    if [[ -n "${4:-}" && $synced -eq 0 ]]; then
        synchronize_checkout "$root" >/dev/null || success=0
    fi

    if [[ $success -eq 1 ]]; then
        echo "$state_json"
        return 0
    else
        echo "$state_json"
        return 1
    fi
}

# ============================================================================
# Main entry point (for testing)
# ============================================================================
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    # Example usage: ./github_publisher.sh <root> <state_file> <token> [sync]
    # This is just a demonstration; adapt as needed.
    ROOT="${1:-.}"
    STATE_FILE="${2:-/tmp/github_publisher_state.json}"
    TOKEN="${3:-}"
    SYNC="${4:-}"

    state_json=$(load_state)
    if [[ -n "$SYNC" ]]; then
        state_json=$(publish_pending "$ROOT" "$state_json" "$TOKEN" "sync")
    else
        state_json=$(publish_pending "$ROOT" "$state_json" "$TOKEN")
    fi
    save_state "$state_json"
fi
