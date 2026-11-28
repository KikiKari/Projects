#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "43f0d4b0923c22f756dfb9e0f1eb73727848cc34ea1261a4eb040552aef142f5", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "powershell"}
# pplx-refresh.sh — portiert nach powershell
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Refresh the codespace Perplexity session from a locally-exported cookie.

.DESCRIPTION
This script refreshes the Perplexity session by injecting cookies into the vault and triggering a reinitialization of the daemon.

.PARAMETER CookieFile
Path to the cookie file. Defaults to ~/pplx-cookies.txt.

.NOTES
Put your local browser's __Secure-next-auth.session-token value (raw), or the whole Cookie header,
or a JSON cookie export, into that file first.

Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
       -> trigger reinit -> verify authenticated.
#>
param(
    [string]$CookieFile = "$HOME/pplx-cookies.txt"
)

$ErrorActionPreference = "Stop"

$HERE = Split-Path $MyInvocation.MyCommand.Path -Parent
$CFG = if ($env:PERPLEXITY_CONFIG_DIR) { $env:PERPLEXITY_CONFIG_DIR } else { "$HOME/.perplexity-mcp" }
$PROFILE_NAME = if ($env:PERPLEXITY_PROFILE) { $env:PERPLEXITY_PROFILE } else { "codespace" }

if (-not (Test-Path $CookieFile -PathType Leaf) -or (Get-Item $CookieFile).Length -eq 0) {
    Write-Host "✗ Cookie file empty/missing: $CookieFile"
    Write-Host "  Export __Secure-next-auth.session-token from your local browser"
    Write-Host "  (DevTools → Application → Cookies → www.perplexity.ai) into that file."
    exit 1
}

# 1. ensure the extension daemon has a usable browser (idempotent)
& "$HERE/pplx-setup.sh"

# 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
$LOCK = "$CFG/daemon.lock"
if (-not (Test-Path $LOCK)) {
    Write-Host "✗ no daemon.lock at $LOCK — is the extension running?"
    exit 1
}

$lockContent = Get-Content $LOCK | ConvertFrom-Json
$PID = $lockContent.pid

# Check if process exists
if (-not (Get-Process -Id $PID -ErrorAction SilentlyContinue)) {
    Write-Host "✗ daemon pid $PID not running"
    exit 1
}

# Read environment variables from process (Windows-specific approach using WMI)
try {
    $process = Get-WmiObject Win32_Process -Filter "ProcessId=$PID"
    $envVars = $process.GetEnvironmentStrings()
    
    $PASS = ""
    foreach ($line in $envVars) {
        if ($line -match "^PERPLEXITY_VAULT_PASSPHRASE=(.*)") {
            $PASS = $matches[1]
            break
        }
    }
} catch {
    Write-Host "✗ Failed to read daemon environment variables"
    exit 1
}

if ([string]::IsNullOrEmpty($PASS)) {
    Write-Host "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env"
    exit 1
}

# 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
$DIST = ""
$npxPaths = Get-ChildItem -Path "$env:LOCALAPPDATA\npm-cache\_npx", "$env:APPDATA\npm-cache\_npx" -Recurse -Directory -ErrorAction SilentlyContinue | Where-Object { $_.FullName -like "*perplexity-user-mcp*" -and $_.Name -eq "dist" }

if ($npxPaths.Count -gt 0) {
    $DIST = $npxPaths[0].FullName
} else {
    # Try to populate npx cache
    try {
        npx -y perplexity-user-mcp --version >$null 2>&1
        $npxPaths = Get-ChildItem -Path "$env:LOCALAPPDATA\npm-cache\_npx", "$env:APPDATA\npm-cache\_npx" -Recurse -Directory -ErrorAction SilentlyContinue | Where-Object { $_.FullName -like "*perplexity-user-mcp*" -and $_.Name -eq "dist" }
        if ($npxPaths.Count -gt 0) {
            $DIST = $npxPaths[0].FullName
        }
    } catch {
        # Ignore errors during npx execution
    }
}

# 4. inject
$env:PERPLEXITY_VAULT_PASSPHRASE = $PASS
$env:PERPLEXITY_CONFIG_DIR = $CFG
$env:PERPLEXITY_PROFILE = $PROFILE_NAME
$env:PPLX_DIST = $DIST
& node "$HERE/pplx-inject.mjs" "$CookieFile"

# Clean up environment variables
Remove-Item Env:\PERPLEXITY_VAULT_PASSPHRASE
Remove-Item Env:\PERPLEXITY_CONFIG_DIR
Remove-Item Env:\PERPLEXITY_PROFILE
Remove-Item Env:\PPLX_DIST

# 5. trigger daemon reinit
$reinitPath = "$CFG/profiles/$PROFILE_NAME/.reinit"
$parentDir = Split-Path $reinitPath -Parent
if (-not (Test-Path $parentDir)) {
    New-Item -ItemType Directory -Path $parentDir >$null
}
[DateTime]::UtcNow.ToUnixTimeSeconds().ToString() > $reinitPath
Write-Host "→ reinit triggered, waiting for daemon..."

# 6. verify
$STAT = "$CFG/profiles/$PROFILE_NAME/daemon-status.json"
for ($i = 1; $i -le 20; $i++) {
    Start-Sleep -Seconds 1.5
    
    $AUTH = ""
    $TIER = ""
    
    if (Test-Path $STAT) {
        try {
            $statusData = Get-Content $STAT | ConvertFrom-Json
            $AUTH = $statusData.authenticated
            $TIER = $statusData.tier
        } catch {
            # Ignore JSON parsing errors
        }
    }
    
    if ($AUTH -eq $true) {
        Write-Host "✅ authenticated — tier: $TIER"
        exit 0
    }
}

Write-Host "⚠️  not authenticated yet. Check: Get-Content -Tail 20 $CFG/daemon.log"
exit 1
