// abstraction-provenance: {"artifact_sha256": "a1c0a90de99621d5d77a5890c1421a2827c946a60881247113d41d6934d8391f", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "fsharp"}
// test-skill-contract.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

namespace TestSkillContract

open System
open System.IO
open System.Text.RegularExpressions
open NUnit.Framework

/// <summary>
/// Regression checks for /tiktok_live_mon routing and monitor actions.
/// </summary>
[<TestFixture>]
type MonitorSkillContractTests() =
    
    let SKILL = Path.Combine(__SOURCE_DIRECTORY__, "..", "SKILL.md") |> Path.GetFullPath
    let DISPATCHER = 
        "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json"
    let CONTROLLER = 
        "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh"

    [<TestFixtureSetUp>]
    member _.SetUpFixture() =
        ()

    [<Test>]
    member _.test_bare_handle_uses_dispatcher_as_first_tool_call() =
        let text = File.ReadAllText(SKILL)
        let normalizedText = Regex.Replace(text, @"\s+", " ")
        
        Assert.IsTrue(normalizedText.Contains("dispatcher exec must be the first tool call"))
        Assert.IsTrue(text.Contains(DISPATCHER))
        Assert.IsTrue(text.Contains("A bare handle never starts a daemon"))

    [<Test>]
    member _.test_slash_command_bypasses_the_model() =
        let text = File.ReadAllText(SKILL)
        let expectedValues = [
            "command-dispatch: tool"
            "command-tool: tiktok_live_mon_command"
            "command-arg-mode: raw"
        ]
        
        for expected in expectedValues do
            Assert.IsTrue(text.Contains(expected), sprintf "Expected text not found: %s" expected)

    [<Test>]
    member _.test_no_preliminary_playwright_or_dependency_probe() =
        let text = File.ReadAllText(SKILL)
        let normalizedText = Regex.Replace(text, @"\s+", " ")
        let expectedValues = [
            "Before this dispatcher call, do not invoke or inspect"
            "`tiktok-check-profile.js`"
            "Do not attempt to install or repair browser dependencies"
            "failed preliminary tool call"
        ]
        
        for expected in expectedValues do
            Assert.IsTrue(normalizedText.Contains(expected), sprintf "Expected text not found: %s" expected)

    [<Test>]
    member _.test_direct_exec_without_shell_wrapper() =
        let text = File.ReadAllText(SKILL)
        let normalizedText = Regex.Replace(text, @"\s+", " ")
        let expectedValues = [
            "Invoke that executable directly as the exec command"
            "Do not invoke `bash`"
            "`bash -lc`"
            "wrapper must not be attempted in the first place"
        ]
        
        for expected in expectedValues do
            Assert.IsTrue(normalizedText.Contains(expected), sprintf "Expected text not found: %s" expected)

    [<Test>]
    member _.test_success_json_wins_over_trailing_diagnostics() =
        let text = File.ReadAllText(SKILL)
        let normalizedText = Regex.Replace(text, @"\s+", " ")
        let expectedValues = [
            "display the final stdout JSON before trailing stderr diagnostics"
            "regardless of its visual position"
            "the tool execution succeeded"
            "Never replace such a result with a generic tool-failure message"
            "`node_available`"
        ]
        
        for expected in expectedValues do
            Assert.IsTrue(normalizedText.Contains(expected), sprintf "Expected text not found: %s" expected)

    [<Test>]
    member _.test_running_dispatcher_is_polled_without_restart() =
        let text = File.ReadAllText(SKILL)
        let expectedValues = [
            "Start exactly one dispatcher exec per request"
            "do not rerun exec"
            @"sessionId: ""NAME"""
            "Continue polling that same name until completion"
        ]
        
        for expected in expectedValues do
            Assert.IsTrue(text.Contains(expected), sprintf "Expected text not found: %s" expected)

    [<Test>]
    member _.test_monitor_actions_remain_controller_backed() =
        let text = File.ReadAllText(SKILL)
        let actions = ["start"; "status"; "stop"]
        
        for action in actions do
            let expected = sprintf "%s %s @name" CONTROLLER action
            Assert.IsTrue(text.Contains(expected), sprintf "Expected text not found: %s" expected)
            
        Assert.IsTrue(text.Contains("prevents duplicate active monitors"))
        Assert.IsTrue(text.Contains("Without the current word `start`"))

    [<Test>]
    member _.test_one_shot_response_contract_covers_all_statuses() =
        let text = File.ReadAllText(SKILL)
        let normalizedText = Regex.Replace(text, @"\s+", " ")
        let legacy = 
            "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>"
            
        Assert.IsTrue(text.Contains(legacy))
        Assert.IsTrue(text.Contains("@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"))
        
        let expectedValues = [
            "Stream-URLs:"
            "<label> (HLS):"
            "<label> (FLV):"
            "exactly one URL and nothing else"
            "No raw URL appears in plain text"
        ]
        
        for expected in expectedValues do
            Assert.IsTrue(normalizedText.Contains(expected), sprintf "Expected text not found: %s" expected)
            
        let statuses = [
            "live"; "offline"; "restricted"; "overloaded"
            "dependency_missing"; "technical_error"
        ]
        
        for status in statuses do
            Assert.IsTrue(text.Contains(status), sprintf "Status not found: %s" status)

    [<Test>]
    member _.test_invalid_current_input_is_not_taken_from_history() =
        let text = File.ReadAllText(SKILL)
        Assert.IsTrue(text.Contains("Derive the action, handle, hours, and poll interval only"))
        Assert.IsTrue(text.Contains("Never take them from"))
