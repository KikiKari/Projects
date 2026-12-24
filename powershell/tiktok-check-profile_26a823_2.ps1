#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f146666d44439ce68712b3eb70b59533fd313a1c29c5aff75995412de9b8cb60", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "powershell"}
# tiktok-check-profile.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Position = 0)]
    [string]$Username
)

$ErrorActionPreference = 'Stop'

function Get-IsoTimestamp {
    [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.fffZ")
}

function Write-JsonLine {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Value,
        [switch]$ToError
    )

    $json = ConvertTo-Json -InputObject $Value -Depth 20
    if ($ToError) {
        [Console]::Error.WriteLine($json)
    }
    else {
        [Console]::Out.WriteLine($json)
    }
}

function Normalize-Username {
    param([string]$Value)

    if ([string]::IsNullOrWhiteSpace($Value)) {
        throw 'A TikTok username is required.'
    }

    $normalized = $Value.Trim()
    if ($normalized.StartsWith('@')) {
        $normalized = $normalized.Substring(1)
    }

    if ($normalized -notmatch '^[A-Za-z0-9._]{1,24}$') {
        throw 'The username must contain 1-24 letters, numbers, periods, or underscores.'
    }

    return $normalized
}

function Enforce-LoadLimit {
    param([string]$Method)

    $limitValue = [Environment]::GetEnvironmentVariable('TIKTOK_MAX_PLAYWRIGHT_BASIC')
    $activeValue = [Environment]::GetEnvironmentVariable('TIKTOK_ACTIVE_PLAYWRIGHT_BASIC')

    if ($limitValue -match '^\d+$' -and $activeValue -match '^\d+$') {
        if ([int]$limitValue -gt 0 -and [int]$activeValue -ge [int]$limitValue) {
            [Console]::Error.WriteLine("Load limit reached for $Method.")
            exit 75
        }
    }
}

function Test-Executable {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return $false
    }

    if ($IsWindows) {
        return $true
    }

    try {
        $mode = [System.IO.File]::GetUnixFileMode($Path)
        $executeMask = [System.IO.UnixFileMode]::UserExecute -bor
            [System.IO.UnixFileMode]::GroupExecute -bor
            [System.IO.UnixFileMode]::OtherExecute
        return (($mode -band $executeMask) -ne 0)
    }
    catch {
        return $false
    }
}

function Test-LocatorVisible {
    param($Locator)

    try {
        return [bool]$Locator.IsVisibleAsync().GetAwaiter().GetResult()
    }
    catch {
        return $false
    }
}

try {
    $username = Normalize-Username $Username
}
catch {
    [Console]::Error.WriteLine('Usage: pwsh tiktok-check-profile.ps1 <username>')
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 64
}

Enforce-LoadLimit 'playwright_basic'

$playwrightLoaded = $false
$assemblyCandidates = @()

try {
    $assemblyCandidates += 'Microsoft.Playwright'
    $nugetRoot = Join-Path $HOME '.nuget/packages/microsoft.playwright'
    if (Test-Path -LiteralPath $nugetRoot) {
        $versions = Get-ChildItem -LiteralPath $nugetRoot -Directory | Sort-Object Name -Descending
        foreach ($version in $versions) {
            $assemblyCandidates += Join-Path $version.FullName 'lib/netstandard2.0/Microsoft.Playwright.dll'
            $assemblyCandidates += Join-Path $version.FullName 'lib/net8.0/Microsoft.Playwright.dll'
        }
    }

    foreach ($candidate in $assemblyCandidates) {
        try {
            if ($candidate -eq 'Microsoft.Playwright') {
                Add-Type -AssemblyName $candidate -ErrorAction Stop
            }
            elseif (Test-Path -LiteralPath $candidate -PathType Leaf) {
                Add-Type -Path $candidate -ErrorAction Stop
            }
            else {
                continue
            }
            $playwrightLoaded = $true
            break
        }
        catch {
        }
    }
}
catch {
}

if (-not $playwrightLoaded) {
    Write-JsonLine @{
        error     = $true
        status    = 'dependency_missing'
        method    = 'playwright_basic'
        message   = 'Playwright Chromium unavailable: Microsoft.Playwright could not be loaded.'
        timestamp = Get-IsoTimestamp
    } -ToError
    exit 2
}

$playwright = $null
$browser = $null

try {
    $playwright = [Microsoft.Playwright.Playwright]::CreateAsync().GetAwaiter().GetResult()
    $executablePath = $playwright.Chromium.ExecutablePath

    if (-not (Test-Executable $executablePath)) {
        Write-JsonLine @{
            error     = $true
            status    = 'dependency_missing'
            method    = 'playwright_basic'
            message   = "Playwright Chromium unavailable: executable not found or not executable: $executablePath"
            timestamp = Get-IsoTimestamp
        } -ToError
        exit 2
    }

    $launchOptions = [Microsoft.Playwright.BrowserTypeLaunchOptions]::new()
    $launchOptions.Headless = $true
    $browser = $playwright.Chromium.LaunchAsync($launchOptions).GetAwaiter().GetResult()

    $contextOptions = [Microsoft.Playwright.BrowserNewContextOptions]::new()
    $contextOptions.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
    $contextOptions.ViewportSize = [Microsoft.Playwright.ViewportSize]@{
        Width  = 1920
        Height = 1080
    }
    $context = $browser.NewContextAsync($contextOptions).GetAwaiter().GetResult()
    $page = $context.NewPageAsync().GetAwaiter().GetResult()

    try {
        # Zur Profilseite navigieren
        $null = $page.GotoAsync(
            "https://www.tiktok.com/@$username",
            [Microsoft.Playwright.PageGotoOptions]@{
                WaitUntil = [Microsoft.Playwright.WaitUntilState]::DomContentLoaded
                Timeout   = 30000
            }
        ).GetAwaiter().GetResult()

        # Auf den initialen Seitenaufbau warten
        $page.WaitForTimeoutAsync(2000).GetAwaiter().GetResult()

        # DSGVO-Banner schließen – mehrere Varianten ausprobieren
        # Variante 1: „Verstanden“-Button (deutsch)
        $verstandenButton = $page.QuerySelectorAsync(
            'button:has-text("Verstanden"), [data-e2e="cookie-banner-accept"], button:has-text("Accept")'
        ).GetAwaiter().GetResult()

        if ($null -ne $verstandenButton) {
            try {
                $verstandenButton.ClickAsync().GetAwaiter().GetResult()
            }
            catch {
            }
            $page.WaitForTimeoutAsync(1000).GetAwaiter().GetResult()
        }

        # Variante 2: Andere Cookie-Buttons
        $cookieSelectors = @(
            'button:has-text("Akzeptieren")',
            'button:has-text("Alle akzeptieren")',
            'button:has-text("Allow all")',
            'button:has-text("Accept all")',
            'button.TUXButton:has-text("Accept")',
            '[data-testid="cookie-policy-banner-accept"]'
        )

        foreach ($selector in $cookieSelectors) {
            $button = $page.QuerySelectorAsync($selector).GetAwaiter().GetResult()
            if ($null -ne $button) {
                try {
                    $button.ClickAsync().GetAwaiter().GetResult()
                }
                catch {
                }
                $page.WaitForTimeoutAsync(500).GetAwaiter().GetResult()
                break
            }
        }

        # Auf das vollständige Laden warten
        $page.WaitForTimeoutAsync(3000).GetAwaiter().GetResult()

        # Zusätzlich auf Netzwerkruhe für API-Aufrufe warten
        try {
            $null = $page.WaitForLoadStateAsync(
                [Microsoft.Playwright.LoadState]::NetworkIdle,
                [Microsoft.Playwright.PageWaitForLoadStateOptions]@{ Timeout = 5000 }
            ).GetAwaiter().GetResult()
        }
        catch {
            # Ignorieren – die Seite sollte ausreichend geladen sein
        }

        # Noch einmal für die LIVE-Statusprüfung durch TikTok warten
        $page.WaitForTimeoutAsync(2000).GetAwaiter().GetResult()

        # Optionaler Screenshot zur Fehlersuche, nur bei DEBUG=1
        if ([Environment]::GetEnvironmentVariable('DEBUG') -eq '1') {
            $page.ScreenshotAsync(
                [Microsoft.Playwright.PageScreenshotOptions]@{
                    Path = "/tmp/tiktok-$username.png"
                }
            ).GetAwaiter().GetResult()
        }

        # Nur LIVE-Indikatoren des angefragten Kontos berücksichtigen.
        # LIVE-Labels in Seitenleisten oder Empfehlungen zählen nicht.
        $escapedUsername = $username.Replace('"', '\"')
        $liveHrefSelectors = @(
            "a[href=""/@$escapedUsername/live""]",
            "a[href=""https://www.tiktok.com/@$escapedUsername/live""]"
        )
        $liveLink = $page.Locator(($liveHrefSelectors -join ', ')).First
        $hasLiveLink = Test-LocatorVisible $liveLink

        # Methode 1: LIVE-Symbol innerhalb des exakten Kontolinks
        $liveIconVisible = $false
        if ($hasLiveLink) {
            $liveIcon = $liveLink.Locator(
                '[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]'
            ).First
            $liveIconVisible = Test-LocatorVisible $liveIcon
        }

        # Methode 2: Exakter LIVE-Text oder -Badge innerhalb des Kontolinks
        if ($hasLiveLink) {
            $liveBadge = $liveLink.Locator('text=/^LIVE$/i').First
        }
        else {
            $liveBadge = $page.Locator('body > __never_match__')
        }
        $liveBadgeVisible = Test-LocatorVisible $liveBadge

        # Methode 3: LIVE-Rahmen am Profilkopf oder Avatar
        $profileSelectors = @(
            '[data-e2e="user-page"] img[data-e2e="avatar"]',
            '[data-e2e="user-page"] div[data-e2e="profile-avatar"] img',
            'main header img[data-e2e="avatar"]',
            'main header [class*="avatar"] img'
        )

        $hasLiveBorder = $false
        foreach ($selector in $profileSelectors) {
            $profileImage = $page.Locator($selector).First
            if (-not (Test-LocatorVisible $profileImage)) {
                continue
            }

            $stylesJson = $profileImage.EvaluateAsync[string](
                'el => { const c = window.getComputedStyle(el); const p = el.parentElement; const pc = p ? window.getComputedStyle(p) : null; return JSON.stringify({ borderColor: c.borderColor, borderStyle: c.borderStyle, borderWidth: c.borderWidth, outlineColor: c.outlineColor, boxShadow: c.boxShadow, parentBorderColor: pc ? pc.borderColor : null, parentBorderStyle: pc ? pc.borderStyle : null, parentBorderWidth: pc ? pc.borderWidth : null }); }'
            ).GetAwaiter().GetResult()
            $styles = ConvertFrom-Json -InputObject $stylesJson

            # Auf rote oder LIVE-farbige Rahmen prüfen
            $redIndicators = @(
                $styles.borderColor,
                $styles.outlineColor,
                $styles.parentBorderColor
            )

            foreach ($color in $redIndicators) {
                if ($null -ne $color -and (
                    $color.Contains('255') -or
                    $color.Contains('red') -or
                    $color.Contains('rgb(254') -or
                    $color.Contains('fe2c55') -or
                    $color.Contains('#fe2c')
                )) {
                    $hasLiveBorder = $true
                    break
                }
            }

            # Box-Shadow auf LIVE-Indikator prüfen
            if ($styles.boxShadow -and (
                $styles.boxShadow.Contains('255') -or
                $styles.boxShadow.Contains('254')
            )) {
                $hasLiveBorder = $true
            }

            if ($hasLiveBorder) {
                break
            }
        }

        # Methode 4 und 5: Exakter Kontolink und LIVE-Indikator darin
        $liveIndicatorVisible = $false
        if ($hasLiveLink) {
            $liveIndicator = $liveLink.Locator(
                '[class*="live-indicator"], div[class*="LiveBadge"]'
            ).First
            $liveIndicatorVisible = Test-LocatorVisible $liveIndicator
        }

        $isLive = $hasLiveLink -or
            $hasLiveBorder -or
            $liveIconVisible -or
            $liveIndicatorVisible -or
            $liveBadgeVisible

        Write-JsonLine @{
            username   = $username
            isLive     = [bool]$isLive
            timestamp  = Get-IsoTimestamp
            indicators = @{
                liveIcon      = [bool]$liveIconVisible
                liveBadge     = [bool]$liveBadgeVisible
                liveBorder    = [bool]$hasLiveBorder
                liveLink      = [bool]$hasLiveLink
                liveIndicator = [bool]$liveIndicatorVisible
            }
        }

        if ($isLive) {
            exit 0
        }
        exit 1
    }
    catch {
        Write-JsonLine @{
            error     = $true
            status    = 'technical_error'
            message   = $_.Exception.Message
            stack     = $_.ScriptStackTrace
            timestamp = Get-IsoTimestamp
        } -ToError
        exit 2
    }
}
catch {
    Write-JsonLine @{
        error     = $true
        status    = 'technical_error'
        message   = $_.Exception.Message
        stack     = $_.ScriptStackTrace
        timestamp = Get-IsoTimestamp
    } -ToError
    exit 2
}
finally {
    if ($null -ne $browser) {
        try {
            $browser.CloseAsync().GetAwaiter().GetResult()
        }
        catch {
        }
    }
    if ($null -ne $playwright) {
        try {
            $playwright.Dispose()
        }
        catch {
        }
    }
}
