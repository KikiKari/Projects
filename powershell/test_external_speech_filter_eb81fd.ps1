#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "b3259da687735c1454c580938839ca03d68af6fa742489c55b2162b9518b160a", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "powershell"}
# test_external_speech_filter.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

function Should-FilterExternalSpeechTrigger {
    param(
        [string]$Text,
        [bool]$Enabled
    )
    return $Enabled -and $Text.TrimStart().StartsWith('.')
}

$enabledValues = @($false, $true)
$textValues = @('.Text', '. Text', '  .Text', "`t`n. Text", 'Normal', 'Ein Satz. Noch einer', '')

$failures = 0
foreach ($enabled in $enabledValues) {
    foreach ($text in $textValues) {
        $name = [ordered]@{ enabled = $enabled; text = $text } | ConvertTo-Json -Compress
        try {
            $expected = $enabled -and $text.TrimStart().StartsWith('.')
            $actual = Should-FilterExternalSpeechTrigger -Text $text -Enabled $enabled
            if ($actual -ne $expected) {
                throw "Expected $expected but got $actual"
            }
            Write-Output "ok - $name"
        } catch {
            Write-Output "not ok - $name"
            Write-Output "  $_"
            $failures++
        }
    }
}

if ($failures -gt 0) {
    exit 1
}
