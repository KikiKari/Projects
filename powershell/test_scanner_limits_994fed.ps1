#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "3999c2e5b4ffa09c7cb082d5134a97a4e686b85100ab4ef87bd75b0dcf811f8d", "source_sha256": "994fedde2bf4a37dd0a1c17fabe831ffea24f9660e322a06d93e42b0e44a96a7", "target_language": "powershell"}
# test_scanner_limits.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_scanner_limits.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_scanner_limits.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_scanner_limits.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_scanner_limits.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

# Define root directory
$root = Resolve-Path (Join-Path $PSScriptRoot "..")

# Sources to test
$sources = @(
    @("browser-extension/content.js", "  function explicitCardSummary", $true),
    @("mobile-shared/webview-bridge.js", "  function primaryVideo", $false)
)

# Custom structuredClone equivalent for PowerShell
function StructuredClone($obj) {
    if ($null -eq $obj) { return $null }
    return $obj.PSObject.Copy()
}

foreach ($sourceEntry in $sources) {
    $file = $sourceEntry[0]
    $endMarker = $sourceEntry[1]
    $isBrowser = $sourceEntry[2]

    # Read file content
    $filePath = Join-Path $root $file
    $sourceContent = Get-Content -Path $filePath -Raw -Encoding UTF8

    # Extract relevant code section
    $startIdx = $sourceContent.IndexOf("  async function scanRecommendations(run)")
    $endIdx = $sourceContent.IndexOf($endMarker, $startIdx)
    $code = $sourceContent.Substring($startIdx, $endIdx - $startIdx)

    if ($code.Length -le 100) {
        throw "Code extraction failed or is too short."
    }

    # Test different values of n
    foreach ($n in @(1, 50, 51, 299, 300, 301)) {
        $updates = @()
        $cards = @(1..301 | ForEach-Object {
            @{
                handle = "creator$($_ - 1)"
                card = @{
                    scrollIntoView = {}
                    dispatchEvent = {}
                }
            }
        })

        $run = @{
            limit = [Math]::Min($n, 300)
            sourceUrl = "https://www.tiktok.com/@creator/live"
            runId = "test"
            cancelled = $false
        }

        # Create a script block with the necessary context
        $scriptBlock = [ScriptBlock]::Create($code)

        # Mock global objects and functions needed by the script
        $global:root = @{}
        $global:scrollX = 0
        $global:scrollY = 0
        $global:innerHeight = 800
        $global:location = @{ href = $run.sourceUrl }
        $global:Date = [DateTime]
        $global:MouseEvent = [System.EventArgs] # Placeholder class
        $global:setTimeout = {
            param([ScriptBlock]$fn)
            & $fn
            return 1
        }.GetNewClosure()

        $global:window = @{
            scrollX = 0
            scrollY = 0
            innerHeight = 800
            scrollTo = {}
            scrollBy = {}
        }

        $global:scrollTo = {}
        $global:scrollBy = {}
        $global:activeRecommendationScan = $run
        $global:RECOMMENDATION_SCAN_MAX_ROUNDS = 12
        $global:RECOMMENDATION_SCAN_MAX_MS = 45000

        # Load core module (assuming it's a JS file that can be converted or mocked)
        $corePath = Join-Path $root "browser-extension/content-core.js"
        # Note: In PowerShell we cannot directly require JS files like Node.js,
        # so this would need to be adapted based on how content-core.js works.
        # For now, assuming it exports some functions we can mock or import differently.
        $global:core = @{} # Placeholder for actual core logic

        $global:recommendationCards = {
            return $cards
        }.GetNewClosure()

        $global:recommendationItem = {
            param($e, $p)
            return @{
                handle = $e.handle
                position = $p
                title = "x" * 300
            }
        }.GetNewClosure()

        $global:text = [string]

        $global:emit = {
            param($type, $p)
            $updates += StructuredClone($p)
        }.GetNewClosure()

        $global:emitRecommendationProgress = {
            param($r, $status, $items)
            $updates += StructuredClone(@{ status = $status; items = $items })
        }.GetNewClosure()

        # Execute the script block
        & $scriptBlock

        # Call scanRecommendations function
        if (Test-Path Function:\scanRecommendations) {
            scanRecommendations $run
        } else {
            throw "Function 'scanRecommendations' not found in script."
        }

        # Assertions
        if ($updates[-1].status -ne "complete") {
            throw "Expected status 'complete', but got '$($updates[-1].status)'"
        }

        if ($updates[-1].items.Count -ne [Math]::Min($n, 300)) {
            throw "Expected $($updates[-1].items.Count) items, but got $([Math]::Min($n, 300))"
        }

        if ($updates[-1].items[-1].position -ne [Math]::Min($n, 300)) {
            throw "Expected last item position to be $([Math]::Min($n, 300)), but got $($updates[-1].items[-1].position)"
        }
    }

    Write-Host "PASS synthetic production scan loop: $file; 1,50,51,299,300,301"
}
