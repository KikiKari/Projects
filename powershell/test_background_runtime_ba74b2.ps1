#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "9ad3732e41375b0145cb3e9ff730523723cc2ab16a531deab33817fd2da60662", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "powershell"}
# test_background_runtime.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

# Execute the original Node.js test suite, which exercises the real JavaScript
# service worker and browser-extension modules using an in-memory Chrome API.
$testFile = Join-Path $PSScriptRoot 'test_background_runtime.cjs'

if (-not (Test-Path -LiteralPath $testFile -PathType Leaf)) {
    [Console]::Error.WriteLine("Required Node.js test file not found: $testFile")
    exit 1
}

$node = Get-Command node -ErrorAction SilentlyContinue
if ($null -eq $node) {
    [Console]::Error.WriteLine('Node.js is required to execute this test suite.')
    exit 1
}

& $node.Source --test $testFile
exit $LASTEXITCODE
