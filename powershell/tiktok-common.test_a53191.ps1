#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "9c7bf156a0be1479e41f6a2b489d22bcf3a9246e8981c67b624b9e90e2682045", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "powershell"}
# tiktok-common.test.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# PowerShell 7 port of tiktok-common.test.js
# Note: Playwright browser tests are skipped due to lack of browser automation support in pure PowerShell

# Import the module (assuming tiktok-common.ps1 exports the functions)
. "./tiktok-common.ps1"

function Main {
    # normalizeUsername tests
    if ((normalizeUsername '@example_creator') -ne 'example_creator') {
        throw "normalizeUsername('@example_creator') failed"
    }
    if ((normalizeUsername ' example_creator ') -ne 'example_creator') {
        throw "normalizeUsername(' example_creator ') failed"
    }
    try {
        normalizeUsername 'example_creator;id'
        throw "normalizeUsername('example_creator;id') should have thrown"
    } catch {
        # Expected
    }

    # liveHrefSelectors test
    $expectedSelectors = @(
        'a[href="/@example_creator/live"]',
        'a[href^="/@example_creator/live?"]'
    )
    $actualSelectors = liveHrefSelectors 'example_creator'
    if (($actualSelectors.Count -ne 2) -or ($actualSelectors[0] -ne $expectedSelectors[0]) -or ($actualSelectors[1] -ne $expectedSelectors[1])) {
        throw "liveHrefSelectors('example_creator') failed"
    }

    # loadState test
    $state = loadState @{
        'TIKTOK_TEST_LOAD_PER_CPU' = '2'
        'TIKTOK_MAX_LOAD_PER_CPU' = '1.5'
    }
    if ($state.overloaded -ne $true) {
        throw "loadState overload check failed"
    }

    # isAllowedStreamUrl tests
    if ((isAllowedStreamUrl 'https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x') -ne $true) {
        throw "isAllowedStreamUrl(allowed) failed"
    }
    if ((isAllowedStreamUrl 'https://attacker.example/path/tiktokcdn/video.flv') -ne $false) {
        throw "isAllowedStreamUrl(attack) failed"
    }
    if ((isAllowedStreamUrl 'http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv') -ne $false) {
        throw "isAllowedStreamUrl(http) failed"
    }

    # isSuccessfulStreamResponse tests
    $allowedUrl = 'https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x'
    if ((isSuccessfulStreamResponse 200 $allowedUrl) -ne $true) {
        throw "isSuccessfulStreamResponse(200) failed"
    }
    if ((isSuccessfulStreamResponse 206 $allowedUrl) -ne $true) {
        throw "isSuccessfulStreamResponse(206) failed"
    }
    if ((isSuccessfulStreamResponse 404 $allowedUrl) -ne $false) {
        throw "isSuccessfulStreamResponse(404) failed"
    }

    # normalizeExtractorResult tests
    $result = normalizeExtractorResult @{ success = 'false'; status = 'offline' } 'streamlink' 'example_creator'
    if ($result.status -ne 'technical_error') {
        throw "normalizeExtractorResult(success='false', offline) failed"
    }

    $result = normalizeExtractorResult @{ success = $true; status = 'live' } 'streamlink' 'example_creator'
    if ($result.status -ne 'technical_error') {
        throw "normalizeExtractorResult(success=true, live) failed"
    }

    $offlineResult = normalizeExtractorResult @{ success = $false; status = 'offline'; url = $allowedUrl } 'streamlink' 'example_creator'
    if ($offlineResult.status -ne 'offline') {
        throw "normalizeExtractorResult(success=false, offline) status failed"
    }
    if ($null -ne $offlineResult.url) {
        throw "normalizeExtractorResult(success=false, offline) url should be undefined"
    }

    $liveResult = normalizeExtractorResult @{ success = $true; status = 'live'; url = $allowedUrl } 'streamlink' 'example_creator'
    if ($liveResult.status -ne 'live') {
        throw "normalizeExtractorResult(success=true, live) failed"
    }

    # classifyFinalFailure tests
    $failure = classifyFinalFailure @(
        @{ status = 'offline' },
        @{ status = 'dependency_missing' }
    )
    if ($failure -ne 'offline') {
        throw "classifyFinalFailure failed"
    }

    # exitCodeForResult tests
    if ((exitCodeForResult @{ success = $false; status = 'restricted' }) -ne 1) {
        throw "exitCodeForResult(restricted) failed"
    }
    if ((exitCodeForResult @{ success = $false; status = 'technical_error' }) -ne 2) {
        throw "exitCodeForResult(technical_error) failed"
    }

    # classifyDirectLiveState tests
    $directState = classifyDirectLiveState @{
        username = 'example_creator'
        currentPath = '/@example_creator/live'
        title = 'Example (@example_creator) is LIVE - TikTok LIVE'
        bodyText = 'Dieses LIVE enthält Themen, die unangenehm sein könnten.'
        successfulStreamResponse = $false
    }
    if ($directState.status -ne 'restricted') {
        throw "classifyDirectLiveState(restricted) failed"
    }

    $directState = classifyDirectLiveState @{
        username = 'example_creator'
        currentPath = '/@example_creator/live'
        title = 'Example (@example_creator) is LIVE - TikTok LIVE'
        bodyText = 'LIVE has ended'
        successfulStreamResponse = $false
    }
    if ($directState.status -ne 'offline') {
        throw "classifyDirectLiveState(offline) failed"
    }

    $directState = classifyDirectLiveState @{
        username = 'example_creator'
        currentPath = '/@example_creator/live'
        title = 'Example (@example_creator) is LIVE - TikTok LIVE'
        bodyText = 'Suggested LIVE creators'
        successfulStreamResponse = $true
    }
    if ($directState.status -ne 'live') {
        throw "classifyDirectLiveState(live) failed"
    }

    # Browser test skipped: Playwright not available in PowerShell
    # The following would require playwright-pwsh module and browser installation:
    # $browser = await chromium.launch({ headless: true })
    # ... etc.

    Write-Host "All tests passed."
}

try {
    Main
} catch {
    Write-Error $_
    exit 1
}
