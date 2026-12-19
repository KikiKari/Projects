#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "26c342164a340145c34f8fa5499c25883e89d541447f6e7423152fd4258ce2d1", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "powershell"}
# test_mobile_bridge.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw "Assertion failed: $Message"
    }
}

function Assert-Equal {
    param($Expected, $Actual, [string]$Message)
    if (-not [string]::Equals([string]$Expected, [string]$Actual, [System.StringComparison]::Ordinal)) {
        throw "Assertion failed: $Message`nExpected: $Expected`nActual: $Actual"
    }
}

function Read-Utf8NoBomStrip {
    param([string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    return [System.Text.Encoding]::UTF8.GetString($bytes)
}

$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$bridgePath = [System.IO.Path]::Combine($root, 'mobile-shared', 'webview-bridge.js')
$source = Read-Utf8NoBomStrip $bridgePath

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
    throw "node is required for JavaScript syntax validation"
}
$nodeOutput = & node --check $bridgePath 2>&1
if ($LASTEXITCODE -ne 0) {
    throw "JavaScript syntax error in $bridgePath`n$nodeOutput"
}

Assert-True ($source.Contains('location.hostname !== "www.tiktok.com"')) 'location.hostname !== "www.tiktok.com"'
Assert-True ($source.Contains('root.top === root')) 'root.top === root'
Assert-True ($source.Contains('if (!isTop) return')) 'if (!isTop) return'
Assert-True ($source.Contains('MAX_MESSAGE_BYTES = 64 * 1024')) 'MAX_MESSAGE_BYTES = 64 * 1024'
Assert-True ($source.Contains('MAX_AUDIO_SECONDS = 12')) 'MAX_AUDIO_SECONDS = 12'
Assert-True ($source.Contains('QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400')) 'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400'
Assert-True ($source.Contains('ALLOWED_COMMANDS')) 'ALLOWED_COMMANDS'
Assert-True ($source.Contains('"set-auto-reconnect"')) '"set-auto-reconnect"'
Assert-True ($source.Contains('"set-limiter"')) '"set-limiter"'
Assert-True ($source.Contains('"scan-recommendations"')) '"scan-recommendations"'
Assert-True ($source.Contains('"cancel-recommendation-scan"')) '"cancel-recommendation-scan"'
Assert-True ($source.Contains('MAX_MEDIA_URLS = 12')) 'MAX_MEDIA_URLS = 12'
Assert-True ($source.Contains('const mediaUrls = new Map()')) 'const mediaUrls = new Map()'
Assert-True ($source.Contains('emit("media-url"')) 'emit("media-url"'
Assert-True ($source.Contains('addEventListener("message"')) 'addEventListener("message"'
Assert-True (-not $source.Contains('.send =')) '.send ='
Assert-True (-not $source.Contains('document.cookie')) 'document.cookie'
Assert-True (-not $source.Contains('localStorage')) 'localStorage'
Assert-True ($source.Contains('FORCE_RETURN_KEY = "tlc-force-return"')) 'FORCE_RETURN_KEY = "tlc-force-return"'
Assert-True ($source.Contains('sessionStorage.getItem(FORCE_RETURN_KEY)')) 'sessionStorage.getItem(FORCE_RETURN_KEY)'
Assert-True (-not $source.Contains('sessionStorage.clear')) 'sessionStorage.clear'
Assert-True (-not $source.Contains('innerHTML')) 'innerHTML'

$iosRoot = if ($env:TLC_IOS_ROOT) { $env:TLC_IOS_ROOT } else { Join-Path $root '..' }
$androidRoot = if ($env:TLC_ANDROID_ROOT) { $env:TLC_ANDROID_ROOT } else { Join-Path $root '..' }

$copies = @(
    [System.IO.Path]::Combine($iosRoot, 'mobile', 'ios', 'Resources', 'webview-bridge.js'),
    [System.IO.Path]::Combine($androidRoot, 'mobile', 'android', 'app', 'src', 'main', 'res', 'raw', 'webview_bridge.js')
)

foreach ($copy in $copies) {
    $copySource = Read-Utf8NoBomStrip $copy
    Assert-Equal $source $copySource "Bridge copy drifted: $copy"
}

Write-Output "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
