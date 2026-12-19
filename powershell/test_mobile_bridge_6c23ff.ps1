#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "43334cb7453dc45c357e54f2e78dc535b0132b39d30765982338bf420ac2a3ce", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "powershell"}
# test_mobile_bridge.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-SourceContains {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Haystack,
        [Parameter(Mandatory)][string]$Needle
    )
    if (-not $Haystack.Contains($Needle)) {
        throw "Assertion failed: expected bridge source to contain '$Needle'"
    }
}

function Assert-SourceNotContains {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Haystack,
        [Parameter(Mandatory)][string]$Needle
    )
    if ($Haystack.Contains($Needle)) {
        throw "Assertion failed: expected bridge source not to contain '$Needle'"
    }
}

$root = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($PSScriptRoot, '..'))
$bridgePath = [System.IO.Path]::Combine($root, 'mobile-shared', 'webview-bridge.js')
$source = Get-Content -LiteralPath $bridgePath -Raw
if ($null -eq $source) { $source = '' }

# Syntaxpruefung: PowerShell besitzt keinen JavaScript-Parser, daher wird der
# JavaScript-Interpreter verwendet, sofern er vorhanden ist.
$nodeCommand = Get-Command -Name node -CommandType Application -ErrorAction SilentlyContinue
if ($null -ne $nodeCommand) {
    & $nodeCommand.Source --check $bridgePath
    if ($LASTEXITCODE -ne 0) {
        throw "Syntax error in bridge source: $bridgePath"
    }
}

Assert-SourceContains $source 'location.hostname !== "www.tiktok.com"'
Assert-SourceContains $source 'root.top === root'
Assert-SourceContains $source 'if (!isTop) return'
Assert-SourceContains $source 'MAX_MESSAGE_BYTES = 64 * 1024'
Assert-SourceContains $source 'MAX_AUDIO_SECONDS = 12'
Assert-SourceContains $source 'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400'
Assert-SourceContains $source 'ALLOWED_COMMANDS'
Assert-SourceContains $source '"set-auto-reconnect"'
Assert-SourceContains $source '"set-limiter"'
Assert-SourceContains $source '"scan-recommendations"'
Assert-SourceContains $source '"cancel-recommendation-scan"'
Assert-SourceContains $source 'MAX_MEDIA_URLS = 12'
Assert-SourceContains $source 'const mediaUrls = new Map()'
Assert-SourceContains $source 'emit("media-url"'
Assert-SourceContains $source 'addEventListener("message"'
Assert-SourceNotContains $source '.send ='
Assert-SourceNotContains $source 'document.cookie'
Assert-SourceNotContains $source 'localStorage'
Assert-SourceContains $source 'FORCE_RETURN_KEY = "tlc-force-return"'
Assert-SourceContains $source 'sessionStorage.getItem(FORCE_RETURN_KEY)'
Assert-SourceNotContains $source 'sessionStorage.clear'
Assert-SourceNotContains $source 'innerHTML'

$copies = [System.Collections.Generic.List[string]]::new()
$copies.Add([System.IO.Path]::GetFullPath(
    [System.IO.Path]::Combine($root, '..', 'mobile', 'ios', 'Resources', 'webview-bridge.js')))

if (-not [string]::IsNullOrEmpty($env:TLC_ANDROID_ROOT)) {
    $copies.Add([System.IO.Path]::GetFullPath(
        [System.IO.Path]::Combine($env:TLC_ANDROID_ROOT, 'mobile', 'android', 'app', 'src', 'main', 'res', 'raw', 'webview_bridge.js')))
}

foreach ($copy in $copies) {
    $copySource = Get-Content -LiteralPath $copy -Raw
    if ($null -eq $copySource) { $copySource = '' }
    if ($copySource -cne $source) {
        throw "Bridge copy drifted: $copy"
    }
}

Write-Output 'PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards'
