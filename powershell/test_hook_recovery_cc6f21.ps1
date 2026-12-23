#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "ed52dd7e1d959d5d6ff1d12065668988ec1802b5e5f949f1f53e06c018de459f", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "powershell"}
# test_hook_recovery.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$source = Join-Path $PSScriptRoot 'test_hook_recovery.cjs'
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw "The JavaScript test file was not found: $source"
}

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
    throw 'Node.js is required to load the JavaScript modules under test.'
}

& $node.Source --test $source
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
