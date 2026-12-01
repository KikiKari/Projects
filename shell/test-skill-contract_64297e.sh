#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "d3dfba5b7ae38a4df6ac97d1c5ec62952e550af7d2c3710986c4499d3a345715", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "shell"}
# test-skill-contract.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Regression checks for the documented /tiktok_live normal flow.

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SKILL="$SCRIPT_DIR/../SKILL.md"
readonly CANONICAL_COMMAND="/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json"
readonly NODE_COMMAND="$CANONICAL_COMMAND"

# Helper function to check if text contains substring
text_contains() {
    local haystack="$1"
    local needle="$2"
    [[ "$haystack" == *"$needle"* ]]
}

# Helper function to count occurrences of substring
count_occurrences() {
    local haystack="$1"
    local needle="$2"
    echo "${haystack}" | grep -oF "${needle}" | wc -l
}

# Read skill file content
text=$(cat "$SKILL")
normalized_text=$(echo "$text" | tr -s '[:space:]' ' ')

# Test dispatcher is the documented first action
test_dispatcher_is_the_documented_first_action() {
    if ! text_contains "$text" "Make the existing dispatcher the first action"; then
        echo "FAIL: 'Make the existing dispatcher the first action' not found in text"
        return 1
    fi
    
    if ! text_contains "$normalized_text" "first tool call of the request"; then
        echo "FAIL: 'first tool call of the request' not found in normalized text"
        return 1
    fi
    
    local count
    count=$(count_occurrences "$text" "$CANONICAL_COMMAND")
    if [[ $count -ne 2 ]]; then
        echo "FAIL: Expected 2 occurrences of CANONICAL_COMMAND, got $count"
        return 1
    fi
}

# Test slash command bypasses the model
test_slash_command_bypasses_the_model() {
    local expected_values=(
        "command-dispatch: tool"
        "command-tool: tiktok_live_command"
        "command-arg-mode: raw"
    )
    
    for expected in "${expected_values[@]}"; do
        if ! text_contains "$text" "$expected"; then
            echo "FAIL: '$expected' not found in text"
            return 1
        fi
    done
}

# Test no preliminary playwright or dependency probe
test_no_preliminary_playwright_or_dependency_probe() {
    local expected_values=(
        "Before this dispatcher call, do not invoke or inspect"
        "\`tiktok-check-profile.js\`"
        "Do not attempt to install or repair browser dependencies"
        "failed preliminary tool call"
    )
    
    for expected in "${expected_values[@]}"; do
        if ! text_contains "$normalized_text" "$expected"; then
            echo "FAIL: '$expected' not found in normalized text"
            return 1
        fi
    done
}

# Test direct exec without shell wrapper
test_direct_exec_without_shell_wrapper() {
    local expected_values=(
        "Invoke that executable directly as the exec command"
        "Do not invoke \`bash\`"
        "\`bash -lc\`"
        "wrapper must not be attempted in the first place"
    )
    
    for expected in "${expected_values[@]}"; do
        if ! text_contains "$normalized_text" "$expected"; then
            echo "FAIL: '$expected' not found in normalized text"
            return 1
        fi
    done
}

# Test success json wins over trailing diagnostics
test_success_json_wins_over_trailing_diagnostics() {
    local expected_values=(
        "display the final stdout JSON before trailing stderr diagnostics"
        "regardless of its visual position"
        "the tool execution succeeded"
        "Never replace such a result with a generic tool-failure message"
        "\`node_available\`"
    )
    
    for expected in "${expected_values[@]}"; do
        if ! text_contains "$normalized_text" "$expected"; then
            echo "FAIL: '$expected' not found in normalized text"
            return 1
        fi
    done
}

# Test auto host and bounded node fallback
test_auto_host_and_bounded_node_fallback() {
    local expected_values=(
        "tools.exec.host=auto"
        "omit both the \`host\` and \`node\` fields"
        "retry exactly once"
        "least-loaded connected paired node"
        "host=node"
        "$NODE_COMMAND"
        "Never replace it with"
    )
    
    for expected in "${expected_values[@]}"; do
        if ! text_contains "$text" "$expected"; then
            echo "FAIL: '$expected' not found in text"
            return 1
        fi
    done
    
    if ! text_contains "$normalized_text" "\`technical_error\`, \`dependency_missing\`, or \`overloaded\`"; then
        echo "FAIL: Error types not found in normalized text"
        return 1
    fi
    
    if text_contains "$text" "host=gateway"; then
        echo "FAIL: Found 'host=gateway' in text when it should not exist"
        return 1
    fi
    
    if ! text_contains "$text" "Never start a second node retry"; then
        echo "FAIL: 'Never start a second node retry' not found in text"
        return 1
    fi
    
    if ! text_contains "$text" "never\nchange the global exec host"; then
        echo "FAIL: 'never change the global exec host' not found in text"
        return 1
    fi
    
    if ! text_contains "$text" "runtime block occurs before the Node allowlist"; then
        echo "FAIL: Runtime block statement not found in text"
        return 1
    fi
    
    local count
    count=$(count_occurrences "$text" "$CANONICAL_COMMAND")
    if [[ $count -ne 2 ]]; then
        echo "FAIL: Expected 2 occurrences of CANONICAL_COMMAND, got $count"
        return 1
    fi
}

# Test public contract covers legacy and rich formats
test_public_contract_covers_legacy_and_rich_formats() {
    local legacy="@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.
VLC/MPV: not available
Method: <validated method>"
    
    if ! text_contains "$text" "$legacy"; then
        echo "FAIL: Legacy format not found in text"
        return 1
    fi
    
    local live_format="@<handle> is currently LIVE on TikTok.
Titel: <room.title>"
    
    if ! text_contains "$text" "$live_format"; then
        echo "FAIL: Live format not found in text"
        return 1
    fi
    
    local expected_values=(
        "Stream-URLs:"
        "<label> (HLS):"
        "<label> (FLV):"
        "Live seit: <HH:MM UTC> (<Xh Ym>)"
        "exactly one URL and nothing else"
        "degrades to the legacy three lines including the \`VLC/MPV:\` URL"
        "No raw URL appears in plain text"
    )
    
    for expected in "${expected_values[@]}"; do
        if ! text_contains "$normalized_text" "$expected"; then
            echo "FAIL: '$expected' not found in normalized text"
            return 1
        fi
    done
}

# Test existing capabilities are preserved
test_existing_capabilities_are_preserved() {
    local capabilities=(
        "Node" "browser" "file" "directory" "configuration"
        "dependency" "diagnostic tools remain available"
    )
    
    for capability in "${capabilities[@]}"; do
        if ! text_contains "$text" "$capability"; then
            echo "FAIL: Capability '$capability' not found in text"
            return 1
        fi
    done
}

# Test no response flag is documented
test_no_response_flag_is_documented() {
    if text_contains "$text" "--response"; then
        echo "FAIL: Found '--response' flag in text when it should not exist"
        return 1
    fi
}

# Test atomic output and synchronized audio
test_atomic_output_and_synchronized_audio() {
    local expected_values=(
        "send it atomically"
        "Preserve every returned URL byte-for-byte"
        "channel voice output set to \`always\`"
        "Do not invoke the \`tts\` tool"
        "do not emit \`[[tts:text]]\` wrappers"
        "visible text remains the authoritative source"
    )
    
    for expected in "${expected_values[@]}"; do
        if ! text_contains "$normalized_text" "$expected"; then
            echo "FAIL: '$expected' not found in normalized text"
            return 1
        fi
    done
}

# Run all tests
run_tests() {
    local tests=(
        test_dispatcher_is_the_documented_first_action
        test_slash_command_bypasses_the_model
        test_no_preliminary_playwright_or_dependency_probe
        test_direct_exec_without_shell_wrapper
        test_success_json_wins_over_trailing_diagnostics
        test_auto_host_and_bounded_node_fallback
        test_public_contract_covers_legacy_and_rich_formats
        test_existing_capabilities_are_preserved
        test_no_response_flag_is_documented
        test_atomic_output_and_synchronized_audio
    )
    
    local failed=0
    for test_func in "${tests[@]}"; do
        echo "Running $test_func..."
        if ! "$test_func"; then
            echo "FAILED: $test_func"
            ((failed++))
        else
            echo "PASSED: $test_func"
        fi
        echo ""
    done
    
    if [[ $failed -gt 0 ]]; then
        echo "$failed test(s) failed"
        exit 1
    else
        echo "All tests passed"
    fi
}

# Main execution
run_tests
