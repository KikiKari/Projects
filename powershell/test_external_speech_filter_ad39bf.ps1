#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "dfa92844db4db36eb4bbf80bc31bf8a57ae43cf865a4bc52d5b90d7cb0abcc55", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "powershell"}
# test_external_speech_filter.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

. (Join-Path $PSScriptRoot '../browser-extension/content-core.ps1')

$script:TestCount = 0
$script:FailureCount = 0

function Assert-Equal {
    param(
        [object]$Actual,
        [object]$Expected
    )

    if (-not [object]::Equals($Actual, $Expected)) {
        throw "Expected '$Expected', got '$Actual'."
    }
}

function Invoke-Test {
    param(
        [string]$Name,
        [scriptblock]$Body
    )

    $script:TestCount++
    try {
        & $Body
        Write-Host "ok $script:TestCount - $Name"
    }
    catch {
        $script:FailureCount++
        Write-Host "not ok $script:TestCount - $Name"
        Write-Host $_
    }
}

foreach ($enabled in @($false, $true)) {
    foreach ($text in @('.Text', '. Text', '  .Text', "`t`n. Text", 'Normal', 'Ein Satz. Noch einer', '')) {
        $name = ConvertTo-Json -InputObject ([ordered]@{ enabled = $enabled; text = $text }) -Compress
        Invoke-Test -Name $name -Body {
            $expected = $enabled -and $text.TrimStart().StartsWith('.', [System.StringComparison]::Ordinal)
            Assert-Equal -Actual (shouldFilterExternalSpeechTrigger $text $enabled) -Expected $expected
        }
    }
}

Invoke-Test -Name '0PE-187: individual literal prefixes, commas and semicolons are not separators' -Body {
    foreach ($enabled in @($false, $true)) {
        foreach ($text in @('.Hallo', ',Hallo', '- Hallo', '  , Hallo')) {
            Assert-Equal -Actual (shouldFilterExternalSpeechTrigger $text $enabled '.,-') -Expected $enabled
        }

        foreach ($text in @('Hallo, zusammen.', 'Normal-Text', 'Hallo', '.')) {
            Assert-Equal -Actual (shouldFilterExternalSpeechTrigger $text $enabled ',-') -Expected $false
        }

        Assert-Equal -Actual (shouldFilterExternalSpeechTrigger ';Hallo' $enabled ';') -Expected $enabled
        Assert-Equal -Actual (shouldFilterExternalSpeechTrigger '[Hallo' $enabled '[') -Expected $enabled
        Assert-Equal -Actual (shouldFilterExternalSpeechTrigger 'Hallo' $enabled '[') -Expected $false
    }
}

Invoke-Test -Name '0PE-187: five Unicode scalar triggers, paste sanitization and explicit empty selection' -Body {
    Assert-Equal -Actual (normalizeExternalSpeechTriggerCharacters) -Expected '.'
    Assert-Equal -Actual (normalizeExternalSpeechTriggerCharacters '') -Expected ''
    Assert-Equal -Actual (normalizeExternalSpeechTriggerCharacters '.,-;:!') -Expected '.,-;:'
    Assert-Equal -Actual (normalizeExternalSpeechTriggerCharacters ' a1 "''.,- ') -Expected '.,-'
    Assert-Equal -Actual (normalizeExternalSpeechTriggerCharacters '😀😁😂😃😄😅') -Expected '😀😁😂😃😄'
    Assert-Equal -Actual (shouldFilterExternalSpeechTrigger '😀Hallo' $true '😀') -Expected $true
    Assert-Equal -Actual (shouldFilterExternalSpeechTrigger '.Hallo' $true '') -Expected $false
    Assert-Equal -Actual (shouldFilterExternalSpeechTrigger '.Hallo' $true ',') -Expected $false
}

Write-Host "1..$script:TestCount"
if ($script:FailureCount -gt 0) {
    exit 1
}
