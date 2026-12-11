#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "c0f38ba579fc28a63f194a2670e7dfdb86c810b34d356cbcf6cd15013671b934", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "powershell"}
# sync_agent_run.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
# auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

<#
ClawHub ↔ Git Sync Agent - Produktionslauf
#>

$ErrorActionPreference = 'Stop'

# Pfade (Entsprechung der Python-Konstanten)
$script:CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills'
$script:GIT_DIR     = '/home/openclaw/.openclaw/workspace/git/skills'

# ---------------------------------------------------------------------------
# Ersatz fuer das Modul sync_clawhub_git (fehlende Bibliothek -> Bordmittel)
# ---------------------------------------------------------------------------
