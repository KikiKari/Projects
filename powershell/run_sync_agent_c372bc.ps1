#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "a2b39460dcdecdfcee111b3c0c68479266fe9702228c8f02155fb6746a64997c", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "powershell"}
# run_sync_agent.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Sandbox-Wrapper für sync_agent.py: mappt hartcodierte Host-Pfade auf /workspace.
#>

# Füge Pfade zum Python-Suchpfad hinzu
$env:PYTHONPATH = "/workspace/scripts:/workspace/skills/clawhub-git-sync-agent/scripts;$env:PYTHONPATH"

# Setze Umgebungsvariablen für das Skript
$env:CLAWHUB_DIR = "/workspace/skills"
$env:GIT_DIR = "/workspace/git/skills"
$env:STATE_FILE = "/workspace/db/sync_state.json"

# Führe das Python-Skript aus
python3 -c @"
import sys
sys.path.insert(0, '/workspace/scripts')
sys.path.insert(0, '/workspace/skills/clawhub-git-sync-agent/scripts')
import sync_agent
sync_agent.CLAWHUB_DIR = '/workspace/skills'
sync_agent.GIT_DIR = '/workspace/git/skills'
sync_agent.STATE_FILE = '/workspace/db/sync_state.json'
sync_agent.main()
"@
