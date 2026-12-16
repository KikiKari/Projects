#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "da7252e12f8140b725a7c719cfd6252726e8e50bd2fed34d60144814aff4ad9b", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "powershell"}
# websearch-crawl.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
# auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Website Crawling mit Firecrawl
# Verwendung: ./websearch-crawl.ps1 <URL> [OUTPUT_DIR]

param(
    [Parameter(Position = 0)]
    [string]$WebsiteUrl,

    [Parameter(Position = 1)]
    [string]$OutputDir = "./crawled"
)

$ErrorActionPreference = 'Stop'

# API-Key aus Umgebungsvariable oder aus openclaw.env lesen
$FirecrawlApiKey = $env:FIRECRAWL_API_KEY
if (-not $FirecrawlApiKey) {
    $envFile = Join-Path $HOME ".openclaw/openclaw.env"
    if (Test-Path -LiteralPath $envFile) {
        $line = Get-Content -LiteralPath $envFile -ErrorAction SilentlyContinue |
            Where-Object { $_ -match 'OPENROUTER' } |
            Select-Object -First 1
        if ($line) {
            $parts = $line -split '"'
            if ($parts.Count -ge 2) {
                $FirecrawlApiKey = $parts[1]
            }
        }
    }
}

if (-not $WebsiteUrl) {
    Write-Output "Verwendung: $($MyInvocation.MyCommand.Name) <URL> [OUTPUT_DIR]"
    exit 1
}

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
Write-Output "Crawling $WebsiteUrl..."

# Crawl starten
$crawlBody = @{
    url           = $WebsiteUrl
    limit         = 100
    scrapeOptions = @{ formats = @('markdown') }
} | ConvertTo-Json -Depth 10

$crawlResponse = $null
try {
    $crawlResponse = Invoke-RestMethod -Method Post `
        -Uri "https://api.firecrawl.dev/v1/crawl" `
        -Headers @{
            "Authorization" = "Bearer $FirecrawlApiKey"
            "Content-Type"  = "application/json"
        } `
        -Body $crawlBody
} catch {
    $crawlResponse = $null
}

$crawlId = if ($crawlResponse) { $crawlResponse.id } else { $null }
if (-not $crawlId) {
    Write-Output "Fehler: Crawl konnte nicht gestartet werden"
    if ($crawlResponse) {
        $crawlResponse | ConvertTo-Json -Depth 100
    }
    exit 1
}

Write-Output "Crawl ID: $crawlId"

# Status prüfen
while ($true) {
    $statusResponse = $null
    try {
        $statusResponse = Invoke-RestMethod -Method Get `
            -Uri "https://api.firecrawl.dev/v1/crawl/$crawlId" `
            -Headers @{ "Authorization" = "Bearer $FirecrawlApiKey" }
    } catch {
        $statusResponse = $null
    }

    $status = if ($statusResponse -and $statusResponse.status) { $statusResponse.status } else { "unknown" }
    Write-Output "Status: $status"

    if ($status -eq "completed") {
        $fileName = "$(Get-Date -Format 'yyyyMMdd')_crawl.json"
        $outPath = Join-Path $OutputDir $fileName
        $statusResponse | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $outPath -Encoding utf8
        Write-Output "Gespeichert in $OutputDir"
        break
    }
    elseif ($status -eq "failed") {
        Write-Output "Crawl fehlgeschlagen"
        exit 1
    }

    Start-Sleep -Seconds 5
}
