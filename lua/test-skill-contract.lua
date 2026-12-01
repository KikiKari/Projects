#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "232ab0211776300da246b558940ba888c25f100661c1c6137137ec8552bcb912", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "lua"}
-- test-skill-contract.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

--[[Regression checks for /tiktok_live_mon routing and monitor actions.]]

local SKILL = "../SKILL.md"
local DISPATCHER = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json"
local CONTROLLER = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh"

-- Helper function to read file content
local function read_file(filepath)
    local file = io.open(filepath, "r")
    if not file then
        error("Could not open file: " .. filepath)
    end
    local content = file:read("*a")
    file:close()
    return content
end

-- Helper function to normalize text (collapse whitespace)
local function normalize_text(text)
    local normalized = string.gsub(text, "%s+", " ")
    return normalized
end

-- Helper function for substring search
local function contains(text, substring)
    return string.find(text, substring) ~= nil
end

-- Test functions
local function test_bare_handle_uses_dispatcher_as_first_tool_call(text, normalized_text)
    assert(contains(normalized_text, "dispatcher exec must be the first tool call"),
           "Missing: dispatcher exec must be the first tool call")
    assert(contains(text, DISPATCHER), "Missing: DISPATCHER")
    assert(contains(text, "A bare handle never starts a daemon"), "Missing: A bare handle never starts a daemon")
end

local function test_slash_command_bypasses_the_model(text)
    local expected_list = {
        "command-dispatch: tool",
        "command-tool: tiktok_live_mon_command",
        "command-arg-mode: raw"
    }
    for _, expected in ipairs(expected_list) do
        assert(contains(text, expected), "Missing: " .. expected)
    end
end

local function test_no_preliminary_playwright_or_dependency_probe(normalized_text)
    local expected_list = {
        "Before this dispatcher call, do not invoke or inspect",
        "`tiktok-check-profile.js`",
        "Do not attempt to install or repair browser dependencies",
        "failed preliminary tool call"
    }
    for _, expected in ipairs(expected_list) do
        assert(contains(normalized_text, expected), "Missing: " .. expected)
    end
end

local function test_direct_exec_without_shell_wrapper(normalized_text)
    local expected_list = {
        "Invoke that executable directly as the exec command",
        "Do not invoke `bash`",
        "`bash -lc`",
        "wrapper must not be attempted in the first place"
    }
    for _, expected in ipairs(expected_list) do
        assert(contains(normalized_text, expected), "Missing: " .. expected)
    end
end

local function test_success_json_wins_over_trailing_diagnostics(normalized_text)
    local expected_list = {
        "display the final stdout JSON before trailing stderr diagnostics",
        "regardless of its visual position",
        "the tool execution succeeded",
        "Never replace such a result with a generic tool-failure message",
        "`node_available`"
    }
    for _, expected in ipairs(expected_list) do
        assert(contains(normalized_text, expected), "Missing: " .. expected)
    end
end

local function test_running_dispatcher_is_polled_without_restart(text)
    local expected_list = {
        "Start exactly one dispatcher exec per request",
        "do not rerun exec",
        'sessionId: "NAME"',
        "Continue polling that same name until completion"
    }
    for _, expected in ipairs(expected_list) do
        assert(contains(text, expected), "Missing: " .. expected)
    end
end

local function test_monitor_actions_remain_controller_backed(text)
    local actions = {"start", "status", "stop"}
    for _, action in ipairs(actions) do
        local cmd = CONTROLLER .. " " .. action .. " @name"
        assert(contains(text, cmd), "Missing controller action: " .. cmd)
    end
    assert(contains(text, "prevents duplicate active monitors"), "Missing: prevents duplicate active monitors")
    assert(contains(text, "Without the current word `start`"), "Missing: Without the current word `start`")
end

local function test_one_shot_response_contract_covers_all_statuses(text)
    local legacy = "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>"
    assert(contains(text, legacy), "Missing legacy response format")

    local live_format = "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"
    assert(contains(text, live_format), "Missing live response format")

    local expected_list = {
        "Stream-URLs:",
        "<label> (HLS):",
        "<label> (FLV):",
        "exactly one URL and nothing else",
        "No raw URL appears in plain text"
    }
    local normalized = normalize_text(text)
    for _, expected in ipairs(expected_list) do
        assert(contains(normalized, expected), "Missing: " .. expected)
    end

    local statuses = {
        "live", "offline", "restricted", "overloaded",
        "dependency_missing", "technical_error"
    }
    for _, status in ipairs(statuses) do
        assert(contains(text, status), "Missing status: " .. status)
    end
end

local function test_invalid_current_input_is_not_taken_from_history(text)
    assert(contains(text, "Derive the action, handle, hours, and poll interval only"),
           "Missing derivation instruction")
    assert(contains(text, "Never take them from"), "Missing restriction on input source")
end

-- Main execution
local function main()
    local text = read_file(SKILL)
    local normalized_text = normalize_text(text)

    test_bare_handle_uses_dispatcher_as_first_tool_call(text, normalized_text)
    test_slash_command_bypasses_the_model(text)
    test_no_preliminary_playwright_or_dependency_probe(normalized_text)
    test_direct_exec_without_shell_wrapper(normalized_text)
    test_success_json_wins_over_trailing_diagnostics(normalized_text)
    test_running_dispatcher_is_polled_without_restart(text)
    test_monitor_actions_remain_controller_backed(text)
    test_one_shot_response_contract_covers_all_statuses(text)
    test_invalid_current_input_is_not_taken_from_history(text)

    print("All tests passed.")
end

main()
