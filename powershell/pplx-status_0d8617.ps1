#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "ae7d9748680b5bd0aa61ad15c17d9180d39f8512bc14f3f5969c3d08c4cd92df", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "powershell"}
# pplx-status.sh — portiert nach powershell
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Quick status of the codespace Perplexity daemon session.
$ErrorActionPreference = 'Stop'
$CFG = if ($env:PERPLEXITY_CONFIG_DIR) { $env:PERPLEXITY_CONFIG_DIR } else { Join-Path $HOME '.perplexity-mcp' }
$PROFILE_NAME = if ($env:PERPLEXITY_PROFILE) { $env:PERPLEXITY_PROFILE } else { 'codespace' }
$STAT = Join-Path $CFG 'profiles' $PROFILE_NAME 'daemon-status.json'
if (Test-Path $STAT) {
    Get-Content $STAT | ConvertFrom-Json | ConvertTo-Json -Depth 10
} else {
    Write-Output "no daemon-status.json at $STAT"
}
Write-Output "--- recent auth lines ---"
$LOG_FILE = Join-Path $CFG 'daemon.log'
if (Test-Path $LOG_FILE) {
    Select-String -Path $LOG_FILE -Pattern 'Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in' -CaseSensitive:$false | 
    ForEach-Object { $_.Line } | 
    Select-Object -Last 6
}
