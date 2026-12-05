#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "d5d48c42bf68d4952b08dac6b44b45d716ab38aa53342a7646f6166c927bead5", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "powershell"}
# tiktok-common.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

#Requires -Version 7.0

# Reuse the basic skill's normalization, load, selector, URL, and result
# contract so both extractors classify identical inputs consistently.
$commonPath = Join-Path -Path $PSScriptRoot -ChildPath '../../tiktok-live/scripts/tiktok-common.ps1'

if (-not (Test-Path -LiteralPath $commonPath -PathType Leaf)) {
    throw "Cannot find module '$commonPath'"
}

# Dot-Sourcing stellt die Funktionen und Variablen der gemeinsamen Datei im
# aufrufenden Gültigkeitsbereich bereit - entspricht dem Re-Export des Moduls.
. $commonPath
