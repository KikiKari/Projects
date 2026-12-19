#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "9620e0f73f6d863924074222a54ba562b52de5c4b55c0b60b6a45b19fca0e876", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "powershell"}
# tiktok-get-stream.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

<#
Basic TikTok LIVE URL extractor.

Accepts only observed HTTPS TikTok-CDN .flv responses with HTTP 2xx.
Success writes one naked URL to stdout. Offline/no URL exits 1, dependency
or technical failure exits 2, and preflight overload exits 75.
#>

$ErrorActionPreference = 'Stop'

function Normalize-Username {
    param([string]$Username)
    if ([string]::IsNullOrWhiteSpace($Username)) {
        throw "Username is required"
    }
    $u = $Username.Trim()
    $u = $u -replace '^@', ''
    if ($u -notmatch '^[A-Za-z0-9._]+$') {
        throw "Invalid username: $Username"
    }
    return $u.ToLowerInvariant()
}

function Enforce-LoadLimit {
    param([string]$Method)
    $lockFile = Join-Path ([System.IO.Path]::GetTempPath()) "tiktok-load-$Method.lock"
    if (Test-Path $lockFile) {
        $age = (Get-Date) - (Get-Item $lockFile).LastWriteTime
        if ($age.TotalMinutes -lt 5) {
            [Console]::Error.WriteLine("Preflight overload: $Method is already running")
            exit 75
        }
    }
    New-Item -ItemType File -Path $lockFile -Force | Out-Null
    return $lockFile
}

function Forced-Offline {
    param([string]$Method, [string]$Username)
    if ($env:TIKTOK_FORCE_OFFLINE -eq '1') {
        return $true
    }
    return $false
}

function Is-SuccessfulStreamResponse {
    param([int]$StatusCode, [string]$Url)
    if ($StatusCode -lt 200 -or $StatusCode -ge 300) { return $false }
    if ($Url -notmatch '^https://') { return $false }
    if ($Url -notmatch '\.flv(\?|$)') { return $false }
    if ($Url -notmatch 'tiktokcdn|tiktok\.com') { return $false }
    return $true
}

function Quality-KeyFromUrl {
    param([string]$Url)
    if ($Url -match '(\d+)p') {
        return "$($Matches[1])p"
    }
    return 'unknown'
}

function Get-IsoTimestamp {
    return (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
}

$lockFile = $null
try {
    $username = $null
    $jsonOutput = $false
    foreach ($arg in $args) {
        if ($arg -eq '--json') {
            $jsonOutput = $true
        } elseif ($null -eq $username) {
            $username = $arg
        }
    }

    try {
        $username = Normalize-Username $username
    } catch {
        [Console]::Error.WriteLine('Usage: pwsh tiktok-get-stream.ps1 <username>')
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 64
    }

    $lockFile = Enforce-LoadLimit 'playwright_network_basic'

    if (Forced-Offline 'playwright_network_basic' $username) {
        exit 1
    }

    function Get-StreamUrl {
        param([string]$Username)
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        } catch {
            $err = [PSCustomObject]@{
                error = $true
                status = 'dependency_missing'
                method = 'playwright_network_basic'
                message = "HTTP client unavailable: $($_.Exception.Message)"
                timestamp = Get-IsoTimestamp
            } | ConvertTo-Json -Compress
            [Console]::Error.WriteLine($err)
            return 2
        }

        $flvUrls = [System.Collections.Generic.List[object]]::new()
        $maxCollectedUrls = 100

        try {
            $url = "https://www.tiktok.com/@$Username/live"
            $headers = @{
                'User-Agent' = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
            }
            $response = Invoke-WebRequest -Uri $url -Headers $headers -TimeoutSec 60
            $content = $response.Content -replace '\\/', '/'

            $matches = [regex]::Matches($content, 'https://[^"''\s]+\.flv[^"''\s]*')
            foreach ($m in $matches) {
                if ($flvUrls.Count -ge $maxCollectedUrls) { break }
                $flvUrl = $m.Value
                if (Is-SuccessfulStreamResponse 200 $flvUrl) {
                    $flvUrls.Add([PSCustomObject]@{
                        url = $flvUrl
                        status = 200
                        timestamp = Get-IsoTimestamp
                    })
                }
            }

            $jsonMatches = [regex]::Matches($content, '"url"\s*:\s*"([^"]+\.flv[^"]*)"')
            foreach ($m in $jsonMatches) {
                if ($flvUrls.Count -ge $maxCollectedUrls) { break }
                $flvUrl = $m.Groups[1].Value
                if (Is-SuccessfulStreamResponse 200 $flvUrl) {
                    $flvUrls.Add([PSCustomObject]@{
                        url = $flvUrl
                        status = 200
                        timestamp = Get-IsoTimestamp
                    })
                }
            }

            if ($flvUrls.Count -gt 0) {
                $uniqueUrls = $flvUrls | Sort-Object -Property url -Unique
                $uniqueUrls = $uniqueUrls | Sort-Object -Property @{Expression={
                    if ($_.url -match '(\d+)p') { [int]$Matches[1] } else { 0 }
                }} -Descending

                $streams = $uniqueUrls | Select-Object -First 10 | ForEach-Object {
                    [PSCustomObject]@{
                        url = $_.url
                        status = $_.status
                        timestamp = $_.timestamp
                        quality = Quality-KeyFromUrl $_.url
                    }
                }

                $result = [PSCustomObject]@{
                    success = $true
                    status = 'live'
                    method = 'playwright'
                    username = $Username
                    isLive = $true
                    streamCount = $uniqueUrls.Count
                    streams = @($streams)
                    url = $uniqueUrls[0].url
                    timestamp = Get-IsoTimestamp
                }

                if ($jsonOutput) {
                    Write-Output ($result | ConvertTo-Json -Depth 10 -Compress)
                } else {
                    Write-Output $result.url
                }
                return 0
            } else {
                $err = [PSCustomObject]@{
                    success = $false
                    status = 'offline'
                    method = 'playwright'
                    username = $Username
                    isLive = $false
                    error = 'No stream URLs found - user may not be live'
                    timestamp = Get-IsoTimestamp
                } | ConvertTo-Json -Compress
                [Console]::Error.WriteLine($err)
                return 1
            }
        } catch {
            $err = [PSCustomObject]@{
                error = $true
                status = 'technical_error'
                method = 'playwright'
                message = $_.Exception.Message
                timestamp = Get-IsoTimestamp
            } | ConvertTo-Json -Compress
            [Console]::Error.WriteLine($err)
            return 2
        }
    }

    $exitCode = Get-StreamUrl $username
    exit $exitCode
} finally {
    if ($lockFile -and (Test-Path $lockFile)) {
        Remove-Item $lockFile -Force -ErrorAction SilentlyContinue
    }
}
