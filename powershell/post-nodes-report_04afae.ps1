#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f9796ee882481e1a35cee80132210a45de01e0a8d9fb8876cbfb544c019d5c1f", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "powershell"}
# post-nodes-report.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Pfade
$DASHBOARD_PATH = Join-Path $PSScriptRoot "../dashboards/nodes-overview.md"
$REPORT_LOG = Join-Path $PSScriptRoot "../logs/nodes-report.log"

# Farbcodes
$C = @{
  green = "`e[32m"
  yellow = "`e[33m"
  red = "`e[31m"
  reset = "`e[0m"
}

function Post-Report {
  $content = $null
  try {
    $content = Get-Content -Path $DASHBOARD_PATH -Raw -Encoding UTF8
  } catch {
    Write-Error "$($C.red)❌ Fehler beim Lesen der Dashboard-Datei:$($C.reset) $($_.Exception.Message)"
    return
  }

  # Nachricht über OpenClaw senden
  $escapedContent = ($content -replace '"', '\"' -replace '\$', '`$' -replace '`n', "\n")
  $messageCmd = "openclaw message send --target=main --message `"$escapedContent`""
  
  try {
    Invoke-Expression $messageCmd | Out-Null
    Write-Host "$($C.green)✅ Report erfolgreich im 'main'-Channel gepostet.$($C.reset)"
    Add-Content -Path $REPORT_LOG -Value "[$(Get-Date -Format o)] Report posted."
  } catch {
    Write-Error "$($C.red)❌ Fehler beim Senden der Nachricht:$($C.reset) $($_.Exception.Message)"
    Add-Content -Path $REPORT_LOG -Value "[$(Get-Date -Format o)] Failed to post: $($_.Exception.Message)"
  }
}

# Hauptausführung
Write-Host "$($C.yellow)📤 Sende Nodes-Übersicht in 'main'...$($C.reset)"
Post-Report
