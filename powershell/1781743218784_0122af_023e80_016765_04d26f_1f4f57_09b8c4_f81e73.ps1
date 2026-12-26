#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "bbfbbe8f0237799eb3e15075c4aa56e66945a74d829255f4541160812795e4be", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach powershell
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "28b98883e1275d35775796672eb1dc95598c0a48398938be1bad0fb72ddbf0f3", "source_sha256": "09b8c4b36653bd9cbd54096e84a608727ce2f121637ebdbcb984b8c0744318ac", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_1f4f57.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_1f4f57.js
# Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if ($args.Count -ne 1) {
    Write-Host "Aufruf: $PSCommandPath <Ausgabedatei>" -ForegroundColor Red
    exit 1
}

$outputPath = $args[0]

# HTML-Inhalt aus den eingebetteten Datenzeilen lesen
$sourceText = Get-Content -Path $PSCommandPath -Raw -Encoding UTF8

$htmlLines = @()
$inHtml = $false

foreach ($line in $sourceText -split "`n") {
    if ($line -eq "#|__END_HTML__") {
        break
    }
    if ($inHtml) {
        $htmlLines += $line.Substring(2)
    } elseif ($line -match "^#\|<!DOCTYPE html>") {
        $inHtml = $true
        $htmlLines += $line.Substring(2)
    }
}

$htmlContent = $htmlLines -join "`n"

# Versuche, die HTML-Datei zu schreiben
try {
    Set-Content -Path $outputPath -Value $htmlContent -Encoding UTF8 -NoNewline
} catch {
    Write-Host "Fehler beim Schreiben der Datei $outputPath" -ForegroundColor Red
    exit 1
}
