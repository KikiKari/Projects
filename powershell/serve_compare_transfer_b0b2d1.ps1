#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "262f4987756185f2e6809a27a5ea2be45905e97ff1ad678ca5bc9cd618cfe6d3", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "powershell"}
# serve_compare_transfer.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare"
$TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
$HOST_IP = "89.58.15.220"
$PORT = "80"
$SELF_PATH = (Resolve-Path -LiteralPath $PSCommandPath).Path

$FILES = @(
    Get-ChildItem -LiteralPath $COMPARE_DIR -File |
        Where-Object { $_.FullName -cne $SELF_PATH } |
        Sort-Object -Property Name -CaseSensitive
)

if ($FILES.Count -eq 0) {
    Write-Output "Keine Dateien in $COMPARE_DIR gefunden."
    exit 1
}

Write-Output ""
Write-Output "Bereitgestellte Dateien aus ${COMPARE_DIR}:"
foreach ($src in $FILES) {
    Write-Output "- $($src.Name)"
}

Write-Output ""
Write-Output "Copy/Paste auf anderem Gateway (Download nach ${TRANSFER_DIR}):"
foreach ($src in $FILES) {
    $file = $src.Name
    Write-Output "curl -fL --retry 3 --connect-timeout 10 -o ${TRANSFER_DIR}/${file} http://${HOST_IP}:${PORT}/${file}"
}

Write-Output ""
Write-Output "Server auf Port ${PORT} aktiv. Beenden mit STRG+C."
Write-Output ""

Set-Location -LiteralPath $COMPARE_DIR
& python3 -m http.server $PORT --bind 0.0.0.0
exit $LASTEXITCODE
