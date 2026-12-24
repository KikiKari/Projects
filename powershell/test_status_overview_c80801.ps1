#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "6a5a80ba5edc688a91dc4cbe5a37ec82fad862574b1c004201dce00b2f2636e8", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "powershell"}
# test_status_overview.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

$testFile = Join-Path $PSScriptRoot 'test_status_overview.cjs'
if (-not (Test-Path -LiteralPath $testFile -PathType Leaf)) {
    [Console]::Error.WriteLine("Die Node.js-Testdatei wurde nicht gefunden: $testFile")
    exit 1
}

$node = Get-Command node -ErrorAction SilentlyContinue
if ($null -eq $node) {
    [Console]::Error.WriteLine('Node.js wurde nicht gefunden.')
    exit 1
}

& $node.Source --test $testFile
exit $LASTEXITCODE
