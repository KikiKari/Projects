#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "0b1d0c8ce5d9e57503a077035ceae29197c0a2aae203a4fb3199fc65264b0814", "source_sha256": "c46a458cc9e1022b130a67b867b90b80af403cadde65b4fe937e465291d13218", "target_language": "powershell"}
# test_hook_recovery.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_hook_recovery.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_hook_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

$testFile = Join-Path $PSScriptRoot 'test_hook_recovery.cjs'
if (-not (Test-Path -LiteralPath $testFile -PathType Leaf)) {
    throw "Required JavaScript test file not found: $testFile"
}

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
    throw 'Node.js is required to load and test the JavaScript modules under test.'
}

& $node.Source --test $testFile
exit $LASTEXITCODE
