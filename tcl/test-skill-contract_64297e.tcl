#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "30968586e89cb51e36e5e2e62b9613bf076fab2a98be4ffb6da8e3521fd298ce", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "tcl"}
# test-skill-contract.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Regression checks for the documented /tiktok_live normal flow.

package require fileutil

set SKILL [file normalize [file dirname [file dirname [info script]]]/SKILL.md]
set CANONICAL_COMMAND "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json"
set NODE_COMMAND $CANONICAL_COMMAND

proc read_file {filename} {
    set fh [open $filename r]
    set content [read $fh]
    close $fh
    return $content
}

proc normalize_text {text} {
    # Normalize whitespace like Python's " ".join(text.split())
    set words {}
    foreach word [split $text " \n\t\r"] {
        if {$word ne ""} {
            lappend words $word
        }
    }
    return [join $words " "]
}

proc assert_in {test_name expected actual} {
    if {[string first $expected $actual] == -1} {
        error "$test_name: Expected '$expected' not found in text"
    }
}

proc assert_not_in {test_name unexpected actual} {
    if {[string first $unexpected $actual] != -1} {
        error "$test_name: Unexpected '$unexpected' found in text"
    }
}

proc assert_equal {test_name expected actual} {
    if {$expected != $actual} {
        error "$test_name: Expected '$expected', got '$actual'"
    }
}

proc run_test {test_name test_proc} {
    if [catch {$test_proc} error] {
        puts "FAIL: $test_name - $error"
        exit 1
    } else {
        puts "PASS: $test_name"
    }
}

proc test_dispatcher_is_the_documented_first_action {} {
    global text normalized_text CANONICAL_COMMAND
    assert_in "test_dispatcher_is_the_documented_first_action" "Make the existing dispatcher the first action" $text
    assert_in "test_dispatcher_is_the_documented_first_action" "first tool call of the request" $normalized_text
    assert_equal "test_dispatcher_is_the_documented_first_action" [regexp -all $CANONICAL_COMMAND $text] 2
}

proc test_slash_command_bypasses_the_model {} {
    global text
    set expected_list [list \
        "command-dispatch: tool" \
        "command-tool: tiktok_live_command" \
        "command-arg-mode: raw"]
    
    foreach expected $expected_list {
        if {[string first $expected $text] == -1} {
            error "Expected '$expected' not found in text"
        }
    }
}

proc test_no_preliminary_playwright_or_dependency_probe {} {
    global normalized_text
    set expected_list [list \
        "Before this dispatcher call, do not invoke or inspect" \
        "`tiktok-check-profile.js`" \
        "Do not attempt to install or repair browser dependencies" \
        "failed preliminary tool call"]
    
    foreach expected $expected_list {
        if {[string first $expected $normalized_text] == -1} {
            error "Expected '$expected' not found in normalized text"
        }
    }
}

proc test_direct_exec_without_shell_wrapper {} {
    global normalized_text
    set expected_list [list \
        "Invoke that executable directly as the exec command" \
        "Do not invoke `bash`" \
        "`bash -lc`" \
        "wrapper must not be attempted in the first place"]
    
    foreach expected $expected_list {
        if {[string first $expected $normalized_text] == -1} {
            error "Expected '$expected' not found in normalized text"
        }
    }
}

proc test_success_json_wins_over_trailing_diagnostics {} {
    global normalized_text
    set expected_list [list \
        "display the final stdout JSON before trailing stderr diagnostics" \
        "regardless of its visual position" \
        "the tool execution succeeded" \
        "Never replace such a result with a generic tool-failure message" \
        "`node_available`"]
    
    foreach expected $expected_list {
        if {[string first $expected $normalized_text] == -1} {
            error "Expected '$expected' not found in normalized text"
        }
    }
}

proc test_auto_host_and_bounded_node_fallback {} {
    global text normalized_text CANONICAL_COMMAND
    set expected_list [list \
        "tools.exec.host=auto" \
        "omit both the `host` and `node` fields" \
        "retry exactly once" \
        "least-loaded connected paired node" \
        "host=node" \
        $CANONICAL_COMMAND \
        "Never replace it with"]
    
    foreach expected $expected_list {
        if {[string first $expected $text] == -1} {
            error "Expected '$expected' not found in text"
        }
    }
    
    assert_in "test_auto_host_and_bounded_node_fallback" "`technical_error`, `dependency_missing`, or `overloaded`" $normalized_text
    assert_not_in "test_auto_host_and_bounded_node_fallback" "host=gateway" $text
    assert_in "test_auto_host_and_bounded_node_fallback" "Never start a second node retry" $text
    assert_in "test_auto_host_and_bounded_node_fallback" "never\nchange the global exec host" $text
    assert_in "test_auto_host_and_bounded_node_fallback" "runtime block occurs before the Node allowlist" $text
    assert_equal "test_auto_host_and_bounded_node_fallback" [regexp -all $CANONICAL_COMMAND $text] 2
}

proc test_public_contract_covers_legacy_and_rich_formats {} {
    global text normalized_text
    set legacy "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>"
    assert_in "test_public_contract_covers_legacy_and_rich_formats" $legacy $text
    assert_in "test_public_contract_covers_legacy_and_rich_formats" "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>" $text
    
    set expected_list [list \
        "Stream-URLs:" \
        "<label> (HLS):" \
        "<label> (FLV):" \
        "Live seit: <HH:MM UTC> (<Xh Ym>)" \
        "exactly one URL and nothing else" \
        "degrades to the legacy three lines including the `VLC/MPV:` URL" \
        "No raw URL appears in plain text"]
    
    foreach expected $expected_list {
        if {[string first $expected $normalized_text] == -1} {
            error "Expected '$expected' not found in normalized text"
        }
    }
}

proc test_existing_capabilities_are_preserved {} {
    global text
    set capabilities [list "Node" "browser" "file" "directory" "configuration" "dependency" "diagnostic tools remain available"]
    
    foreach capability $capabilities {
        if {[string first $capability $text] == -1} {
            error "Capability '$capability' not found in text"
        }
    }
}

proc test_no_response_flag_is_documented {} {
    global text
    assert_not_in "test_no_response_flag_is_documented" "--response" $text
}

proc test_atomic_output_and_synchronized_audio {} {
    global normalized_text
    set expected_list [list \
        "send it atomically" \
        "Preserve every returned URL byte-for-byte" \
        "channel voice output set to `always`" \
        "Do not invoke the `tts` tool" \
        "do not emit `[[tts:text]]` wrappers" \
        "visible text remains the authoritative source"]
    
    foreach expected $expected_list {
        if {[string first $expected $normalized_text] == -1} {
            error "Expected '$expected' not found in normalized text"
        }
    }
}

# Main execution
set text [read_file $SKILL]
set normalized_text [normalize_text $text]

# Run all tests
run_test "test_dispatcher_is_the_documented_first_action" test_dispatcher_is_the_documented_first_action
run_test "test_slash_command_bypasses_the_model" test_slash_command_bypasses_the_model
run_test "test_no_preliminary_playwright_or_dependency_probe" test_no_preliminary_playwright_or_dependency_probe
run_test "test_direct_exec_without_shell_wrapper" test_direct_exec_without_shell_wrapper
run_test "test_success_json_wins_over_trailing_diagnostics" test_success_json_wins_over_trailing_diagnostics
run_test "test_auto_host_and_bounded_node_fallback" test_auto_host_and_bounded_node_fallback
run_test "test_public_contract_covers_legacy_and_rich_formats" test_public_contract_covers_legacy_and_rich_formats
run_test "test_existing_capabilities_are_preserved" test_existing_capabilities_are_preserved
run_test "test_no_response_flag_is_documented" test_no_response_flag_is_documented
run_test "test_atomic_output_and_synchronized_audio" test_atomic_output_and_synchronized_audio

puts "All tests passed!"
