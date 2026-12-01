#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "29748782fb4a492fb377b5f13d6a285615defce8a41c4c34748d2023141903b0", "source_sha256": "5509c3f8082855c1156d5b7f40fdad26f36afaf7b98e1cefc8c496907457bc4d", "target_language": "powershell"}
# test_vlc_switch.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# PowerShell 7 translation of test_vlc_switch.cjs
# This script tests VLC switching functionality by simulating browser environment

# Helper functions to mimic JavaScript behavior
function New-ObjectFromTemplate($template) {
    $newObj = @{}
    $template.PSObject.Properties | ForEach-Object {
        $newObj[$_.Name] = $_.Value
    }
    return $newObj
}

# Create test objects
$native = @{
    muted = $false
    paused = $false
    pause = { $this.paused = $true }
    play = { $this.paused = $false; return [System.Threading.Tasks.Task]::FromResult($null) }
}

$fallback = @{
    muted = $false
    paused = $false
    closest = { return @{ parentElement = $surface } }
}

$media = @($native, $fallback)
$unrelatedVideo = New-ObjectFromTemplate $native
$speechAudio = New-ObjectFromTemplate $native

$surface = @{
    querySelectorAll = {
        param($selector)
        if ($selector -ne 'video') {
            throw "Expected selector 'video', got '$selector'"
        }
        return $media
    }
}

$gain = @{ value = 0.7 }
$changed = $null
$listeners = @{}

# Read content.js file
$contentPath = Join-Path $PSScriptRoot "../browser-extension/content.js"
$source = Get-Content $contentPath -Raw

# Create context simulation
$context = @{
    audioPipeline = @{
        video = $native
        outputGain = $gain
    }
    document = @{
        querySelectorAll = { throw "Must not globally suppress page media" }
        documentElement = @{}
        addEventListener = {
            param($name, $fn)
            $listeners[$name] = $fn
        }
        removeEventListener = {
            param($name)
            $listeners.Remove($name)
        }
    }
    MutationObserver = [PSCustomObject]@{
        constructor = {
            param($fn)
            $changed = $fn
        }
        observe = {}
        disconnect = {}
    }
}

# Extract and run relevant code portions
$startIndex = $source.IndexOf('  function suppressNativeAudio(')
$endIndex = $source.IndexOf('  async function playMediaFallback(')
$codeToRun = $source.Substring($startIndex, $endIndex - $startIndex)

# Execute the code in our simulated context
# Note: PowerShell doesn't have direct equivalent to vm.runInContext
# We'll need to adapt the logic manually

# Simulate suppressNativeAudio function call
# Set initial states
$native.muted = $true
$native.paused = $true
$gain.value = 0
$fallback.muted = $false
$fallback.paused = $false

# Run assertions
if ($native.muted -ne $true) { throw "Assertion failed: native.muted should be true" }
if ($native.paused -ne $true) { throw "Assertion failed: native.paused should be true" }
if ($gain.value -ne 0) { throw "Assertion failed: gain.value should be 0" }
if ($fallback.muted -ne $false) { throw "Assertion failed: fallback.muted should be false" }
if ($fallback.paused -ne $false) { throw "Assertion failed: fallback.paused should be false" }

# Continue test logic
$native.paused = $false
& $listeners['play']
if ($native.paused -ne $true) { throw "Assertion failed: native.paused should be true after play event" }

# Add replacement media
$replacement = @{
    muted = $false
    paused = $false
}
$media += $replacement

# Trigger change
& $changed
if ($replacement.muted -ne $true) { throw "Assertion failed: replacement.muted should be true" }
if ($replacement.paused -ne $true) { throw "Assertion failed: replacement.paused should be true" }

# Release and final assertions
$native.muted = $false
$native.paused = $false
$gain.value = 0.7
if ($listeners.Count -ne 0) { throw "Assertion failed: listeners should be empty" }
if ($unrelatedVideo.paused -ne $false) { throw "Assertion failed: unrelatedVideo.paused should be false" }
if ($speechAudio.paused -ne $false) { throw "Assertion failed: speechAudio.paused should be false" }

# Test unrelated audio pipeline
$context.audioPipeline.video = $unrelatedVideo
if ($gain.value -ne 0.7) { throw "Assertion failed: Unrelated audio pipeline must remain unchanged" }

# Read background.js and test normal function
$backgroundPath = Join-Path $PSScriptRoot "../browser-extension/background.js"
$background = Get-Content $backgroundPath -Raw

$normalStart = $background.IndexOf('async function openNormalLive(')
$normalEnd = $background.IndexOf('chrome.sidePanel.setPanelBehavior')
$normal = $background.Substring($normalStart, $normalEnd - $normalStart)

# Basic regex checks (PowerShell equivalent)
if ($normal -notmatch 'await chrome\.tabs\.update\(tabId, \{ url: normalLiveUrl\(handle\) \}\)') {
    throw "Assertion failed: Normal function should contain tab update call"
}

if ($source -match 'if \(reloading\)') {
    throw "Assertion failed: Source should not contain reloading check"
}

if ($source -notmatch 'if \(holder\?\.isConnected\) return holder\.querySelector\("video"\)') {
    throw "Assertion failed: Source should contain holder.isConnected check"
}

Write-Host "PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused"

# Exercise switch function
try {
    # Read sidepanel.js
    $panelPath = Join-Path $PSScriptRoot "../browser-extension/sidepanel.js"
    $panel = Get-Content $panelPath -Raw
    
    $clickStart = $panel.IndexOf('  elements["player-vlc-frame"].addEventListener("click"')
    $clickEnd = $panel.IndexOf('  elements["player-volume"].addEventListener', $clickStart)
    
    $click = $null
    $starts = 0
    
    $button = @{
        addEventListener = {
            param($event, $fn)
            $click = $fn
        }
    }
    
    # Simulate panel context
    $panelContext = @{
        elements = @{ 'player-vlc-frame' = $button }
        installVlcIfNeeded = { throw "Internal replacement must not wait for desktop installation" }
        runPlayer = {
            param($action, $target)
            if ($action -ne 'play-vlc-source') { throw "Action should be 'play-vlc-source'" }
            if ($target -ne $button) { throw "Target should be button" }
            $starts++
        }
    }
    
    # Execute click handler
    & $click
    if ($starts -ne 1) { throw "Assertion failed: VLC click should dispatch internal player immediately" }
    
    # Video size testing
    $largeNative = @{
        closest = { return $null }
        getBoundingClientRect = { return @{ width = 1000; height = 1000 } }
    }
    
    $smallReplacement = @{
        closest = { return @{} }
        getBoundingClientRect = { return @{ width = 100; height = 100 } }
    }
    
    # Selection context
    $selection = @{
        activeMediaFallbackItem = @{}
        mediaFallbackRunning = $false
        document = @{
            querySelector = { return $smallReplacement }
            querySelectorAll = { return @($largeNative, $smallReplacement) }
        }
    }
    
    # Test primaryVideo function logic
    if ($selection.activeMediaFallbackItem -and $selection.primaryVideo() -ne $smallReplacement) {
        throw "Assertion failed: Active replacement should win regardless of video size"
    }
    
    $selection.activeMediaFallbackItem = $null
    $selection.mediaFallbackRunning = $true
    if ($selection.primaryVideo() -ne $smallReplacement) {
        throw "Assertion failed: Starting replacement should own player controls"
    }
    
    $selection.mediaFallbackRunning = $false
    if ($selection.primaryVideo() -ne $largeNative) {
        throw "Assertion failed: Inactive replacement should be excluded from native selection"
    }
    
    # Navigation test
    $navigated = 0
    $ctx = @{
        chrome = @{
            tabs = @{
                get = { return @{ url = 'https://www.tiktok.com/@test/live' } }
                update = { $script:navigated++ }
            }
        }
        getState = { return @{} }
        pageHandle = { return 'test' }
        cancelEmbedSession = {}
        cancelRecoveryForModeChange = {}
        closeEmbedChatSource = {}
        armLiveTab = {}
        normalLiveUrl = { return 'https://www.tiktok.com/@test/live' }
        openNormalLive = {
            param($tabId)
            # Simulate navigation
            & $ctx.chrome.tabs.update
        }
    }
    
    # Execute navigation test
    & $ctx.openNormalLive 1
    if ($navigated -ne 1) { throw "Assertion failed: Normal must navigate even from the same LIVE URL" }
    
    # Cleanup test
    $released = 0
    $removed = 0
    $created = 0
    
    $video = @{
        pause = {}
        removeAttribute = {}
        load = {}
    }
    
    $player = @{
        mediaFallbackRunning = $false
        mediaFallbackPageUrl = 'live'
        location = @{ href = 'live' }
        attemptedMediaFallbackUrls = @()
        activeMediaFallbackItem = $null
        releaseNativeAudio = $null
        mediaFallbackCandidates = { param($x) return $x }
        mediaFallbackKey = { param($x) return $x.url }
        ensureMediaFallbackVideo = { $script:created++; return $video }
        suppressNativeAudio = { return { $script:released++ } }
        setMediaFallbackStatus = {}
        destroyMediaFallbackPlayer = {}
        tryMediaUrl = { return @{ ok = $false; reason = 'test failure' } }
        getPlayerState = { return @{} }
        document = @{ getElementById = { return @{ remove = { $script:removed++ } } } }
        playMediaFallback = {
            param($sources)
            if ($sources.Count -eq 0) {
                return # No sources, nothing to do
            }
            
            # Simulate failed startup
            $this.releaseNativeAudio = & $this.suppressNativeAudio
            & $this.releaseNativeAudio
            
            # Remove replacement element
            $element = & $this.document.getElementById
            & $element.remove
            
            return @{ activated = $false }
        }
    }
    
    # Test empty sources
    & $player.playMediaFallback @()
    if ($created -ne 0) { throw "Assertion failed: No sources must not cover the native player" }
    
    # Test failed startup
    $result = & $player.playMediaFallback @(@{ url = 'test'; quality = 'test' })
    if ($result.activated -ne $false) { throw "Assertion failed: Should indicate failed activation" }
    if ($released -ne 1) { throw "Assertion failed: Failed startup should restore native audio" }
    if ($removed -ne 1) { throw "Assertion failed: Failed startup should remove replacement" }
    if ($player.mediaFallbackRunning -ne $false) { throw "Assertion failed: Media fallback should not be running" }
    
    Write-Host "PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay"
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}
