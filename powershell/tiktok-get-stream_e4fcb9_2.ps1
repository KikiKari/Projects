#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "294fa88628ad2e2f210d102fe25b848930bc8f34037469d09936964a4d183bce", "source_sha256": "e4fcb95b6aa05b8fa419b7ed085317debab4e29b8cfb62a4d3ab8ec952610874", "target_language": "powershell"}
# tiktok-get-stream.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-get-stream.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Enhanced TikTok LIVE URL extractor.

.DESCRIPTION
    Order: Playwright response interception, streamlink, then yt-dlp. Every
    result is schema-normalized and must be an allowed HTTPS TikTok-CDN FLV
    URL. Fallbacks use fixed argument arrays, bounded output, timeouts, and
    process-group cleanup.

    Exit 0 = URL, 1 = offline/restricted/no URL, 2 = dependency/technical
    failure, 75 = overloaded before Playwright startup.
#>

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Username,

    [Parameter(Position = 1)]
    [ValidateSet('original', '1080p60', '720p60', '720p', '540p', '360p', 'auto')]
    [string]$Quality = 'auto',

    [switch]$Json
)

# --- Common module import ---
$commonModulePath = Join-Path $PSScriptRoot 'tiktok-common.psm1'
if (Test-Path $commonModulePath) {
    Import-Module $commonModulePath -Force
} else {
    Write-Error "tiktok-common.psm1 not found at $commonModulePath"
    exit 2
}

$FALLBACK_TIMEOUT_MS = 45000
$FALLBACK_MAX_OUTPUT = 1024 * 1024

function Log-Message {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Yellow
}

function Run-Fallback {
    param(
        [string]$ScriptPath,
        [string[]]$ArgsArray
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'bash'
    $psi.ArgumentList = @($ScriptPath) + $ArgsArray
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $process = [System.Diagnostics.Process]::Start($psi)

    $stdoutBuilder = New-Object System.Text.StringBuilder
    $stderrBuilder = New-Object System.Text.StringBuilder
    $overflow = $false

    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()

    $timer = [System.Threading.Timer]::new({
        param($state)
        $proc = $state
        try {
            if (!$proc.HasExited) {
                $proc.Kill()
                Start-Sleep -Milliseconds 3000
                if (!$proc.HasExited) {
                    $proc.Kill()
                }
            }
        } catch {
            # Process may have exited already
        }
    }, $process, $FALLBACK_TIMEOUT_MS, [System.Threading.Timeout.Infinite])

    $process.WaitForExit()

    $timer.Dispose()

    $stdout = $stdoutTask.Result
    $stderr = $stderrTask.Result

    if ($stdout.Length + $stderr.Length -gt $FALLBACK_MAX_OUTPUT) {
        return @{ code = 2; stdout = ''; stderr = 'fallback output exceeded limit' }
    }

    $exitCode = $process.ExitCode
    return @{
        code = $exitCode
        stdout = $stdout.Trim()
        stderr = $stderr.Trim()
    }
}

function Parse-FallbackResult {
    param(
        [string]$Method,
        [string]$Username,
        [hashtable]$Execution
    )

    foreach ($text in @($Execution.stdout, $Execution.stderr)) {
        if (-not $text) { continue }
        try {
            $value = $text | ConvertFrom-Json
            if ($value -is [PSCustomObject]) {
                return Normalize-ExtractorResult -Value $value -Method $Method -Username $Username
            }
        } catch {
            # Try next channel
        }
    }

    $status = if ($Execution.code -eq 75) { 'overloaded' } else { 'technical_error' }
    $message = $Execution.stderr -or "fallback exited $($Execution.code)"

    return Normalize-ExtractorResult -Value @{
        success = $false
        status = $status
        method = $Method
        username = $Username
        message = $message
    } -Method $Method -Username $Username
}

function Playwright-Preflight {
    try {
        $executable = (Get-Module -Name Microsoft.Playwright -ListAvailable | Select-Object -First 1).Path -replace 'Microsoft.Playwright.psd1', ''
        $executable = Join-Path $executable 'chromium'
        if (-not (Test-Path $executable)) {
            return @{ ok = $false; status = 'dependency_missing'; error = 'Playwright Chromium directory not found' }
        }
        return @{ ok = $true; executable = $executable }
    } catch {
        return @{
            ok = $false
            status = 'dependency_missing'
            error = "Playwright Chromium unavailable: $($_.Exception.Message)"
        }
    }
}

function Human-Delay {
    param(
        [int]$Min = 2000,
        [int]$Max = 4000
    )
    return Get-Random -Minimum $Min -Maximum ($Max + 1)
}

function Handle-Popups {
    param(
        [Parameter(Mandatory = $true)]
        [System.Object]$Page
    )

    $closed = $false

    # DSGVO
    $dsgvoSelectors = @(
        'button:has-text("Verstanden")',
        '[data-e2e="cookie-banner-accept"]',
        'button:has-text("Accept")',
        'button:has-text("Akzeptieren")',
        'button:has-text("Alle akzeptieren")',
        'button:has-text("Allow all")',
        'button:has-text("Accept all")',
        '[data-testid="cookie-policy-banner-accept"]'
    )

    foreach ($sel in $dsgvoSelectors) {
        try {
            $btn = $Page.WaitForSelectorAsync($sel, @{ state = 'visible'; timeout = 3000 }) | Wait-Task
            if ($btn) {
                $btn.ClickAsync() | Wait-Task
                Start-Sleep -Milliseconds (Human-Delay -Min 1000 -Max 2000)
                $closed = $true
                break
            }
        } catch {
            # Continue
        }
    }

    # Login Pop-up 1: "Bei TikTok anmelden" → X-Button
    try {
        $loginText = $Page.QuerySelectorAsync('text="Bei TikTok anmelden"') | Wait-Task
        if ($loginText) {
            $closeBtn = $Page.QuerySelectorAsync('div[role="dialog"] [aria-label="Close"], div[role="dialog"] button[aria-label="Schließen"], div[role="dialog"] svg') | Wait-Task
            if ($closeBtn) {
                $closeBtn.ClickAsync() | Wait-Task
                Start-Sleep -Milliseconds (Human-Delay -Min 1000 -Max 2000)
                $closed = $true
            }
        }
    } catch {
        # Not present
    }

    # Login Pop-up 2: "Jetzt nicht" Button
    try {
        $skipBtn = $Page.QuerySelectorAsync('button:has-text("Jetzt nicht"), button:has-text("Not now")') | Wait-Task
        if ($skipBtn) {
            $skipBtn.ClickAsync() | Wait-Task
            Start-Sleep -Milliseconds (Human-Delay -Min 1000 -Max 2000)
            $closed = $true
        }
    } catch {
        # Not present
    }

    return $closed
}

function Check-Restrictions {
    param(
        [Parameter(Mandatory = $true)]
        [System.Object]$Page
    )

    $restrictionTexts = @(
        'text="Bei TikTok anmelden"',
        'text=/Dieses LIVE enthält Themen/',
        'text="Melde dich an für das vollständige Erlebnis"',
        'text=/Melde dich an für das volle/',
        'text="Log in to TikTok"',
        'text=/mature content/',
        'text=/age-restricted/'
    )

    foreach ($sel in $restrictionTexts) {
        try {
            $el = $Page.QuerySelectorAsync($sel) | Wait-Task
            if ($el -and $el.IsVisibleAsync() | Wait-Task) {
                $reason = $sel -replace 'text=', '' -replace '[/"]', ''
                return @{ restricted = $true; reason = $reason }
            }
        } catch {
            # Continue
        }
    }

    return @{ restricted = $false; reason = $null }
}

function Extract-With-Playwright {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username,

        [Parameter(Mandatory = $true)]
        [string]$QualityPreference
    )

    $timestamp = Get-Date -AsUTC -Format 'o'
    $preflight = Playwright-Preflight
    if (-not $preflight.ok) {
        return @{
            success = $false
            method = 'playwright'
            status = $preflight.status
            error = $preflight.error
        }
    }

    try {
        $browser = Start-ChromiumBrowser -Headless -Args @('--no-sandbox', '--disable-setuid-sandbox', '--disable-gpu', '--disable-dev-shm-usage')
        $context = $browser.NewContextAsync(@{
            userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
            viewport = @{ width = 1920; height = 1080 }
        }) | Wait-Task

        $page = $context.NewPageAsync() | Wait-Task

        # FLV-URLs sammeln via Event-Listener
        $collectedUrls = @()
        $page.On('response', {
            param($sender, $args)
            $url = $args.Response.Url
            if ($collectedUrls.Count -lt 100 -and (Is-Successful-Stream-Response -Status $args.Response.Status -Url $url)) {
                $collectedUrls += @{
                    url = $url
                    status = $args.Response.Status
                    timestamp = (Get-Date -AsUTC).ToString('o')
                }
            }
        })

        # Navigiere direkt zu /live
        $page.GotoAsync("https://www.tiktok.com/@$Username/live", @{
            waitUntil = 'domcontentloaded'
            timeout = 30000
        }) | Wait-Task

        # Popups schließen
        Handle-Popups -Page $page | Out-Null

        # Warte auf Seitenaufbau
        Start-Sleep -Milliseconds (Human-Delay -Min 3000 -Max 5000)
        try {
            $page.WaitForLoadStateAsync('networkidle', @{ timeout = 10000 }) | Wait-Task
        } catch {
            # OK
        }

        # Prüfe auf Einschränkungen
        $restrictions = Check-Restrictions -Page $page
        if ($restrictions.restricted) {
            Log-Message "Playwright: Stream restricted - $($restrictions.reason)"
            return @{
                success = $false
                method = 'playwright'
                status = 'restricted'
                restricted = $true
                reason = $restrictions.reason
            }
        }

        # Versuche Video abzuspielen falls nötig
        try {
            $video = $page.QuerySelectorAsync('video') | Wait-Task
            if ($video) {
                $video.EvaluateAsync('v => v.play()') | Wait-Task
            }
        } catch {
            # OK
        }

        # Warte auf FLV-URLs (Stream muss laden)
        Start-Sleep -Milliseconds (Human-Delay -Min 8000 -Max 12000)

        # Zweiter Versuch Popups zu schließen
        Handle-Popups -Page $page | Out-Null
        Start-Sleep -Milliseconds (Human-Delay -Min 3000 -Max 5000)

        # Nochmal Restrictions prüfen
        $restrictions2 = Check-Restrictions -Page $page
        if ($restrictions2.restricted) {
            Log-Message "Playwright: Stream became restricted after wait - $($restrictions2.reason)"
            return @{
                success = $false
                method = 'playwright'
                status = 'restricted'
                restricted = $true
                reason = $restrictions2.reason
            }
        }

        # URLs auswerten
        if ($collectedUrls.Count -eq 0) {
            Log-Message 'Playwright: No FLV URLs captured via network monitoring.'
            return @{
                success = $false
                method = 'playwright'
                status = 'offline'
                restricted = $false
                reason = 'No FLV URLs found'
            }
        }

        # Deduplizieren und nach Qualität sortieren
        $uniqueUrls = $collectedUrls | Group-Object -Property { $_.url.Split('?')[0] } | ForEach-Object { $_.Group[0] }

        # Qualitäts-Präferenz anwenden
        $qualityOrder = @{
            'original' = @('_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv')
            '1080p60' = @('_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv')
            '720p60' = @('_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv')
            '720p' = @('_hd.flv', '_sd.flv', '_ld.flv')
            '540p' = @('_sd.flv', '_ld.flv')
            '360p' = @('_ld.flv')
            'auto' = @('_origin.flv', '_uhd_60.flv', '_hd_60.flv', '_hd.flv', '_sd.flv', '_ld.flv')
        }[$QualityPreference]

        $bestUrl = $null
        foreach ($suffix in $qualityOrder) {
            $bestUrl = $uniqueUrls | Where-Object { $_.url -like "*$suffix*" } | Select-Object -First 1
            if ($bestUrl) { break }
        }

        if (-not $bestUrl -and ($QualityPreference -eq 'auto' -or $QualityPreference -eq 'original')) {
            $bestUrl = $uniqueUrls | Select-Object -First 1
        }

        if (-not $bestUrl) {
            return @{
                success = $false
                method = 'playwright'
                status = 'quality_unavailable'
                reason = "Requested quality $QualityPreference was not captured in this fresh browser session"
            }
        }

        return @{
            success = $true
            status = 'live'
            method = 'playwright'
            username = $Username
            url = $bestUrl.url
            quality = $QualityPreference
            allUrls = $uniqueUrls | ForEach-Object {
                @{
                    url = $_.url
                    quality = (Get-Quality-Key-From-Url -Url $_.url)
                }
            }
            allUrlsCount = $uniqueUrls.Count
            timestamp = $timestamp
        }

    } catch {
        Log-Message "Playwright error: $($_.Exception.Message)"
        return @{
            success = $false
            method = 'playwright'
            status = 'technical_error'
            error = $_.Exception.Message
        }
    } finally {
        if ($browser) {
            $browser.CloseAsync() | Wait-Task
        }
    }
}

function Try-Streamlink {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username,

        [Parameter(Mandatory = $true)]
        [string]$Quality
    )

    $scriptPath = Join-Path $PSScriptRoot 'extraction-methods' 'extract-tiktok-streamlink.sh'
    $execution = Run-Fallback -ScriptPath $scriptPath -ArgsArray @($Username, $Quality, '--json')
    return Parse-FallbackResult -Method 'streamlink' -Username $Username -Execution $execution
}

function Try-YtDlp {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username,

        [Parameter(Mandatory = $true)]
        [string]$Quality
    )

    $scriptPath = Join-Path $PSScriptRoot 'extraction-methods' 'extract-tiktok-yt-dlp.sh'
    $ytFormat = @{
        'original' = 'hls-origin/hls-pull/hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-origin/flv-hd/flv-ld'
        '1080p60' = 'hls-uhd_60/hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld'
        '720p60' = 'hls-hd_60/hls-hd/hls-sd/hls-ld/flv-hd/flv-ld'
        '720p' = 'hls-hd/hls-sd/hls-ld/flv-hd/flv-sd/flv-ld'
        '540p' = 'hls-sd/hls-ld/flv-sd/flv-ld'
        '360p' = 'hls-ld/flv-ld'
        'auto' = 'hls-origin/hls-hd/hls-sd/hls-ld/hls-pull/flv-origin/flv-hd/flv-ld'
    }[$Quality]

    $execution = Run-Fallback -ScriptPath $scriptPath -ArgsArray @($Username, $ytFormat, '--json')
    return Parse-FallbackResult -Method 'yt-dlp' -Username $Username -Execution $execution
}

function Get-Stream-Url {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Username,

        [Parameter()]
        [string]$QualityPreference = 'auto'
    )

    $timestamp = Get-Date -AsUTC -Format 'o'

    # --- 1. Playwright ---
    Log-Message "[1/3] Trying Playwright for @$Username..."
    $pwResult = Extract-With-Playwright -Username $Username -QualityPreference $QualityPreference
    if ($pwResult.success) {
        $pwResult.timestamp = $timestamp
        return $pwResult
    }
    if ($pwResult.status -in @('restricted', 'overloaded')) {
        return $pwResult
    }
    Log-Message "Playwright result: $($pwResult.reason -or $pwResult.error -or 'failed')"

    # --- 2. Streamlink ---
    Log-Message "[2/3] Trying streamlink for @$Username (quality: $QualityPreference)..."
    $slResult = Try-Streamlink -Username $Username -Quality $QualityPreference
    if ($slResult.success) {
        return $slResult
    }
    if ($slResult.status -in @('restricted', 'overloaded')) {
        return $slResult
    }
    Log-Message "Streamlink result: $($slResult.message -or $slResult.error -or 'failed')"

    # --- 3. yt-dlp ---
    Log-Message "[3/3] Trying yt-dlp for @$Username..."
    $ytResult = Try-YtDlp -Username $Username -Quality $QualityPreference
    if ($ytResult.success) {
        return $ytResult
    }
    if ($ytResult.status -in @('restricted', 'overloaded')) {
        return $ytResult
    }
    Log-Message "yt-dlp result: $($ytResult.message -or $ytResult.error -or 'failed')"

    # --- Alle fehlgeschlagen ---
    $status = Classify-Final-Failure -Results @($pwResult, $slResult, $ytResult)
    return @{
        success = $false
        status = $status
        username = $Username
        message = 'All extraction methods failed (Playwright, streamlink, yt-dlp).'
        playwrightReason = $pwResult.reason -or $pwResult.error
        streamlinkReason = $slResult.message -or $slResult.error
        ytdlpReason = $ytResult.message -or $ytResult.error
        timestamp = $timestamp
    }
}

# --- CLI ---
if ($Username -eq $null -or $Username -eq '') {
    Write-Error 'Usage: pwsh tiktok-get-stream.ps1 <username> [quality: original|1080p60|720p60|720p|540p|360p|auto] [--json]'
    exit 1
}

try {
    $cliUsername = Normalize-Username -Username $Username
} catch {
    Write-Error $_.Exception.Message
    exit 64
}

Enforce-Load-Limit -Key 'playwright_streamlink_ytdlp'
if (Forced-Offline -Key 'playwright_streamlink_ytdlp' -Username $cliUsername) {
    exit 1
}

if (-not @('original', '1080p60', '720p60', '720p', '540p', '360p', 'auto').Contains($Quality)) {
    Write-Error 'Invalid quality; expected original, 1080p60, 720p60, 720p, 540p, 360p, or auto'
    exit 64
}

$result = Get-Stream-Url -Username $cliUsername -QualityPreference $Quality

if ($Json) {
    $result | ConvertTo-Json -Depth 10
} else {
    if ($result.success) {
        Write-Output $result.url
    } else {
        Write-Error $result.message
    }
}

exit (Exit-Code-For-Result -Result $result)
