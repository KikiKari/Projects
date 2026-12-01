#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "c50e02738f7c86b91d01b35143824157e743c1897a918ce29e6cc522f4819173", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "tcl"}
# test-skill-contract.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Regression checks for /tiktok_live_mon routing and monitor actions.

package require fileutil

# Define constants
set SKILL [file normalize [file join [file dirname $argv0] ".." "SKILL.md"]]
set DISPATCHER "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json"
set CONTROLLER "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh"

# Read skill file content
set fd [open $SKILL r]
set text [read $fd]
close $fd
set normalized_text [string map {"\n" " " "\t" " "} $text]

# Test procedures
proc test_bare_handle_uses_dispatcher_as_first_tool_call {text normalized_text dispatcher} {
    if {![string match "*dispatcher exec must be the first tool call*" $normalized_text]} {
        error "FAIL: dispatcher exec must be the first tool call not found"
    }
    if {![string match "*$dispatcher*" $text]} {
        error "FAIL: DISPATCHER not found in text"
    }
    if {![string match "*A bare handle never starts a daemon*" $text]} {
        error "FAIL: A bare handle never starts a daemon not found"
    }
    puts "PASS: test_bare_handle_uses_dispatcher_as_first_tool_call"
}

proc test_slash_command_bypasses_the_model {text} {
    foreach expected {
        "command-dispatch: tool"
        "command-tool: tiktok_live_mon_command"
        "command-arg-mode: raw"
    } {
        if {![string match "*$expected*" $text]} {
            error "FAIL: $expected not found"
        }
    }
    puts "PASS: test_slash_command_bypasses_the_model"
}

proc test_no_preliminary_playwright_or_dependency_probe {normalized_text} {
    foreach expected {
        "Before this dispatcher call, do not invoke or inspect"
        "`tiktok-check-profile.js`"
        "Do not attempt to install or repair browser dependencies"
        "failed preliminary tool call"
    } {
        if {![string match "*$expected*" $normalized_text]} {
            error "FAIL: $expected not found"
        }
    }
    puts "PASS: test_no_preliminary_playwright_or_dependency_probe"
}

proc test_direct_exec_without_shell_wrapper {normalized_text} {
    foreach expected {
        "Invoke that executable directly as the exec command"
        "Do not invoke `bash`"
        "`bash -lc`"
        "wrapper must not be attempted in the first place"
    } {
        if {![string match "*$expected*" $normalized_text]} {
            error "FAIL: $expected not found"
        }
    }
    puts "PASS: test_direct_exec_without_shell_wrapper"
}

proc test_success_json_wins_over_trailing_diagnostics {normalized_text} {
    foreach expected {
        "display the final stdout JSON before trailing stderr diagnostics"
        "regardless of its visual position"
        "the tool execution succeeded"
        "Never replace such a result with a generic tool-failure message"
        "`node_available`"
    } {
        if {![string match "*$expected*" $normalized_text]} {
            error "FAIL: $expected not found"
        }
    }
    puts "PASS: test_success_json_wins_over_trailing_diagnostics"
}

proc test_running_dispatcher_is_polled_without_restart {text} {
    foreach expected {
        "Start exactly one dispatcher exec per request"
        "do not rerun exec"
        {sessionId: "NAME"}
        "Continue polling that same name until completion"
    } {
        if {![string match "*$expected*" $text]} {
            error "FAIL: $expected not found"
        }
    }
    puts "PASS: test_running_dispatcher_is_polled_without_restart"
}

proc test_monitor_actions_remain_controller_backed {text controller} {
    foreach action {"start" "status" "stop"} {
        set cmd "$controller $action @name"
        if {![string match "*$cmd*" $text]} {
            error "FAIL: $cmd not found"
        }
    }
    if {![string match "*prevents duplicate active monitors*" $text]} {
        error "FAIL: prevents duplicate active monitors not found"
    }
    if {![string match "*Without the current word `start`*" $text]} {
        error "FAIL: Without the current word `start` not found"
    }
    puts "PASS: test_monitor_actions_remain_controller_backed"
}

proc test_one_shot_response_contract_covers_all_statuses {text} {
    set legacy "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>"
    if {![string match "*$legacy*" $text]} {
        error "FAIL: legacy format not found"
    }
    
    set live "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"
    if {![string match "*$live*" $text]} {
        error "FAIL: live format not found"
    }
    
    # Check normalized text for URL related expectations
    set normalized [string map {"\n" " " "\t" " "} $text]
    foreach expected {
        "Stream-URLs:"
        "<label> (HLS):"
        "<label> (FLV):"
        "exactly one URL and nothing else"
        "No raw URL appears in plain text"
    } {
        if {![string match "*$expected*" $normalized]} {
            error "FAIL: $expected not found"
        }
    }
    
    foreach status {
        "live" "offline" "restricted" "overloaded"
        "dependency_missing" "technical_error"
    } {
        if {![string match "*$status*" $text]} {
            error "FAIL: $status not found"
        }
    }
    puts "PASS: test_one_shot_response_contract_covers_all_statuses"
}

proc test_invalid_current_input_is_not_taken_from_history {text} {
    if {![string match "*Derive the action, handle, hours, and poll interval only*" $text]} {
        error "FAIL: Derive the action... not found"
    }
    if {![string match "*Never take them from*" $text]} {
        error "FAIL: Never take them from not found"
    }
    puts "PASS: test_invalid_current_input_is_not_taken_from_history"
}

# Main execution
if {$argc > 0 && [lindex $argv 0] eq "-v"} {
    # Verbose mode - would show individual test names
}

# Run all tests
test_bare_handle_uses_dispatcher_as_first_tool_call $text $normalized_text $DISPATCHER
test_slash_command_bypasses_the_model $text
test_no_preliminary_playwright_or_dependency_probe $normalized_text
test_direct_exec_without_shell_wrapper $normalized_text
test_success_json_wins_over_trailing_diagnostics $normalized_text
test_running_dispatcher_is_polled_without_restart $text
test_monitor_actions_remain_controller_backed $text $CONTROLLER
test_one_shot_response_contract_covers_all_statuses $text
test_invalid_current_input_is_not_taken_from_history $text

puts "All tests passed!"
