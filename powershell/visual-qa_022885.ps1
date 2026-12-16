#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "3adfa6e8be0be6ca6a44c8cc5fd19e81d67519a9eec664b501f3285edcb811fc", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "powershell"}
# visual-qa.mjs — portiert nach powershell
# Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

<#
Visual-QA-Tool der Sandbox — rendert eine laufende Seite in echten Browsern
bei mehreren Aufloesungen und legt Screenshots ab, damit Claude das Ergebnis
SELBST betrachten kann, bevor es weiterverwendet wird.

Warum echtes Chrome: Der Playwright-Bundle-Chromium hat keine proprietaren
Codecs (H.264/AAC) -> Videos bleiben schwarz. Google Chrome Stable
dekodiert die MP4-Hero-Videos korrekt.

PowerShell hat kein Playwright — stattdessen steuern wir die Browser direkt
ueber das Chrome DevTools Protocol (CDP), das Chrome UND Firefox sprechen.
Dafuer reichen Bordmittel: HttpClient fuer /json, ClientWebSocket fuer die
CDP-Verbindung, ein Headless-Prozess pro Engine. WebKit spricht kein CDP
und wird daher ueber sein Kommandozeilen-Tool abgefragt.

Nutzung:
  xvfb-run -a pwsh scripts/visual-qa.ps1 [URL] [--engines chrome,firefox,webkit]
    [--out <dir>] [--click "<aria-name>"] [--wait <ms>] [--full]

Aufloesungen: Desktop 1920x1080 & 1366x768, Laptop 1440x900,
             Tablet 1024x768, Mobile 390x844 (iPhone-Klasse).
#>
set-strictmode -version latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------- Argumente --
$allArgs = @($args)
$positional = @($allArgs | Where-Object { $_ -notlike '--*' })
function Get-Flag([string]$Name, $Default) {
  $i = [array]::IndexOf($allArgs, "--$Name")
  if ($i -ge 0 -and $i + 1 -lt $allArgs.Count -and $allArgs[$i + 1] -notlike '--*') {
    return $allArgs[$i + 1]
  }
  return $Default
}
function Test-Flag([string]$Name) { $allArgs -contains "--$Name" }

$URL       = if ($positional.Count -gt 0) { $positional[0] } else { 'http://localhost:3000' }
$OUT       = Get-Flag 'out'   '/tmp/visual-qa'
$WAIT      = [int](Get-Flag 'wait' '3500')
$CLICK     = Get-Flag 'click' $null
$FULL      = Test-Flag 'full'
$ENGINES   = @((Get-Flag 'engines' 'chrome') -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })

$RESOLUTIONS = @(
  @{ name = 'desktop-1920'; width = 1920; height = 1080 },
  @{ name = 'desktop-1366'; width = 1366; height = 768  },
  @{ name = 'laptop-1440';  width = 1440; height = 900  },
  @{ name = 'tablet-1024';  width = 1024; height = 768  },
  @{ name = 'mobile-390';   width = 390;  height = 844  }
)

$CH
