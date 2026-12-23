#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "a4eb32a2ede13e4637be011913d6a9692438d0f34a6f8252a32ad899daa5ee10", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "powershell"}
# test_extension.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = "Stop"

$node = Get-Command node -ErrorAction SilentlyContinue
if ($null -eq $node) {
    [Console]::Error.WriteLine("Node.js ist erforderlich, um die JavaScript-Erweiterungstests auszuführen.")
    exit 127
}

$testFile = Join-Path $PSScriptRoot "test_extension.cjs"
if (-not (Test-Path -LiteralPath $testFile -PathType Leaf)) {
    [Console]::Error.WriteLine("Testdatei nicht gefunden: $testFile")
    exit 1
}

& $node.Source $testFile
exit $LASTEXITCODE
