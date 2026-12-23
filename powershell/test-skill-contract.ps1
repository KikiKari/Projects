#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f8dac6133fe12932305fbcc7db77c8c820259907bc2bb5170b6d655be0829019", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "powershell"}
# test-skill-contract.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$skillPath = Join-Path $repositoryRoot 'SKILL.md'

$script:Text = [System.IO.File]::ReadAllText($skillPath, [System.Text.Encoding]::UTF8)
$script:Text = $script:Text.Replace("`r`n", "`n").Replace("`r", "`n")
$script:NormalizedText = [regex]::Replace($script:Text.Trim(), '\s+', ' ')

$script:CanonicalCommand = (
    '/home/openclaw/.openclaw/workspace/tiktok-monitor/' +
    'tiktok_dispatch.py url @handle --quality auto --json'
)
$script:NodeCommand = $script:CanonicalCommand

function Assert-Contains {
    param(
        [Parameter(Mandatory)][string]$Needle,
        [Parameter(Mandatory)][string]$Haystack
    )

    if (-not $Haystack.Contains($Needle)) {
        throw "Expected text to contain: $Needle"
    }
}

function Assert-NotContains {
    param(
        [Parameter(Mandatory)][string]$Needle,
        [Parameter(Mandatory)][string]$Haystack
    )

    if ($Haystack.Contains($Needle)) {
        throw "Expected text not to contain: $Needle"
    }
}

function Get-OrdinalCount {
    param(
        [Parameter(Mandatory)][string]$Haystack,
        [Parameter(Mandatory)][string]$Needle
    )

    $count = 0
    $start = 0

    while (($index = $Haystack.IndexOf($Needle, $start, [System.StringComparison]::Ordinal)) -ge 0) {
        $count++
        $start = $index + $Needle.Length
    }

    return $count
}

function Assert-CountEqual {
    param(
        [Parameter(Mandatory)][string]$Needle,
        [Parameter(Mandatory)][string]$Haystack,
        [Parameter(Mandatory)][int]$Expected
    )

    $actual = Get-OrdinalCount -Haystack $Haystack -Needle $Needle
    if ($actual -ne $Expected) {
        throw "Expected '$Needle' to occur $Expected times, but found $actual."
    }
}

function Test-DispatcherIsTheDocumentedFirstAction {
    Assert-Contains 'Make the existing dispatcher the first action' $script:Text
    Assert-Contains 'first tool call of the request' $script:NormalizedText
    Assert-CountEqual $script:CanonicalCommand $script:Text 2
}

function Test-SlashCommandBypassesTheModel {
    foreach ($expected in @(
        'command-dispatch: tool',
        'command-tool: tiktok_live_command',
        'command-arg-mode: raw'
    )) {
        Assert-Contains $expected $script:Text
    }
}

function Test-NoPreliminaryPlaywrightOrDependencyProbe {
    foreach ($expected in @(
        'Before this dispatcher call, do not invoke or inspect',
        '`tiktok-check-profile.js`',
        'Do not attempt to install or repair browser dependencies',
        'failed preliminary tool call'
    )) {
        Assert-Contains $expected $script:NormalizedText
    }
}

function Test-DirectExecWithoutShellWrapper {
    foreach ($expected in @(
        'Invoke that executable directly as the exec command',
        'Do not invoke `bash`',
        '`bash -lc`',
        'wrapper must not be attempted in the first place'
    )) {
        Assert-Contains $expected $script:NormalizedText
    }
}

function Test-SuccessJsonWinsOverTrailingDiagnostics {
    foreach ($expected in @(
        'display the final stdout JSON before trailing stderr diagnostics',
        'regardless of its visual position',
        'the tool execution succeeded',
        'Never replace such a result with a generic tool-failure message',
        '`node_available`'
    )) {
        Assert-Contains $expected $script:NormalizedText
    }
}

function Test-AutoHostAndBoundedNodeFallback {
    foreach ($expected in @(
        'tools.exec.host=auto',
        'omit both the `host` and `node` fields',
        'retry exactly once',
        'least-loaded connected paired node',
        'host=node',
        $script:NodeCommand,
        'Never replace it with'
    )) {
        Assert-Contains $expected $script:Text
    }

    Assert-Contains '`technical_error`, `dependency_missing`, or `overloaded`' $script:NormalizedText
    Assert-NotContains 'host=gateway' $script:Text
    Assert-Contains 'Never start a second node retry' $script:Text
    Assert-Contains "never`nchange the global exec host" $script:Text
    Assert-Contains 'runtime block occurs before the Node allowlist' $script:Text
    Assert-CountEqual $script:CanonicalCommand $script:Text 2
}

function Test-PublicContractCoversLegacyAndRichFormats {
    $legacy = (
        '@<handle> is currently ' +
        '<OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.' +
        "`nVLC/MPV: not available" +
        "`nMethod: <validated method>"
    )

    Assert-Contains $legacy $script:Text
    Assert-Contains (
        "@<handle> is currently LIVE on TikTok.`nTitel: <room.title>"
    ) $script:Text

    foreach ($expected in @(
        'Stream-URLs:',
        '<label> (HLS):',
        '<label> (FLV):',
        'Live seit: <HH:MM UTC> (<Xh Ym>)',
        'exactly one URL and nothing else',
        'degrades to the legacy three lines including the `VLC/MPV:` URL',
        'No raw URL appears in plain text'
    )) {
        Assert-Contains $expected $script:NormalizedText
    }
}

function Test-ExistingCapabilitiesArePreserved {
    foreach ($capability in @(
        'Node',
        'browser',
        'file',
        'directory',
        'configuration',
        'dependency',
        'diagnostic tools remain available'
    )) {
        Assert-Contains $capability $script:Text
    }
}

function Test-NoResponseFlagIsDocumented {
    Assert-NotContains '--response' $script:Text
}

function Test-AtomicOutputAndSynchronizedAudio {
    foreach ($expected in @(
        'send it atomically',
        'Preserve every returned URL byte-for-byte',
        'channel voice output set to `always`',
        'Do not invoke the `tts` tool',
        'do not emit `[[tts:text]]` wrappers',
        'visible text remains the authoritative source'
    )) {
        Assert-Contains $expected $script:NormalizedText
    }
}

$tests = @(
    @{ Name = 'test_dispatcher_is_the_documented_first_action'; Run = { Test-DispatcherIsTheDocumentedFirstAction } },
    @{ Name = 'test_slash_command_bypasses_the_model'; Run = { Test-SlashCommandBypassesTheModel } },
    @{ Name = 'test_no_preliminary_playwright_or_dependency_probe'; Run = { Test-NoPreliminaryPlaywrightOrDependencyProbe } },
    @{ Name = 'test_direct_exec_without_shell_wrapper'; Run = { Test-DirectExecWithoutShellWrapper } },
    @{ Name = 'test_success_json_wins_over_trailing_diagnostics'; Run = { Test-SuccessJsonWinsOverTrailingDiagnostics } },
    @{ Name = 'test_auto_host_and_bounded_node_fallback'; Run = { Test-AutoHostAndBoundedNodeFallback } },
    @{ Name = 'test_public_contract_covers_legacy_and_rich_formats'; Run = { Test-PublicContractCoversLegacyAndRichFormats } },
    @{ Name = 'test_existing_capabilities_are_preserved'; Run = { Test-ExistingCapabilitiesArePreserved } },
    @{ Name = 'test_no_response_flag_is_documented'; Run = { Test-NoResponseFlagIsDocumented } },
    @{ Name = 'test_atomic_output_and_synchronized_audio'; Run = { Test-AtomicOutputAndSynchronizedAudio } }
)

$stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
$failures = [System.Collections.Generic.List[string]]::new()

foreach ($test in $tests) {
    try {
        $runTest = $test.Run
        & $runTest
        Write-Host '.' -NoNewline
    }
    catch {
        Write-Host 'F' -NoNewline
        $failures.Add("$($test.Name): $($_.Exception.Message)")
    }
}

$stopwatch.Stop()
Write-Host
Write-Host ("Ran {0} tests in {1:F3}s" -f $tests.Count, $stopwatch.Elapsed.TotalSeconds)

if ($failures.Count -gt 0) {
    Write-Host
    foreach ($failure in $failures) {
        Write-Host "FAIL: $failure"
    }
    exit 1
}

Write-Host 'OK'
exit 0
