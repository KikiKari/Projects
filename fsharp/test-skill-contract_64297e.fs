// abstraction-provenance: {"artifact_sha256": "4f0565775ba05c39ff3319989df553fd4c0a3ef3b6289be0ac99ddcd82520b9e", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "fsharp"}
// test-skill-contract.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

module SkillContractTests

open System
open System.IO
open NUnit.Framework

let SKILL = Path.Combine(__SOURCE_DIRECTORY__, "..", "SKILL.md")
let CANONICAL_COMMAND = 
    "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json"
let NODE_COMMAND = CANONICAL_COMMAND

[<TestFixture>]
type SkillContractTests() =
    let mutable text = ""
    let mutable normalizedText = ""

    [<OneTimeSetUp>]
    member this.SetUpFixture() =
        text <- File.ReadAllText(SKILL, Text.Encoding.UTF8)
        normalizedText <- text.Split([|' '; '\t'; '\n'; '\r'|], StringSplitOptions.RemoveEmptyEntries) |> String.concat " "

    [<Test>]
    member this.TestDispatcherIsTheDocumentedFirstAction() =
        Assert.That(text, Does.Contain("Make the existing dispatcher the first action"))
        Assert.That(normalizedText, Does.Contain("first tool call of the request"))
        Assert.AreEqual(2, text.Split(CANONICAL_COMMAND).Length - 1)

    [<Test>]
    member this.TestSlashCommandBypassesTheModel() =
        let expected = [
            "command-dispatch: tool"
            "command-tool: tiktok_live_command"
            "command-arg-mode: raw"
        ]
        for item in expected do
            Assert.That(text, Does.Contain(item), sprintf "Expected text to contain: %s" item)

    [<Test>]
    member this.TestNoPreliminaryPlaywrightOrDependencyProbe() =
        let expected = [
            "Before this dispatcher call, do not invoke or inspect"
            "`tiktok-check-profile.js`"
            "Do not attempt to install or repair browser dependencies"
            "failed preliminary tool call"
        ]
        for item in expected do
            Assert.That(normalizedText, Does.Contain(item), sprintf "Expected normalized text to contain: %s" item)

    [<Test>]
    member this.TestDirectExecWithoutShellWrapper() =
        let expected = [
            "Invoke that executable directly as the exec command"
            "Do not invoke `bash`"
            "`bash -lc`"
            "wrapper must not be attempted in the first place"
        ]
        for item in expected do
            Assert.That(normalizedText, Does.Contain(item), sprintf "Expected normalized text to contain: %s" item)

    [<Test>]
    member this.TestSuccessJsonWinsOverTrailingDiagnostics() =
        let expected = [
            "display the final stdout JSON before trailing stderr diagnostics"
            "regardless of its visual position"
            "the tool execution succeeded"
            "Never replace such a result with a generic tool-failure message"
            "`node_available`"
        ]
        for item in expected do
            Assert.That(normalizedText, Does.Contain(item), sprintf "Expected normalized text to contain: %s" item)

    [<Test>]
    member this.TestAutoHostAndBoundedNodeFallback() =
        let expected = [
            "tools.exec.host=auto"
            "omit both the `host` and `node` fields"
            "retry exactly once"
            "least-loaded connected paired node"
            "host=node"
            NODE_COMMAND
            "Never replace it with"
        ]
        for item in expected do
            Assert.That(text, Does.Contain(item), sprintf "Expected text to contain: %s" item)
        
        Assert.That(normalizedText, Does.Contain("`technical_error`, `dependency_missing`, or `overloaded`"))
        Assert.That(text, Does.Not.Contain("host=gateway"))
        Assert.That(text, Does.Contain("Never start a second node retry"))
        Assert.That(text, Does.Contain("never\nchange the global exec host"))
        Assert.That(text, Does.Contain("runtime block occurs before the Node allowlist"))
        Assert.AreEqual(2, text.Split(CANONICAL_COMMAND).Length - 1)

    [<Test>]
    member this.TestPublicContractCoversLegacyAndRichFormats() =
        let legacy = 
            "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>"
        Assert.That(text, Does.Contain(legacy))
        Assert.That(text, Does.Contain("@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"))
        
        let expected = [
            "Stream-URLs:"
            "<label> (HLS):"
            "<label> (FLV):"
            "Live seit: <HH:MM UTC> (<Xh Ym>)"
            "exactly one URL and nothing else"
            "degrades to the legacy three lines including the `VLC/MPV:` URL"
            "No raw URL appears in plain text"
        ]
        for item in expected do
            Assert.That(normalizedText, Does.Contain(item), sprintf "Expected normalized text to contain: %s" item)

    [<Test>]
    member this.TestExistingCapabilitiesArePreserved() =
        let capabilities = [
            "Node"; "browser"; "file"; "directory"; "configuration"
            "dependency"; "diagnostic tools remain available"
        ]
        for capability in capabilities do
            Assert.That(text, Does.Contain(capability), sprintf "Expected text to contain capability: %s" capability)

    [<Test>]
    member this.TestNoResponseFlagIsDocumented() =
        Assert.That(text, Does.Not.Contain("--response"))

    [<Test>]
    member this.TestAtomicOutputAndSynchronizedAudio() =
        let expected = [
            "send it atomically"
            "Preserve every returned URL byte-for-byte"
            "channel voice output set to `always`"
            "Do not invoke the `tts` tool"
            "do not emit `[[tts:text]]` wrappers"
            "visible text remains the authoritative source"
        ]
        for item in expected do
            Assert.That(normalizedText, Does.Contain(item), sprintf "Expected normalized text to contain: %s" item)

[<EntryPoint>]
let main argv =
    exit 0
