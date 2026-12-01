#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "16ae6d8bb727a37f4446e84fcca352a3c9fa8811df8eadedb76890386854c65c", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "shell"}
# test-skill-contract.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Regression checks for /tiktok_live_mon routing and monitor actions.

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SKILL="$SCRIPT_DIR/../SKILL.md"
readonly DISPATCHER="/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json"
readonly CONTROLLER="/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh"

# Read the skill file content
text=$(cat "$SKILL")
normalized_text=$(echo "$text" | tr -s '[:space:]' ' ')

# Test functions
test_bare_handle_uses_dispatcher_as_first_tool_call() {
    if ! echo "$normalized_text" | grep -q "dispatcher exec must be the first tool call"; then
        echo "FAIL: dispatcher exec must be the first tool call"
        return 1
    fi
    
    if ! echo "$text" | grep -q "$DISPATCHER"; then
        echo "FAIL: DISPATCHER not found in text"
        return 1
    fi
    
    if ! echo "$text" | grep -q "A bare handle never starts a daemon"; then
        echo "FAIL: A bare handle never starts a daemon"
        return 1
    fi
    
    echo "PASS: test_bare_handle_uses_dispatcher_as_first_tool_call"
}

test_slash_command_bypasses_the_model() {
    local expected_list=(
        "command-dispatch: tool"
        "command-tool: tiktok_live_mon_command"
        "command-arg-mode: raw"
    )
    
    for expected in "${expected_list[@]}"; do
        if ! echo "$text" | grep -q "$expected"; then
            echo "FAIL: $expected not found"
            return 1
        fi
    done
    
    echo "PASS: test_slash_command_bypasses_the_model"
}

test_no_preliminary_playwright_or_dependency_probe() {
    local expected_list=(
        "Before this dispatcher call, do not invoke or inspect"
        "\`tiktok-check-profile.js\`"
        "Do not attempt to install or repair browser dependencies"
        "failed preliminary tool call"
    )
    
    for expected in "${expected_list[@]}"; do
        if ! echo "$normalized_text" | grep -q "$expected"; then
            echo "FAIL: $expected not found"
            return 1
        fi
    done
    
    echo "PASS: test_no_preliminary_playwright_or_dependency_probe"
}

test_direct_exec_without_shell_wrapper() {
    local expected_list=(
        "Invoke that executable directly as the exec command"
        "Do not invoke \`bash\`"
        "\`bash -lc\`"
        "wrapper must not be attempted in the first place"
    )
    
    for expected in "${expected_list[@]}"; do
        if ! echo "$normalized_text" | grep -q "$expected"; then
            echo "FAIL: $expected not found"
            return 1
        fi
    done
    
    echo "PASS: test_direct_exec_without_shell_wrapper"
}

test_success_json_wins_over_trailing_diagnostics() {
    local expected_list=(
        "display the final stdout JSON before trailing stderr diagnostics"
        "regardless of its visual position"
        "the tool execution succeeded"
        "Never replace such a result with a generic tool-failure message"
        "\`node_available\`"
    )
    
    for expected in "${expected_list[@]}"; do
        if ! echo "$normalized_text" | grep -q "$expected"; then
            echo "FAIL: $expected not found"
            return 1
        fi
    done
    
    echo "PASS: test_success_json_wins_over_trailing_diagnostics"
}

test_running_dispatcher_is_polled_without_restart() {
    local expected_list=(
        "Start exactly one dispatcher exec per request"
        "do not rerun exec"
        'sessionId: "NAME"'
        "Continue polling that same name until completion"
    )
    
    for expected in "${expected_list[@]}"; do
        if ! echo "$text" | grep -q "$expected"; then
            echo "FAIL: $expected not found"
            return 1
        fi
    done
    
    echo "PASS: test_running_dispatcher_is_polled_without_restart"
}

test_monitor_actions_remain_controller_backed() {
    local actions=("start" "status" "stop")
    
    for action in "${actions[@]}"; do
        if ! echo "$text" | grep -q "$CONTROLLER $action @name"; then
            echo "FAIL: $CONTROLLER $action @name not found"
            return 1
        fi
    done
    
    if ! echo "$text" | grep -q "prevents duplicate active monitors"; then
        echo "FAIL: prevents duplicate active monitors"
        return 1
    fi
    
    if ! echo "$text" | grep -q "Without the current word \`start\`"; then
        echo "FAIL: Without the current word \`start\`"
        return 1
    fi
    
    echo "PASS: test_monitor_actions_remain_controller_backed"
}

test_one_shot_response_contract_covers_all_statuses() {
    local legacy="@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.
VLC/MPV: not available
Method: <method>"
    
    if ! echo "$text" | grep -qF "$legacy"; then
        echo "FAIL: legacy format not found"
        return 1
    fi
    
    local live_text="@<handle> is currently LIVE on TikTok.
Titel: <room.title>"
    
    if ! echo "$text" | grep -qF "$live_text"; then
        echo "FAIL: live text not found"
        return 1
    fi
    
    local expected_list=(
        "Stream-URLs:"
        "<label> (HLS):"
        "<label> (FLV):"
        "exactly one URL and nothing else"
        "No raw URL appears in plain text"
    )
    
    local normalized_split_text=$(echo "$text" | tr -s '[:space:]' ' ')
    
    for expected in "${expected_list[@]}"; do
        if ! echo "$normalized_split_text" | grep -q "$expected"; then
            echo "FAIL: $expected not found"
            return 1
        fi
    done
    
    local statuses=("live" "offline" "restricted" "overloaded" "dependency_missing" "technical_error")
    
    for status in "${statuses[@]}"; do
        if ! echo "$text" | grep -q "$status"; then
            echo "FAIL: $status not found"
            return 1
        fi
    done
    
    echo "PASS: test_one_shot_response_contract_covers_all_statuses"
}

test_invalid_current_input_is_not_taken_from_history() {
    if ! echo "$text" | grep -q "Derive the action, handle, hours, and poll interval only"; then
        echo "FAIL: Derive the action, handle, hours, and poll interval only"
        return 1
    fi
    
    if ! echo "$text" | grep -q "Never take them from"; then
        echo "FAIL: Never take them from"
        return 1
    fi
    
    echo "PASS: test_invalid_current_input_is_not_taken_from_history"
}

# Run all tests
main() {
    test_bare_handle_uses_dispatcher_as_first_tool_call
    test_slash_command_bypasses_the_model
    test_no_preliminary_playwright_or_dependency_probe
    test_direct_exec_without_shell_wrapper
    test_success_json_wins_over_trailing_diagnostics
    test_running_dispatcher_is_polled_without_restart
    test_monitor_actions_remain_controller_backed
    test_one_shot_response_contract_covers_all_statuses
    test_invalid_current_input_is_not_taken_from_history
    echo "All tests passed!"
}

main "$@"
