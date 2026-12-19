#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "792b2664cd1c3e020977537696e8aa2f26a499d28fe3960ba3220b8978d68b70", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "powershell"}
# tiktok-get-stream.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    TikTok Stream URL Extractor
.DESCRIPTION
    Führt zuerst den profilgebundenen Status-Checker aus.
    Nur bei bestätigtem Live-Status werden FLV-Netzwerk-URLs erfasst.
    Offline wird keine Stream-URL ausgegeben.
.PARAMETER Username
    Der TikTok-Benutzername (ohne @-Präfix)
.EXAMPLE
    .\tiktok-get-stream.ps1 -Username "exampleuser"
#>

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Username
)

# Hilfsfunktionen
function Write-JsonError {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Object
    )
    Write-Host ($Object | ConvertTo-Json -Depth 10) -ForegroundColor Red
}

function Write-JsonOutput {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Object
    )
    Write-Host ($Object | ConvertTo-Json -Depth 10)
}

function Get-LoadAverage {
    # PowerShell 7.0+ auf Linux/macOS: [System.Environment]::GetLoadAverage()
    # Auf Windows gibt es keine direkte Entsprechung, daher 0 zurückgeben
    if ($IsWindows) {
        return 0
    }
    try {
        $loadAvg = [System.Environment]::GetLoadAverage()
        return $loadAvg[0]
    } catch {
        return 0
    }
}

function Reject-BusyNode {
    $limit = $env:TIKTOK_MAX_LOAD_PER_CPU
    if ([string]::IsNullOrEmpty($limit) -or -not [double]::TryParse($limit, [ref]([double]::New()))) {
        return
    }
    $limit = [double]$limit
    if ($limit -le 0) { return }

    $cpuCount = [System.Environment]::ProcessorCount
    $normalizedLoad = (Get-LoadAverage) / $cpuCount
    if ($normalizedLoad -gt $limit) {
        Write-JsonError @{
            error = "NODE_BUSY"
            normalizedLoad = [math]::Round($normalizedLoad, 2)
            limit = $limit
        }
        exit 75
    }
}

# Prüfung auf leeren oder ungültigen Username
$Username = $Username -replace '^@+', ''
if ([string]::IsNullOrWhiteSpace($Username)) {
    Write-JsonError @{
        error = "Username must not be empty"
    }
    exit 1
}

# Prüfung der Systemlast
Reject-BusyNode

# Hilfsfunktion zum Prüfen des Live-Status
function Verify-LiveStatus {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username
    )

    $checkerPath = Join-Path $PSScriptRoot "tiktok-check-profile.ps1"
    if (-not (Test-Path $checkerPath)) {
        Write-JsonError @{
            error = "Checker script not found: $checkerPath"
        }
        return $false
    }

    try {
        $output = & pwsh -NoProfile -ExecutionPolicy Bypass -File $checkerPath -Username $Username 2>&1 | Out-String
        if ([string]::IsNullOrWhiteSpace($output)) {
            return $false
        }
        $result = $output | ConvertFrom-Json
        return $result.isLive -eq $true
    } catch {
        Write-JsonError @{
            error = "Failed to verify live status"
            exception = $_.Exception.Message
        }
        return $false
    }
}

# Hilfsfunktion zum Extrahieren der Stream-URLs
function Get-StreamUrl {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username
    )

    if (-not (Verify-LiveStatus -Username $Username)) {
        Write-JsonError @{
            username = $Username
            isLive = $false
            error = "User is not currently live."
            timestamp = (Get-Date).ToUniversalTime().ToString("o")
        }
        return $false
    }

    # Installiere Playwright, falls nicht vorhanden
    $playwrightModule = Get-Module -Name Microsoft.Playwright -ListAvailable
    if (-not $playwrightModule) {
        Write-JsonError @{
            error = "Microsoft.Playwright PowerShell module not installed."
            hint = "Install with: Install-Module Microsoft.Playwright -Scope CurrentUser"
        }
        return $false
    }

    # Browser starten
    try {
        $browser = Start-PlaywrightChromium -Headless $true
        $context = $browser.NewContextAsync(@{
            UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
        }) | Wait-Async

        $page = $context.NewPageAsync() | Wait-Async

        $flvUrls = @()

        # Event-Handler für Netzwerkanfragen
        $page.OnRequestAsync({ param($request)
            $url = $request.Url
            if ($url -like "*.flv" -or $url -like "*pull-flv*") {
                $flvUrls += @{
                    url = $url
                    type = $request.ResourceType
                    timestamp = (Get-Date).ToUniversalTime().ToString("o")
                }
            }
        }) | Out-Null

        # Seite laden
        $page.GotoAsync("https://www.tiktok.com/@$Username/live", @{
            WaitUntil = "load"
            Timeout = 60000
        }) | Wait-Async | Out-Null

        # Warte auf mögliche Cookie-Banner
        Start-Sleep -Seconds 3

        # Cookie-Banner akzeptieren
        $acceptButton = $page.QuerySelectorAsync('button[data-e2e="cookie-banner-accept"]') | Wait-Async
        if ($acceptButton) {
            $acceptButton.ClickAsync() | Wait-Async | Out-Null
            Start-Sleep -Seconds 1
        }

        # Warte auf Stream-Initialisierung
        Start-Sleep -Seconds 8
        Start-Sleep -Seconds 10

        # Video abspielen versuchen
        $video = $page.QuerySelectorAsync('video') | Wait-Async
        if ($video) {
            try {
                $video.EvaluateAsync("v => v.play()") | Wait-Async | Out-Null
                Start-Sleep -Seconds 3
            } catch {
                # Ignoriere Fehler beim Abspielen
            }
        }

        # Browser schließen
        $browser.CloseAsync() | Wait-Async | Out-Null

        if ($flvUrls.Count -gt 0) {
            # URLs deduplizieren
            $uniqueUrls = $flvUrls | Sort-Object -Property url -Unique

            # Sortieren nach Qualität
            $uniqueUrls = $uniqueUrls | Sort-Object -Descending -Property {
                $url = $_.url
                $suffixRanks = @{
                    "_origin." = 600
                    "_uhd_60." = 550
                    "_uhd." = 540
                    "_hd_60." = 500
                    "_hd." = 450
                    "_sd." = 350
                    "_ld." = 250
                }
                foreach ($suffix in $suffixRanks.Keys) {
                    if ($url -like "*$suffix*") {
                        return $suffixRanks[$suffix]
                    }
                }
                if ($url -match "(\d+)p") {
                    return [int]$matches[1]
                }
                return 0
            }

            # Ausgabe
            $vlcCommand = "vlc `"$($uniqueUrls[0].url)`""
            Write-JsonOutput @{
                username = $Username
                isLive = $true
                streamCount = $uniqueUrls.Count
                streams = $uniqueUrls
                vlcCommand = $vlcCommand
                timestamp = (Get-Date).ToUniversalTime().ToString("o")
            }
            return $true
        } else {
            Write-JsonError @{
                username = $Username
                isLive = $false
                error = "No stream URLs found - user may not be live"
                timestamp = (Get-Date).ToUniversalTime().ToString("o")
            }
            return $false
        }
    } catch {
        # Browser schließen im Fehlerfall
        if ($browser) {
            try {
                $browser.CloseAsync() | Wait-Async | Out-Null
            } catch {}
        }
        Write-JsonError @{
            error = $true
            message = $_.Exception.Message
            timestamp = (Get-Date).ToUniversalTime().ToString("o")
        }
        return $false
    }
}

# Hilfsfunktion für asynchrone Aufrufe
function Wait-Async {
    param(
        [Parameter(Mandatory = $true)]
        [System.Threading.Tasks.Task]$Task
    )
    $task.Wait() | Out-Null
    if ($task.IsFaulted) {
        throw $task.Exception
    }
    return $task.Result
}

# Hauptlogik
$success = Get-StreamUrl -Username $Username
exit ($success ? 0 : 1)
