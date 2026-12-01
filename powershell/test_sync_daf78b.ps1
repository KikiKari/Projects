#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "9493b8dd95393b67eed2779fa10ae7a0933d7455be50f4dc604724ed0f3f9802", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "powershell"}
# test_sync.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
# auch in: OpenClaw@gateway2:scripts/test_sync.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Test für Sync-Script
#>

$env:PYTHONPATH = "/home/openclaw/.openclaw/workspace/scripts"
Add-Type -Path "/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.py"

# Test: db-maintainer ClawHub → Git (DRY-RUN)
Write-Host "=== TEST: db-maintainer sync (DRY-RUN) ==="
$skill = "db-maintainer"
$result = sync_to_git($skill, $true)
Write-Host "Result: $(if ($result) { 'SUCCESS' } else { 'FAILED' })"
Write-Host ""
Write-Host "=== LOG-Inhalt ==="
Get-Content "/home/openclaw/.openclaw/workspace/logs/sync.log" | Write-Host
