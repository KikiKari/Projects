#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "a6e732cd70f5874528421200bc45771d383c6000bfa9cbfc07643565e6c7470e", "source_sha256": "7ee7b573118ad79ca69569a7ea234fa1b27ce1a18c816d9bf50fb1cdeda216a8", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7.sh — portiert nach powershell
# Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7.sh
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "db9922cc68d14338f52e5ba50f4289092a8977ff3577fef092dfa8490aee5821", "source_sha256": "17943b1129689aec97a27d250a66b4d259c3a58e19a42b4a99a945ecc9ee53a1", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7.lua — portiert nach shell
# Quelle: lua, Projects@abstractions:lua/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7.lua
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "d699bd554e9b235e917f2e813ab74479cb2ae7c6d79897b9c90f6a21c0bf8c68", "source_sha256": "873cc7dc56dcfa969bb2181d5a759237cabeafcb6a86ef945b5e226a90c8d8ab", "target_language": "bash"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b.sh — portiert nach bash
# Quelle: lua, Projects@abstractions:lua/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7.lua
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

# Prüfe Aufrufparameter
if ($args.Count -ne 1) {
    $scriptName = if ($PSCommandPath) { $PSCommandPath } else { 'script' }
    [Console]::Error.WriteLine("Aufruf: $scriptName <Ausgabedatei>")
    exit 1
}

$outputPath = $args[0]

# HTML-Inhalt
$html
