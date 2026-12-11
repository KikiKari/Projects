#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "d13f0752fc11f4aefa6e07b512e7ac65673d719959961710919b04e15f551f7c", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "powershell"}
# sync_git_to_clawhub.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Sync die 4 Git-Repos zu ClawHub
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Log-Funktion (entspricht log aus sync_clawhub_git)
function log {
    param([string]$Message)
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Write-Host "[$timestamp] $Message"
}

# Sync-Funktion (entspricht sync_to_clawhub aus sync_clawhub_git)
function sync_to_clawhub {
    param(
        [Parameter(Mandatory = $true)][string]$Repo,
        [bool]$DryRun = $false
    )
    $gitPath = '/home/openclaw/.openclaw/workspace/git'
    $clawhubPath = '/home/openclaw/.openclaw/workspace/clawhub'
    $source = Join-Path $gitPath $Repo
    $destination = Join-Path $clawhubPath $Repo

    if ($DryRun) {
        log "Dry-Run: Würde $source nach $destination synchronisieren"
        return
    }

    if (-not (Test-Path -LiteralPath $clawhubPath)) {
        New-Item -ItemType Directory -Path $clawhubPath -Force | Out-Null
    }

    # Synchronisiere Verzeichnis (überschreibe vorhandene Dateien)
    if (Test-Path -LiteralPath $destination) {
        Remove-Item -LiteralPath $destination -Recurse -Force
    }
    Copy-Item -LiteralPath $source -Destination $destination -Recurse -Force
}

# Die 4 Git-Repos die zu ClawHub müssen
$gitRepos = @(
    'abstractions-utils',
    'sub-agents-utils',
    'multi-nodes-utils',
    'Abstraktionen'
)

# Check if in git/
$gitPath = '/home/openclaw/.openclaw/workspace/git'
foreach ($repo in $gitRepos) {
    $repoPath = Join-Path $gitPath $repo
    if (Test-Path -LiteralPath $repoPath) {
        log "Syncing $repo from Git to ClawHub..."
        # Rename für sync function
        if ($repo -eq 'Abstraktionen') {
            continue  # Skip - ist kein Skill
        }
        sync_to_clawhub -Repo $repo -DryRun $false
        log "✅ $repo synced to ClawHub"
    }
}
