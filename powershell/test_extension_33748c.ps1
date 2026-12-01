#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "845b84ab7f9441a88d44649334ef246894b864de58a2da69b946c44141686a30", "source_sha256": "33748cf0f21a3e30b437a3c37b0ee80afb7d64596a8903cf655efb1cb9f198d0", "target_language": "powershell"}
# test_extension.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_extension.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = "Stop"

function Resolve-PathSafe {
    param([string]$Path)
    if (Test-Path $Path) {
        return Resolve-Path $Path
    }
    return $null
}

function Get-FileHashSafe {
    param([string]$Path, [string]$Algorithm = "SHA256")
    if (Test-Path $Path) {
        return (Get-FileHash -Path $Path -Algorithm $Algorithm).Hash
    }
    return $null
}

function Test-StringContains {
    param([string]$Haystack, [string]$Needle)
    return $Haystack.Contains($Needle)
}

function Test-StringNotContains {
    param([string]$Haystack, [string]$Needle)
    return -not $Haystack.Contains($Needle)
}

# Define paths
$scriptDir = Split-Path $MyInvocation.MyCommand.Path
$root = Join-Path $scriptDir ".."
$extension = Join-Path $root "browser-extension"
$manifestPath = Join-Path $extension "manifest.json"

# Load manifest
$manifest = Get-Content $manifestPath | ConvertFrom-Json

# Helper functions for protobuf-like operations
function Concat-Bytes {
    param([byte[][]]$Chunks)
    $size = ($Chunks | Measure-Object -Property Length -Sum).Sum
    $out = New-Object byte[] $size
    $offset = 0
    foreach ($chunk in $Chunks) {
        [System.Array]::Copy($chunk, 0, $out, $offset, $chunk.Length)
        $offset += $chunk.Length
    }
    return $out
}

function Encode-Varint {
    param([long]$Value)
    $bytes = @()
    $current = $Value
    do {
        $byte = $current -band 0x7F
        $current = $current -shr 7
        if ($current -gt 0) {
            $byte = $byte -bor 0x80
        }
        $bytes += [byte]$byte
    } while ($current -gt 0)
    return $bytes
}

function Bytes-Field {
    param([int]$Number, [object]$Value)
    if ($Value -is [string]) {
        $body = [System.Text.Encoding]::UTF8.GetBytes($Value)
    } else {
        $body = $Value
    }
    $fieldNumber = [long]($Number -shl 3) -bor 2
    return Concat-Bytes @(
        (Encode-Varint $fieldNumber),
        (Encode-Varint $body.Length),
        $body
    )
}

function Int-Field {
    param([int]$Number, [long]$Value)
    $fieldNumber = [long]($Number -shl 3)
    return Concat-Bytes @(
        (Encode-Varint $fieldNumber),
        (Encode-Varint $Value)
    )
}

# Assertions
if ($manifest.manifest_version -ne 3) { throw "Manifest version assertion failed" }
if ($manifest.version -ne "0.8.2") { throw "Version assertion failed" }
if (-not ($manifest.permissions -contains "sidePanel")) { throw "sidePanel permission missing" }
if (-not ($manifest.permissions -contains "webRequest")) { throw "webRequest permission missing" }
if (-not ($manifest.permissions -contains "tabCapture")) { throw "tabCapture permission missing" }
if (-not ($manifest.host_permissions -contains "http://127.0.0.1/*")) { throw "host_permission http://127.0.0.1/* missing" }
if (-not ($manifest.host_permissions -contains "http://localhost/*")) { throw "host_permission http://localhost/* missing" }
if ($manifest.permissions -contains "cookies") { throw "cookies permission should not be present" }
if ($manifest.permissions -contains "webRequestBlocking") { throw "webRequestBlocking permission should not be present" }
if ($manifest.permissions -contains "nativeMessaging") { throw "nativeMessaging permission should not be present" }
if ($manifest.content_scripts[0].js[0] -ne "vendor-mpegts.js") { throw "vendor-mpegts.js not first content script" }

$mpegtsVendorPath = Join-Path $extension "vendor-mpegts.js"
$mpegtsLicensePath = Join-Path $extension "vendor-mpegts.LICENSE.txt"
$mpegtsNoticePath = Join-Path $extension "vendor-mpegts.NOTICE.md"

if (-not (Test-Path $mpegtsVendorPath)) { throw "vendor-mpegts.js missing" }
if (-not (Test-Path $mpegtsLicensePath)) { throw "vendor-mpegts.LICENSE.txt missing" }
if (-not (Test-Path $mpegtsNoticePath)) { throw "vendor-mpegts.NOTICE.md missing" }

$hash = Get-FileHashSafe $mpegtsVendorPath "SHA256"
if ($hash -ne "0786F9AF6780822FF29240259A73B07ED7BC479BC44966E49418DD38213B8064") { 
    throw "vendor-mpegts.js hash mismatch"
}

$mobileBridgePath = Join-Path $root "mobile-shared" "webview-bridge.js"
$mobileBridge = Get-Content $mobileBridgePath -Raw

if (-not (Test-StringContains $mobileBridge 'location.hostname !== "www.tiktok.com"')) { throw "mobile bridge location check missing" }
if (Test-StringContains $mobileBridge "document.cookie") { throw "mobile bridge contains document.cookie" }
if (-not (Test-StringContains $mobileBridge "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")) { throw "QUICK_RECOVER_RELOAD_COOLDOWN_MS missing" }
if (-not (Test-StringContains $mobileBridge '"set-auto-reconnect"')) { throw "set-auto-reconnect missing" }
if (-not (Test-StringContains $mobileBridge '"set-limiter"')) { throw "set-limiter missing" }

# Check all manifest files exist
@(
    $manifest.background.service_worker,
    $manifest.side_panel.default_path
) + ($manifest.content_scripts | ForEach-Object { $_.js }) | ForEach-Object {
    $fullPath = Join-Path $extension $_
    if (-not (Test-Path $fullPath)) { 
        throw "Missing manifest file: $_" 
    }
}

# Check all .js files
$scripts = Get-ChildItem $extension -Filter "*.js" | ForEach-Object { $_.Name }
foreach ($name in $scripts) {
    $sourcePath = Join-Path $extension $name
    $source = Get-Content $sourcePath -Raw
    
    # Skip syntax check for peak-limiter-worklet.js as it's ES module
    if ($name -ne "peak-limiter-worklet.js") {
        try {
            [System.Management.Automation.PSParser]::Tokenize($source, [ref]$null) | Out-Null
        } catch {
            throw "Syntax error in $name"
        }
    }
    
    if (Test-StringContains $source "\beval\s*\(") { throw "$name contains eval()" }
    if (Test-StringContains $source "new\s+Function\s*\(") { throw "$name contains new Function()" }
    if (Test-StringContains $source "\.innerHTML\s*=") { throw "$name assigns innerHTML" }
}

Write-Host "All assertions passed"
