#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "de34e6a17cfa391e2f0f47a3eaf15d983a89195f1286f387b23f3b1177c5b62e", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "powershell"}
# test_background_runtime.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$testFile = Join-Path $PSScriptRoot 'test_background_runtime.cjs'

if (-not (Test-Path -LiteralPath $testFile -PathType Leaf)) {
    [Console]::Error.WriteLine("Required JavaScript test file not found: $testFile")
    exit 1
}

& node --test $testFile
exit $LASTEXITCODE
