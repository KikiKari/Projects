#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "2dfb30e02f4e518b6dc9238290a8dd5b7940d179968051f776b5b7024c797a68", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "powershell"}
# tiktok-check-profile.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

param(
    [Parameter(Position = 0)]
    [string]$RawUsername
)

# TikTok-Live-Status-Prüfer
# Prüft ausschließlich profilgebundene Live-Indikatoren.
# Der allgemeine TikTok-Navigationspunkt "LIVE" ist kein Statussignal.
# Unterstützt @handle-Normalisierung und optionalen Lastschutz
# via TIKTOK_MAX_LOAD_PER_CPU (Exit-Code 75 bei NODE_BUSY).

if (-not $RawUsername) {
    [Console]::Error.WriteLine('Usage: pwsh tiktok-check-profile.ps1 <username>')
    exit 1
}

$username = [regex]::Replace($RawUsername, '^@+', '')
if (-not $username) {
    [Console]::Error.WriteLine('Username must not be empty')
    exit 1
}

function Get-SystemLoadAverage {
    if ([System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform(
        [System.Runtime.InteropServices.OSPlatform]::Linux
    )) {
        try {
            $load = (Get-Content -LiteralPath '/proc/loadavg' -Raw).Split(' ')[0]
            return [double]::Parse(
                $load,
                [System.Globalization.CultureInfo]::InvariantCulture
            )
        }
        catch {
            return 0.0
        }
    }

    if ([System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform(
        [System.Runtime.InteropServices.OSPlatform]::OSX
    )) {
        try {
            $output = & sysctl -n vm.loadavg 2>$null
            if ($output -match '([0-9]+(?:\.[0-9]+)?)') {
                return [double]::Parse(
                    $Matches[1],
                    [System.Globalization.CultureInfo]::InvariantCulture
                )
            }
        }
        catch {
            return 0.0
        }
    }

    # Node.js liefert unter Windows für os.loadavg() [0, 0, 0].
    return 0.0
}

if ($null -ne $env:TIKTOK_MAX_LOAD_PER_CPU) {
    $limit = 0.0
    $parsedLimit = [double]::TryParse(
        $env:TIKTOK_MAX_LOAD_PER_CPU,
        [System.Globalization.NumberStyles]::Float,
        [System.Globalization.CultureInfo]::InvariantCulture,
        [ref]$limit
    )

    if ($parsedLimit -and [double]::IsFinite($limit) -and $limit -gt 0) {
        $cpuCount = [Math]::Max(1, [Environment]::ProcessorCount)
        $normalizedLoad = (Get-SystemLoadAverage) / $cpuCount

        if ($normalizedLoad -gt $limit) {
            [Console]::Error.WriteLine(
                ('NODE_BUSY normalizedLoad={0:F2} limit={1}' -f $normalizedLoad, $limit)
            )
            exit 75
        }
    }
}

$playwrightAssembly = $null
try {
    Add-Type -AssemblyName Microsoft.Playwright -ErrorAction Stop
}
catch {
    $candidatePaths = [System.Collections.Generic.List[string]]::new()

    if ($PSScriptRoot) {
        $candidatePaths.Add((Join-Path $PSScriptRoot 'Microsoft.Playwright.dll'))
        $candidatePaths.Add((Join-Path $PSScriptRoot 'lib/netstandard2.0/Microsoft.Playwright.dll'))
    }

    $nugetRoot = Join-Path $HOME '.nuget/packages/microsoft.playwright'
    if (Test-Path -LiteralPath $nugetRoot) {
        foreach ($versionDirectory in (Get-ChildItem -LiteralPath $nugetRoot -Directory | Sort-Object Name -Descending)) {
            foreach ($framework in @('netstandard2.0', 'net8.0', 'net7.0', 'net6.0')) {
                $candidatePaths.Add(
                    (Join-Path $versionDirectory.FullName "lib/$framework/Microsoft.Playwright.dll")
                )
            }
        }
    }

    foreach ($candidate in $candidatePaths) {
        if (Test-Path -LiteralPath $candidate) {
            try {
                Add-Type -Path $candidate -ErrorAction Stop
                $playwrightAssembly = $candidate
                break
            }
            catch {
                continue
            }
        }
    }
}

if (-not ('Microsoft.Playwright.Playwright' -as [type])) {
    [Console]::Error.WriteLine(
        'Microsoft.Playwright konnte nicht geladen werden. Installieren Sie das Microsoft.Playwright-NuGet-Paket und stellen Sie die Playwright-Browser bereit.'
    )
    exit 1
}

function Wait-ForTask {
    param([Parameter(Mandatory)][System.Threading.Tasks.Task]$Task)
    return $Task.GetAwaiter().GetResult()
}

function Get-IsoTimestamp {
    return [DateTimeOffset]::UtcNow.ToString(
        "yyyy-MM-dd'T'HH:mm:ss.fff'Z'",
        [System.Globalization.CultureInfo]::InvariantCulture
    )
}

function Check-LiveStatus {
    param([Parameter(Mandatory)][string]$ProfileUsername)

    $playwright = Wait-ForTask ([Microsoft.Playwright.Playwright]::CreateAsync())

    $launchOptions = [Microsoft.Playwright.BrowserTypeLaunchOptions]::new()
    $launchOptions.Headless = $true
    $browser = Wait-ForTask ($playwright.Chromium.LaunchAsync($launchOptions))

    $contextOptions = [Microsoft.Playwright.BrowserNewContextOptions]::new()
    $contextOptions.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
    $viewport = [Microsoft.Playwright.ViewportSize]::new()
    $viewport.Width = 1920
    $viewport.Height = 1080
    $contextOptions.ViewportSize = $viewport

    $context = Wait-ForTask ($browser.NewContextAsync($contextOptions))
    $page = Wait-ForTask ($context.NewPageAsync())

    try {
        # Zum Profil navigieren
        $navigationOptions = [Microsoft.Playwright.PageGotoOptions]::new()
        $navigationOptions.WaitUntil = [Microsoft.Playwright.WaitUntilState]::DomContentLoaded
        $navigationOptions.Timeout = 30000
        $null = Wait-ForTask ($page.GotoAsync("https://www.tiktok.com/@$ProfileUsername", $navigationOptions))

        # Auf den initialen Seitenaufbau warten
        $null = Wait-ForTask ($page.WaitForTimeoutAsync(2000))

        # DSGVO-Banner schließen – mehrere Varianten probieren
        # Variante 1: „Verstanden“-Button (deutsch)
        $verstandenButton = Wait-ForTask (
            $page.QuerySelectorAsync('button:has-text("Verstanden"), [data-e2e="cookie-banner-accept"], button:has-text("Accept")')
        )
        if ($null -ne $verstandenButton) {
            try {
                $null = Wait-ForTask ($verstandenButton.ClickAsync())
            }
            catch {
                # Klickfehler ignorieren
            }
            $null = Wait-ForTask ($page.WaitForTimeoutAsync(1000))
        }

        # Variante 2: Weitere Cookie-Buttons
        $cookieSelectors = @(
            'button:has-text("Akzeptieren")',
            'button:has-text("Alle akzeptieren")',
            'button:has-text("Allow all")',
            'button:has-text("Accept all")',
            'button.TUXButton:has-text("Accept")',
            '[data-testid="cookie-policy-banner-accept"]'
        )

        foreach ($selector in $cookieSelectors) {
            $button = Wait-ForTask ($page.QuerySelectorAsync($selector))
            if ($null -ne $button) {
                try {
                    $null = Wait-ForTask ($button.ClickAsync())
                }
                catch {
                    # Klickfehler ignorieren
                }
                $null = Wait-ForTask ($page.WaitForTimeoutAsync(500))
                break
            }
        }

        # Auf vollständiges Laden warten („Erneute Veröffentlichungen“-Reiter)
        $null = Wait-ForTask ($page.WaitForTimeoutAsync(3000))

        # Zusätzlich auf network idle für API-Aufrufe warten
        try {
            $networkIdleOptions = [Microsoft.Playwright.PageWaitForLoadStateOptions]::new()
            $networkIdleOptions.Timeout = 5000
            $null = Wait-ForTask (
                $page.WaitForLoadStateAsync(
                    [Microsoft.Playwright.LoadState]::NetworkIdle,
                    $networkIdleOptions
                )
            )
        }
        catch {
            # Ignorieren – die Seite sollte trotzdem ausreichend geladen sein
        }

        # Nochmals für TikToks Live-Status-Prüfung warten
        $null = Wait-ForTask ($page.WaitForTimeoutAsync(2000))

        # Optionaler Screenshot zur Fehlersuche, nur bei DEBUG=1
        if ($env:DEBUG -eq '1') {
            $screenshotOptions = [Microsoft.Playwright.PageScreenshotOptions]::new()
            $screenshotOptions.Path = "/tmp/tiktok-$ProfileUsername.png"
            $null = Wait-ForTask ($page.ScreenshotAsync($screenshotOptions))
        }

        # Live-Indikatoren prüfen
        # Methode 1: data-e2e="live-icon"
        $profileScope = $page.Locator(
            '[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]'
        )
        $liveIcon = $profileScope.Locator('[data-e2e="live-icon"]').First
        $liveIconVisible = $false
        try {
            $liveIconVisible = Wait-ForTask ($liveIcon.IsVisibleAsync())
        }
        catch {
            $liveIconVisible = $false
        }

        # Methode 2: LIVE-Text/Badge (auf Profilkopf/-bild beschränkt)
        $liveBadgeVisible = $false
        $liveRegex = [regex]::new(
            '^LIVE$',
            [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
        )
        $profileBadge = $profileScope.GetByText($liveRegex).First
        try {
            $liveBadgeVisible = Wait-ForTask ($profileBadge.IsVisibleAsync())
        }
        catch {
            $liveBadgeVisible = $false
        }

        # Methode 3: Roter Rahmen um das Profilbild – mehrere Selektoren
        $profileSelectors = @(
            'img[data-e2e="avatar"]',
            'div[data-e2e="profile-avatar"] img',
            '[data-e2e="creator-page-header"] img[alt*="profile"]'
        )

        $hasLiveBorder = $false
        foreach ($selector in $profileSelectors) {
            $profileImage = Wait-ForTask ($page.QuerySelectorAsync($selector))
            if ($null -ne $profileImage) {
                $stylesJson = Wait-ForTask (
                    $profileImage.EvaluateAsync[string](
                        'el => { const computed = window.getComputedStyle(el); const parent = el.parentElement; const parentComputed = parent ? window.getComputedStyle(parent) : null; return JSON.stringify({ borderColor: computed.borderColor, outlineColor: computed.outlineColor, boxShadow: computed.boxShadow, parentBorderColor: parentComputed ? parentComputed.borderColor : null }); }'
                    )
                )
                $styles = ConvertFrom-Json -InputObject $stylesJson -AsHashtable

                # Auf rote/live-farbige Rahmen prüfen
                $redIndicators = @(
                    $styles['borderColor'],
                    $styles['outlineColor'],
                    $styles['parentBorderColor']
                )

                foreach ($color in $redIndicators) {
                    if (
                        $null -ne $color -and
                        (
                            $color.Contains('255') -or
                            $color.Contains('red') -or
                            $color.Contains('rgb(254') -or
                            $color.Contains('fe2c55') -or
                            $color.Contains('#fe2c')
                        )
                    ) {
                        $hasLiveBorder = $true
                        break
                    }
                }

                # Box-Shadow als Live-Indikator (TikTok verwendet häufig Glow-Effekte)
                $boxShadow = $styles['boxShadow']
                if (
                    $null -ne $boxShadow -and
                    ($boxShadow.Contains('255') -or $boxShadow.Contains('254'))
                ) {
                    $hasLiveBorder = $true
                }

                if ($hasLiveBorder) {
                    break
                }
            }
        }

        # Methode 4: Live-Link oder Live-Button
        $liveLink = Wait-ForTask (
            $page.QuerySelectorAsync("a[href*=`"/@$ProfileUsername/live`"]")
        )
        $hasLiveLink = $null -ne $liveLink

        # Methode 5: Pulsierender roter Punkt (Live-Indikator)
        $liveIndicator = $profileScope.Locator(
            '[class*="live-indicator"], div[class*="LiveBadge"]'
        ).First
        $liveIndicatorVisible = $false
        try {
            $liveIndicatorVisible = Wait-ForTask ($liveIndicator.IsVisibleAsync())
        }
        catch {
            $liveIndicatorVisible = $false
        }

        $isLive = $liveIconVisible -or
            $liveBadgeVisible -or
            $hasLiveBorder -or
            $hasLiveLink -or
            $liveIndicatorVisible

        $result = [ordered]@{
            username  = $ProfileUsername
            isLive    = [bool]$isLive
            timestamp = Get-IsoTimestamp
            indicators = [ordered]@{
                liveIcon      = [bool]$liveIconVisible
                liveBadge     = [bool]$liveBadgeVisible
                liveBorder    = [bool]$hasLiveBorder
                liveLink      = [bool]$hasLiveLink
                liveIndicator = [bool]$liveIndicatorVisible
            }
        }
        [Console]::Out.WriteLine(($result | ConvertTo-Json -Depth 10))

        $null = Wait-ForTask ($browser.CloseAsync())
        return [bool]$isLive
    }
    catch {
        try {
            $null = Wait-ForTask ($browser.CloseAsync())
        }
        catch {
            # Schließfehler ignorieren
        }

        $errorResult = [ordered]@{
            error     = $true
            message   = $_.Exception.Message
            stack     = $_.ScriptStackTrace
            timestamp = Get-IsoTimestamp
        }
        [Console]::Error.WriteLine(($errorResult | ConvertTo-Json -Depth 10))
        exit 1
    }
}

try {
    $isLive = Check-LiveStatus -ProfileUsername $username
    if ($isLive) {
        exit 0
    }
    exit 1
}
catch {
    $errorResult = [ordered]@{
        error     = $true
        message   = $_.Exception.Message
        timestamp = Get-IsoTimestamp
    }
    [Console]::Error.WriteLine(($errorResult | ConvertTo-Json -Depth 10))
    exit 1
}
