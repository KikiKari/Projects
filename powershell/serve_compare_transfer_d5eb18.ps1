#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "9da79c7b1c6397cc01318d4e41bbd7b527f57f433efeb79f0f3b0c3f3ac611df", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "powershell"}
# serve_compare_transfer.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$CompareDir = "/home/openclaw/.openclaw/workspace/vscode/compare"
$TransferDir = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
$HostIp = "152.53.145.65"
$Port = "80"
$SelfPath = (Get-Item -LiteralPath $PSCommandPath).FullName

$Files = [System.IO.FileInfo[]]@(Get-ChildItem -LiteralPath $CompareDir -File |
    Where-Object { $_.FullName -ne $SelfPath })

$comparison = [System.Comparison[System.IO.FileInfo]]{
    param([System.IO.FileInfo]$a, [System.IO.FileInfo]$b)
    [string]::CompareOrdinal($a.Name, $b.Name)
}
[Array]::Sort($Files, $comparison)

if ($Files.Count -eq 0) {
    Write-Host "Keine Dateien in $CompareDir gefunden."
    exit 1
}

Write-Host ""
Write-Host "Bereitgestellte Dateien aus ${CompareDir}:"
foreach ($src in $Files) {
    Write-Host "- $($src.Name)"
}

Write-Host ""
Write-Host "Copy/Paste auf anderem Gateway (Download nach ${TransferDir}):"
foreach ($src in $Files) {
    $file = $src.Name
    Write-Host "curl -fL --retry 3 --connect-timeout 10 -o ${TransferDir}/${file} http://${HostIp}:${Port}/${file}"
}

Write-Host ""
Write-Host "Server auf Port ${Port} aktiv. Beenden mit STRG+C."
Write-Host ""

Set-Location -LiteralPath $CompareDir
& python3 -m http.server $Port --bind 0.0.0.0
exit $LASTEXITCODE
