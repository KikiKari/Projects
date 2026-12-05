#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "c9998ef1e7498e3370e8863be6e3e8188b780f13e59b71323f668c65903328a0", "source_sha256": "6f37af17fe377136e402f0aac2f480c9111ea1ae62877a98194b7e77c1f4a3e1", "target_language": "shell"}
# gateway_transport.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/gateway_transport.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# gateway_transport.sh - Gateway-authenticated transport with manager-owned attempt records.
# An attempt is saved before submission. If its outcome is uncertain, subsequent
# calls only query the same node and attempt; they do not submit it again.

# Global variables
declare -A STATE=()
declare -r STATE_FILE=""
declare -r GATEWAY_URL=""
declare -r GATEWAY_TOKEN=""
declare TIMEOUT=3900
declare INTERVAL=3
declare TIMEOUT_NODE4=150
declare TIMEOUT_OTHER=40

# Constants
FAILURE_REASONS=(
    "provider_billing" "provider_authentication" "provider_permission"
    "provider_rate_limit" "provider_invalid_request" "provider_model_unavailable"
    "provider_server_error" "provider_timeout" "provider_transport"
    "provider_invalid_response" "provider_http_error" "provider_response_too_large"
    "provider_invalid_json" "provider_missing_fields" "provider_incomplete_finish"
    "provider_empty_content" "provider_usage_limit" "worker_failed"
    "worker_input_or_system" "worker_invalid_job" "worker_node_mismatch"
    "worker_credential_missing" "worker_invalid_settings" "worker_response_too_large"
    "worker_exit_nonzero" "worker_unavailable" "worker_job_already_admitted"
    "worker_capacity" "node_process_restarted" "worker_invalid_response"
    "source_correction_unsupported" "source_correction_source_hash_mismatch"
    "source_correction_corrected_hash_mismatch" "source_correction_rejected"
)

# Helper functions
log_diagnostics() {
    local node="$1"
    local status_json="$2"
    
    if [[ ! "$node" =~ ^(node[1-6])$ ]]; then
        return
    fi

    # Extract diagnostics array from status JSON
    local diagnostics
    diagnostics=$(echo "$status_json" | jq -c '.diagnostics // []' 2>/dev/null || echo '[]')
    
    # Process up to 48 items
    local count=0
    echo "$diagnostics" | jq -c '.[]' 2>/dev/null | while read -r item && [[ $count -lt 48 ]]; do
        # Validate item structure
        local model provider reason http_status
        model=$(echo "$item" | jq -r '.model // empty')
        provider=$(echo "$item" | jq -r '.provider // empty')
        reason=$(echo "$item" | jq -r '.reason // empty')
        http_status=$(echo "$item" | jq -r '.http_status // 0')

        # Validate model format
        if [[ ! "$model" =~ ^[A-Za-z0-9_.:/-]{1,160}$ ]]; then
            continue
        fi

        # Validate provider
        if [[ ! "$provider" =~ ^(openai|openrouter|ollama|docker)$ ]]; then
            continue
        fi

        # Validate reason
        local valid_reason=false
        for r in "${FAILURE_REASONS[@]}"; do
            if [[ "$r" == "$reason" ]]; then
                valid_reason=true
                break
            fi
        done
        if [[ "$valid_reason" != "true" ]]; then
            continue
        fi

        # Validate http_status if present
        if [[ "$http_status" != "0" ]]; then
            if ! [[ "$http_status" =~ ^[0-9]+$ ]] || [[ "$http_status" -lt 100 ]] || [[ "$http_status" -gt 599 ]]; then
                continue
            fi
        fi

        echo "provider_detail node=$node model=$model provider=$provider reason=$reason http=$http_status"
        ((count++)) || true
    done
}

failure_reason() {
    local status_json="$1"
    local reason
    reason=$(echo "$status_json" | jq -r '.reason // empty')
    
    # Check if reason is in FAILURE_REASONS
    for r in "${FAILURE_REASONS[@]}"; do
        if [[ "$r" == "$reason" ]]; then
            echo "$reason"
            return
        fi
    done
    echo "unspecified"
}

safe_diagnostics() {
    local status_json="$1"
    local diagnostics
    diagnostics=$(echo "$status_json" | jq -c '.diagnostics // []' 2>/dev/null || echo '[]')
    
    # Process up to 48 items
    local count=0
    echo "$diagnostics" | jq -c '.[]' 2>/dev/null | while read -r item && [[ $count -lt 48 ]]; do
        local model provider reason http_status
        model=$(echo "$item" | jq -r '.model // empty')
        provider=$(echo "$item" | jq -r '.provider // empty')
        reason=$(echo "$item" | jq -r '.reason // empty')
        http_status=$(echo "$item" | jq -r '.http_status // 0')

        # Validate model format
        if [[ ! "$model" =~ ^[A-Za-z0-9_.:/-]{1,160}$ ]]; then
            continue
        fi

        # Validate provider
        if [[ ! "$provider" =~ ^(openai|openrouter|ollama|docker)$ ]]; then
            continue
        fi

        # Validate reason
        local valid_reason=false
        for r in "${FAILURE_REASONS[@]}"; do
            if [[ "$r" == "$reason" ]]; then
                valid_reason=true
                break
            fi
        done
        if [[ "$valid_reason" != "true" ]]; then
            continue
        fi

        # Validate http_status if present
        if [[ "$http_status" != "0" ]]; then
            if ! [[ "$http_status" =~ ^[0-9]+$ ]] || [[ "$http_status" -lt 100 ]] || [[ "$http_status" -gt 599 ]]; then
                continue
            fi
        fi

        # Output as JSON object
        local output='{"model":"'"$model"'","provider":"'"$provider"'","reason":"'"$reason"'"}'
        if [[ "$http_status" != "0" ]]; then
            output="${output%}}},\"http_status\":$http_status}}"
        fi
        echo "$output"
        ((count++)) || true
    done
}

gateway_token() {
    local token=""
    
    # Try environment variable first
    token="${OPENCLAW_GATEWAY_TOKEN:-}"
    token="${token// /}"  # trim whitespace
    if [[ -n "$token" ]]; then
        echo "$token"
        return
    fi

    # Try config file
    local config_path="${OPENCLAW_CONFIG_PATH:-$HOME/.openclaw/openclaw.json}"
    if [[ -f "$config_path" ]]; then
        token=$(jq -r '.gateway.auth.token // empty' "$config_path" 2>/dev/null || echo "")
        # Check if token starts with ${ (template variable)
        if [[ "$token" =~ ^\$\{ ]]; then
            token=""
        fi
        token="${token// /}"  # trim whitespace
    fi
    echo "$token"
}

# Simulate urllib.parse.urlsplit for URL validation
validate_url() {
    local url="$1"
    
    # Check scheme
    if [[ ! "$url" =~ ^(http|https):// ]]; then
        echo "invalid Gateway URL" >&2
        return 1
    fi
    
    # Extract hostname
    local hostname
    hostname=$(echo "$url" | sed -E 's|^[a-z]+://([^/]+).*|\1|')
    
    if [[ -z "$hostname" ]]; then
        echo "invalid Gateway URL" >&2
        return 1
    fi
    
    # Check for loopback on http
    if [[ "$url" =~ ^http:// ]] && [[ ! "$hostname" =~ ^(127\.0\.0\.1|localhost|\[::1\])$ ]]; then
        echo "unencrypted Gateway must use loopback" >&2
        return 1
    fi
    
    return 0
}

# Simulate urllib.request.urlopen with curl
gateway_request() {
    local node="$1"
    local request_json="$2"
    local device_id="$3"
    
    local url="$GATEWAY_URL"
    local payload
    payload=$(jq -n --arg node "$node" --arg device_id "${device_id:-}" --argjson request "$request_json" \
        '{node: $node, device_id: ($device_id // null), request: $request}' | jq -c '.')
    
    local headers=()
    headers+=("-H" "Authorization: Bearer $GATEWAY_TOKEN")
    headers+=("-H" "Content-Type: application/json")
    
    local timeout="$TIMEOUT_OTHER"
    if [[ "$node" == "node4" ]]; then
        timeout="$TIMEOUT_NODE4"
    fi
    
    local response
    response=$(curl -s -S -X POST -m "$timeout" -d "$payload" "${headers[@]}" "$url" 2>/dev/null) || {
        echo "Gateway request failed" >&2
        return 1
    }
    
    # Check response size (max 4MB)
    local size
    size=$(echo -n "$response" | wc -c)
    if [[ "$size" -gt 4000000 ]]; then
        echo "response too large" >&2
        return 1
    fi
    
    # Validate JSON structure
    if ! echo "$response" | jq -e '.result' >/dev/null 2>&1; then
        echo "invalid gateway response" >&2
        return 1
    fi
    
    # Check device_id if provided
    if [[ -n "$device_id" ]]; then
        local response_device_id
        response_device_id=$(echo "$response" | jq -r '.device_id // empty')
        if [[ "$response_device_id" != "$device_id" ]]; then
            echo "gateway device identity mismatch" >&2
            return 1
        fi
    fi
    
    echo "$response" | jq -c '.result'
}

# Check if a job can be retried based on previous attempts
can_retry_failed() {
    local entry_json="$1"
    local model_phase="$2"
    
    # If entry is null or status is not failed, return false
    if [[ -z "$entry_json" ]] || [[ "$entry_json" == "null" ]]; then
        echo "false"
        return
    fi
    
    local status
    status=$(echo "$entry_json" | jq -r '.status // empty')
    
    if [[ "$status" == "failed" ]]; then
        # Check if model_phase is different (simplified check)
        local entry_phase
        entry_phase=$(echo "$entry_json" | jq -r '.job.model_phase // empty')
        if [[ "$entry_phase" != "$model_phase" ]]; then
            echo "true"
            return
        fi
    fi
    
    echo "false"
}

# Save state to file
save_state() {
    local state_json="$1"
    echo "$state_json" | jq -c '.' > "$STATE_FILE"
}

# Load state from file
load_state() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo '{}'
    fi
}

# Release pending jobs
release_pending() {
    local state_json="$1"
    
    # Get auftraege entries
    local auftraege
    auftraege=$(echo "$state_json" | jq -c '.auftraege // {}')
    
    # Process each entry
    echo "$auftraege" | jq -c '.[]' 2>/dev/null | while read -r entry; do
        local status job
        status=$(echo "$entry" | jq -r '.status // empty')
        job=$(echo "$entry" | jq -c '.job // {}')
        
        if [[ "$status" =~ ^(completed|rejected|failed)$ ]] && [[ "$job" != "{}" ]] && [[ -n "$job" ]]; then
            local selected_node job_id attempt_id selected_device_id target_language
            selected_node=$(echo "$job" | jq -r '.selected_node // empty')
            job_id=$(echo "$job" | jq -r '.job_id // empty')
            attempt_id=$(echo "$job" | jq -r '.attempt_id // empty')
            selected_device_id=$(echo "$job" | jq -r '.selected_device_id // empty')
            target_language=$(echo "$job" | jq -r '.target_language // empty')
            
            # Check if already released
            local released
            released=$(echo "$entry" | jq -r '.released // false')
            if [[ "$released" == "true" ]]; then
                continue
            fi
            
            # Call release operation
            local release_request
            release_request=$(jq -n --arg job_id "$job_id" --arg attempt_id "$attempt_id" \
                --arg selected_device_id "$selected_device_id" \
                '{operation: "release", job_id: $job_id, attempt_id: $attempt_id}')
            
            local result
            result=$(gateway_request "$selected_node" "$release_request" "$selected_device_id") || {
                # Retry cleanup later
                continue
            }
            
            # Validate result
            local result_status
            result_status=$(echo "$result" | jq -r '.status // empty')
            
            if [[ "$result_status" == "released" ]]; then
                # Check all fields match
                local match=true
                for key in job_id attempt_id selected_node target_language; do
                    local entry_val result_val
                    entry_val=$(echo "$entry" | jq -r ".job.$key // empty")
                    result_val=$(echo "$result" | jq -r ".$key // empty")
                    if [[ "$entry_val" != "$result_val" ]]; then
                        match=false
                        break
                    fi
                done
                
                if [[ "$match" == "true" ]]; then
                    # Mark as released in state
                    local updated_entry
                    updated_entry=$(echo "$entry" | jq '.released = true')
                    # Update state (simplified - would need proper state management)
                    echo "$updated_entry"
                fi
            fi
        fi
    done
}

# Reject a job
reject() {
    local state_json="$1"
    local job_json="$2"
    local reason="$3"
    
    local source_sha256 target_language
    source_sha256=$(echo "$job_json" | jq -r '.source_sha256 // empty')
    target_language=$(echo "$job_json" | jq -r '.target_language // empty')
    
    local key="${source_sha256}:${target_language}"
    
    # Get entry
    local entry
    entry=$(echo "$state_json" | jq -c --arg key "$key" '.auftraege[$key] // {}')
    
    if [[ "$entry" == "{}" ]] || [[ -z "$entry" ]]; then
        return
    fi
    
    local status attempt_id
    status=$(echo "$entry" | jq -r '.status // empty')
    attempt_id=$(echo "$entry" | jq -r '.job.attempt_id // empty')
    job_attempt_id=$(echo "$job_json" | jq -r '.attempt_id // empty')
    
    if [[ "$status" != "completed" ]]; then
        return
    fi
    
    if [[ "$attempt_id" != "$job_attempt_id" ]]; then
        echo "rejected attempt identity mismatch" >&2
        return 1
    fi
    
    # Update entry
    local validation_error
    validation_error=$(echo "$reason" | cut -c1-500)
    
    local updated_entry
    updated_entry=$(echo "$entry" | jq \
        --arg status "rejected" \
        --arg validation_error "$validation_error" \
        '.status = $status | .validation_error = $validation_error')
    
    # Update state
    local new_state
    new_state=$(echo "$state_json" | jq --arg key "$key" --argjson entry "$updated_entry" '.auftraege[$key] = $entry')
    save_state "$new_state"
}

# Main transport function
gateway_transport() {
    local state_json="$1"
    local job_json="$2"
    
    # Validate job
    local source_sha256 target_language selected_device_id
    source_sha256=$(echo "$job_json" | jq -r '.source_sha256 // empty')
    target_language=$(echo "$job_json" | jq -r '.target_language // empty')
    selected_device_id=$(echo "$job_json" | jq -r '.selected_device_id // empty')
    
    if [[ -z "$source_sha256" ]] || [[ -z "$target_language" ]] || [[ -z "$selected_device_id" ]]; then
        echo "missing source identity" >&2
        return 1
    fi
    
    local key="${source_sha256}:${target_language}"
    
    # Get entry
    local entry
    entry=$(echo "$state_json" | jq -c --arg key "$key" '.auftraege[$key] // {}')
    
    # Check if we can retry failed
    local next_phase
    next_phase=$(can_retry_failed "$entry" "$(echo "$job_json" | jq -r '.model_phase // empty')")
    
    if [[ "$entry" != "{}" ]] && [[ -n "$entry" ]] && [[ "$entry" != "null" ]]; then
        local entry_status
        entry_status=$(echo "$entry" | jq -r '.status // empty')
        
        if [[ "$entry_status" == "rejected" ]] || [[ "$next_phase" == "true" ]]; then
            # Release previous attempt
            local job
            job=$(echo "$entry" | jq -c '.job // {}')
            local selected_node job_id attempt_id selected_device_id target_language
            selected_node=$(echo "$job" | jq -r '.selected_node // empty')
            job_id=$(echo "$job" | jq -r '.job_id // empty')
            attempt_id=$(echo "$job" | jq -r '.attempt_id // empty')
            selected_device_id=$(echo "$job" | jq -r '.selected_device_id // empty')
            target_language=$(echo "$job" | jq -r '.target_language // empty')
            
            # Check if already released
            local released
            released=$(echo "$entry" | jq -r '.released // false')
            if [[ "$released" != "true" ]]; then
                local release_request
                release_request=$(jq -n --arg job_id "$job_id" --arg attempt_id "$attempt_id" \
                    --arg selected_device_id "$selected_device_id" \
                    '{operation: "release", job_id: $job_id, attempt_id: $attempt_id}')
                
                local result
                result=$(gateway_request "$selected_node" "$release_request" "$selected_device_id") || {
                    echo "previous attempt release is unresolved" >&2
                    return 1
                }
                
                local result_status
                result_status=$(echo "$result" | jq -r '.status // empty')
                
                if [[ "$result_status" == "released" ]]; then
                    # Update entry to mark released
                    entry=$(echo "$entry" | jq '.released = true')
                else
                    echo "previous attempt release is unresolved" >&2
                    return 1
                fi
            fi
            
            # Create new attempt
            local new_attempt_id
            new_attempt_id=$(uuidgen 2>/dev/null || echo "attempt-$(date +%s)-$$")
            
            # Build previous attempts array
            local previous_attempts
            previous_attempts=$(echo "$entry" | jq -c '.previous_attempts // []')
            
            local new_previous
            new_previous=$(echo "$entry" | jq -c --arg job_id "$job_id" --arg attempt_id "$attempt_id" \
                --arg selected_node "$selected_node" --arg status "$entry_status" \
                --arg model_phase "$(echo "$entry" | jq -r '.job.model_phase // empty')" \
                --arg validation_error "$(echo "$entry" | jq -r '.validation_error // empty')" \
                '.previous_attempts + [{
                    job_id: $job_id,
                    attempt_id: $attempt_id,
                    selected_node: $selected_node,
                    status: $status,
                    model_phase: $model_phase,
                    validation_error: $validation_error
                }]')
            
            # Create new entry
            local original
            original=$(echo "$job_json" | jq -c --arg attempt_id "$new_attempt_id" '.attempt_id = $attempt_id')
            
            entry=$(jq -n --argjson job "$original" --arg status "submitted" \
                --argjson previous_attempts "$(echo "$new_previous" | jq -c '.previous_attempts')" \
                '{job: $job, status: $status, previous_attempts: $previous_attempts}')
            
            # Update state
            state_json=$(echo "$state_json" | jq --arg key "$key" --argjson entry "$entry" '.auftraege[$key] = $entry')
            save_state "$state_json"
        fi
    fi
    
    # If no entry exists, create one
    if [[ "$entry" == "{}" ]] || [[ -z "$entry" ]] || [[ "$entry" == "null" ]]; then
        local new_attempt_id
        new_attempt_id=$(uuidgen 2>/dev/null || echo "attempt-$(date +%s)-$$")
        
        local original
        original=$(echo "$job_json" | jq -c --arg attempt_id "$new_attempt_id" '.attempt_id = $attempt_id')
        
        entry=$(jq -n --argjson job "$original" --arg status "submitted" '{job: $job, status: $status}')
        
        # Update state
        state_json=$(echo "$state_json" | jq --arg key "$key" --argjson entry "$entry" '.auftraege[$key] = $entry')
        save_state "$state_json"
    fi
    
    # Get original job
    local original
    original=$(echo "$entry" | jq -c '.job')
    
    # Update job with original values
    job_json=$(echo "$job_json" | jq -c --argjson original "$original" '. * $original')
    
    # Check if response already exists
    local response
    response=$(echo "$entry" | jq -c '.response // null')
    if [[ "$response" != "null" ]] && [[ -n "$response" ]]; then
        # Release if not already released
        local released
        released=$(echo "$entry" | jq -r '.released // false')
        if [[ "$released" != "true" ]]; then
            local selected_node job_id attempt_id selected_device_id
            selected_node=$(echo "$original" | jq -r '.selected_node // empty')
            job_id=$(echo "$original" | jq -r '.job_id // empty')
            attempt_id=$(echo "$original" | jq -r '.attempt_id // empty')
            selected_device_id=$(echo "$original" | jq -r '.selected_device_id // empty')
            
            local release_request
            release_request=$(jq -n --arg job_id "$job_id" --arg attempt_id "$attempt_id" \
                --arg selected_device_id "$selected_device_id" \
                '{operation: "release", job_id: $job_id, attempt_id: $attempt_id}')
            
            gateway_request "$selected_node" "$release_request" "$selected_device_id" || true
        fi
        echo "$response"
        return 0
    fi
    
    # Check if failed
    local status
    status=$(echo "$entry" | jq -r '.status // empty')
    if [[ "$status" == "failed" ]]; then
        echo "attempt requires reconciliation" >&2
        return 1
    fi
    
    # Submit if fresh
    local fresh=false
    if [[ "$entry" == "{}" ]] || [[ -z "$entry" ]] || [[ "$entry" == "null" ]]; then
        fresh=true
    fi
    
    local new_status=""
    if [[ "$fresh" == "true" ]]; then
        local execute_request
        execute_request=$(jq -n --argjson job "$original" '{operation: "execute", job: $job}')
        
        new_status=$(gateway_request "${original.selected_node}" "$execute_request" "${original.selected_device_id}") || {
            # Request may have been accepted, query instead
            new_status=""
        }
    fi
    
    # Deadline calculation (simplified - would need proper time handling)
    local start_time
    start_time=$(date +%s)
    local deadline=$((start_time + TIMEOUT))
    
    while true; do
        if [[ -z "$new_status" ]]; then
            local selected_node job_id attempt_id selected_device_id
            selected_node=$(echo "$original" | jq -r '.selected_node // empty')
            job_id=$(echo "$original" | jq -r '.job_id // empty')
            attempt_id=$(echo "$original" | jq -r '.attempt_id // empty')
            selected_device_id=$(echo "$original" | jq -r '.selected_device_id // empty')
            
            local status_request
            status_request=$(jq -n --arg job_id "$job_id" --arg attempt_id "$attempt_id" \
                --arg selected_device_id "$selected_device_id" \
                '{operation: "status", job_id: $job_id, attempt_id: $attempt_id}')
            
            new_status=$(gateway_request "$selected_node" "$status_request" "$selected_device_id") || {
                echo "attempt is not known by the node" >&2
                return 1
            }
        fi
        
        # Validate status identity
        local status_job_id status_attempt_id status_node status_target_lang
        status_job_id=$(echo "$new_status" | jq -r '.job_id // empty')
        status_attempt_id=$(echo "$new_status" | jq -r '.attempt_id // empty')
        status_node=$(echo "$new_status" | jq -r '.selected_node // empty')
        status_target_lang=$(echo "$new_status" | jq -r '.target_language // empty')
        
        if [[ "$status_job_id" != "$job_id" ]] || [[ "$status_attempt_id" != "$attempt_id" ]] || \
           [[ "$status_node" != "$selected_node" ]] || [[ "$status_target_lang" != "$target_language" ]]; then
            echo "status identity mismatch" >&2
            return 1
        fi
        
        # Check status state
        local state
        state=$(echo "$new_status" | jq -r '.status // empty')
        
        if [[ "$state" == "completed" ]]; then
            local response
            response=$(echo "$new_status" | jq -c '.response // {}')
            
            # Validate response
            local response_status response_code
            response_status=$(echo "$response" | jq -r '.status // empty')
            response_code=$(echo "$response" | jq -r '.code // empty')
            
            if [[ "$response_status" != "ok" ]] || [[ -z "$response_code" ]] || [[ ! "$response_code" =~ ^[[:space:]]*[^[:space:]]+[[:space:]]*$ ]]; then
                echo "invalid translation result" >&2
                return 1
            fi
            
            # Update entry
            entry=$(echo "$entry" | jq --argjson response "$response" '.response = $response | .status = "completed"')
            state_json=$(echo "$state_json" | jq --arg key "$key" --argjson entry "$entry" '.auftraege[$key] = $entry')
            save_state "$state_json"
            
            # Log diagnostics
            log_diagnostics "$selected_node" "$response"
            
            # Release
            local released
            released=$(echo "$entry" | jq -r '.released // false')
            if [[ "$released" != "true" ]]; then
                local release_request
                release_request=$(jq -n --arg job_id "$job_id" --arg attempt_id "$attempt_id" \
                    --arg selected_device_id "$selected_device_id" \
                    '{operation: "release", job_id: $job_id, attempt_id: $attempt_id}')
                
                gateway_request "$selected_node" "$release_request" "$selected_device_id" || true
            fi
            
            echo "$response"
            return 0
        fi
        
        if [[ "$state" == "failed" ]] || [[ "$state" == "unknown" ]]; then
            # Update entry
            local failure_reason diagnostics
            failure_reason=$(failure_reason "$new_status")
            diagnostics=$(safe_diagnostics "$new_status")
            
            entry=$(echo "$entry" | jq \
                --arg status "$state" \
                --arg failure_reason "$failure_reason" \
                --argjson diagnostics "$diagnostics" \
                '.status = $status | .failure_reason = $failure_reason | .diagnostics = $diagnostics')
            
            if [[ "$state" == "failed" ]]; then
                entry=$(echo "$entry" | jq --argjson failed_at "$(date +%s)" '.failed_at = $failed_at')
            fi
            
            state_json=$(echo "$state_json" | jq --arg key "$key" --argjson entry "$entry" '.auftraege[$key] = $entry')
            save_state "$state_json"
            
            # Log diagnostics
            log_diagnostics "$selected_node" "$new_status"
            
            # Release if failed
            if [[ "$state" == "failed" ]]; then
                local released
                released=$(echo "$entry" | jq -r '.released // false')
                if [[ "$released" != "true" ]]; then
                    local release_request
                    release_request=$(jq -n --arg job_id "$job_id" --arg attempt_id "$attempt_id" \
                        --arg selected_device_id "$selected_device_id" \
                        '{operation: "release", job_id: $job_id, attempt_id: $attempt_id}')
                    
                    gateway_request "$selected_node" "$release_request" "$selected_device_id" || true
                fi
            fi
            
            echo "worker_$state:$failure_reason" >&2
            return 1
        fi
        
        if [[ "$state" != "running" ]]; then
            echo "attempt is unresolved" >&2
            return 1
        fi
        
        # Check deadline
        local current_time
        current_time=$(date +%s)
        if [[ "$current_time" -ge "$deadline" ]]; then
            echo "attempt is unresolved" >&2
            return 1
        fi
        
        # Sleep and retry
        sleep "$INTERVAL"
        new_status=""
    done
}

# Main entry point
main() {
    # Parse arguments
    local state_file=""
    local job_file=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --state)
                state_file="$2"
                shift 2
                ;;
            --job)
                job_file="$2"
                shift 2
                ;;
            *)
                shift
                ;;
        esac
    done
    
    # Set defaults
    STATE_FILE="${state_file:-/tmp/gateway_state.json}"
    GATEWAY_URL="${OPENCLAW_GATEWAY_URL:-http://localhost:8080}"
    GATEWAY_TOKEN=$(gateway_token)
    
    # Validate URL
    validate_url "$GATEWAY_URL" || exit 1
    
    # Load state
    local state_json
    state_json=$(load_state)
    
    # Load job
    local job_json=""
    if [[ -n "$job_file" ]] && [[ -f "$job_file" ]]; then
        job_json=$(cat "$job_file")
    else
        # Read from stdin if no file provided
        job_json=$(cat)
    fi
    
    # Run transport
    gateway_transport "$state_json" "$job_json"
}

# Export functions for use in subshells
export -f log_diagnostics failure_reason safe_diagnostics gateway_token validate_url gateway_request can_retry_failed save_state load_state release_pending reject gateway_transport

# Run main if executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
