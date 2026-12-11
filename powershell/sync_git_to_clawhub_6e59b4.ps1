#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "d030773c1f5088a0ec6fbd86fb8e0d52d38e0717cd2de5a17cf9d3348a97d3a7", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "powershell"}
# sync_git_to_clawhub.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

# Sync die aktiven Skill-Repositories zu ClawHub.

$ErrorActionPreference = 'Stop'

# Entspricht sys.path.append(...) und dem Import aus sync_clawhub_git
$moduleDir  = '/home/openclaw/.openclaw/workspace/scripts'
$moduleFile = Join-Path -Path $moduleDir -ChildPath 'sync_clawhub_git.ps1'
if (-not (Test-Path -LiteralPath $moduleFile -PathType Leaf)) {
    throw "Modul nicht gefunden: $moduleFile"
}
. $moduleFile

# Nur aktive Skill-Repositories synchronisieren.
$gitRepos = @(
    'sub-agents-utils'
    'multi-nodes-utils'
)

# Prüfen, ob im git/-Verzeichnis vorhanden
$gitPath = '/home/openclaw/.openclaw/workspace/git'
foreach ($repo in $gitRepos) {
    $repoPath = Join-Path -Path $gitPath -ChildPath $repo
    if (Test-Path -LiteralPath $repoPath) {
        log "Syncing $repo from Git to ClawHub..."
        sync_to_clawhub $repo $false
        log "✅ $repo synced to ClawHub"
    }
}
