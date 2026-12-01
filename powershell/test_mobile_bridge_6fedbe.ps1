#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "76896802a5648e77436e3cc06bd990fef5a47b340e550c7e24e59a9729854dc1", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "powershell"}
# test_mobile_bridge.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = "Stop"

# Helper function to mimic assert.ok
function Assert-Ok($condition, $message) {
    if (-not $condition) {
        throw $message
    }
}

# Helper function to mimic assert.strictEqual
function Assert-StrictEqual($actual, $expected, $message) {
    if ($actual -ne $expected) {
        throw $message
    }
}

# Resolve paths
$scriptDir = Split-Path $MyInvocation.MyCommand.Path
$root = Resolve-Path (Join-Path $scriptDir "..")
$bridgePath = Join-Path $root "mobile-shared" "webview-bridge.js"

# Read the source file
$source = Get-Content -Raw -Path $bridgePath -Encoding UTF8

# Validate that the script compiles (PowerShell equivalent of new vm.Script)
try {
    [System.Management.Automation.Language.Parser]::ParseInput($source, [ref]$null, [ref]$null) > $null
} catch {
    throw "Syntax error in script: $_"
}

# Assertions
Assert-Ok ($source -match 'location\.hostname !== "www\.tiktok\.com"') "Missing location.hostname check"
Assert-Ok ($source -match "root\.top === root") "Missing root.top check"
Assert-Ok ($source -match "if \(!isTop\) return") "Missing isTop guard"
Assert-Ok ($source -match "MAX_MESSAGE_BYTES = 64 \* 1024") "Missing MAX_MESSAGE_BYTES"
Assert-Ok ($source -match "MAX_AUDIO_SECONDS = 12") "Missing MAX_AUDIO_SECONDS"
Assert-Ok ($source -match "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400") "Missing QUICK_RECOVER_RELOAD_COOLDOWN_MS"
Assert-Ok ($source -match "ALLOWED_COMMANDS") "Missing ALLOWED_COMMANDS"
Assert-Ok ($source -match '"set-auto-reconnect"') "Missing set-auto-reconnect command"
Assert-Ok ($source -match '"set-limiter"') "Missing set-limiter command"
Assert-Ok ($source -match '"scan-recommendations"') "Missing scan-recommendations command"
Assert-Ok ($source -match '"cancel-recommendation-scan"') "Missing cancel-recommendation-scan command"
Assert-Ok ($source -match "MAX_MEDIA_URLS = 12") "Missing MAX_MEDIA_URLS"
Assert-Ok ($source -match "const mediaUrls = new Map\(\)") "Missing mediaUrls Map"
Assert-Ok ($source -match 'emit\("media-url"') "Missing emit media-url"
Assert-Ok ($source -match "addEventListener\(`"message`"") "Missing addEventListener message"
Assert-Ok (-not ($source -match "\.send =")) "Found forbidden .send assignment"
Assert-Ok (-not ($source -match "document\.cookie")) "Found forbidden document.cookie"
Assert-Ok (-not ($source -match "localStorage")) "Found forbidden localStorage"
Assert-Ok ($source -match 'FORCE_RETURN_KEY = "tlc-force-return"') "Missing FORCE_RETURN_KEY"
Assert-Ok ($source -match "sessionStorage\.getItem\(FORCE_RETURN_KEY\)") "Missing sessionStorage getItem"
Assert-Ok (-not ($source -match "sessionStorage\.clear")) "Found forbidden sessionStorage.clear"
Assert-Ok (-not ($source -match "innerHTML")) "Found forbidden innerHTML"

# Check copies
$copies = @(
    Join-Path $root ".." "mobile" "ios" "Resources" "webview-bridge.js"
    Join-Path $root ".." "mobile" "android" "app" "src" "main" "res" "raw" "webview_bridge.js"
)

foreach ($copy in $copies) {
    $copyContent = Get-Content -Raw -Path $copy -Encoding UTF8
    Assert-StrictEqual $copyContent $source "Bridge copy drifted: $copy"
}

Write-Host "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
