#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "603c697aa1cc03e65ed7b0d2ce781043e659d1e379269c37b0f4165e932c759b", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "powershell"}
# ABSTRACTIONS_MANAGER.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Skill-Einstieg fuer den kanonischen Abstractions Manager.

$KanonischerManager = "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py"

# Entspricht `if __name__ == "__main__":` - nicht ausfuehren, wenn dot-sourced.
if ($MyInvocation.InvocationName -ne '.') {
    if (-not (Test-Path -LiteralPath $KanonischerManager -PathType Leaf)) {
        [Console]::Error.WriteLine("Kanonischer Abstractions Manager fehlt: $KanonischerManager")
        exit 1
    }

    $python = Get-Command python3 -ErrorAction SilentlyContinue
    if (-not $python) {
        $python = Get-Command python -ErrorAction SilentlyContinue
    }
    if (-not $python) {
        [Console]::Error.WriteLine("Python-Interpreter nicht gefunden.")
        exit 1
    }

    & $python.Source $KanonischerManager
    exit $LASTEXITCODE
}
