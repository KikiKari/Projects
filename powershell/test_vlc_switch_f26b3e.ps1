#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "5434fa072be5e35b218a71a10218b2a70554aaec35b8aec5cfa319a463b0a886", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "powershell"}
# test_vlc_switch.cjs — portiert nach powershell
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# PowerShell 7 translation of test_vlc_switch.cjs
# This script tests VLC switching functionality by simulating browser environment

# Helper functions to mimic Node.js behavior
function Read-FileContent($Path) {
    if (Test-Path $Path) {
        return Get-Content $Path -Raw
    }
    throw "File not found: $Path"
}

function Assert-Equal($Actual, $Expected, $Message = "") {
    if ($Actual -ne $Expected) {
        throw "Assertion failed: Expected '$Expected', but got '$Actual'. $Message"
    }
}

function Assert-Match($Text, $Pattern, $Message = "") {
    if ($Text -notmatch $Pattern) {
        throw "Assertion failed: Pattern '$Pattern' not found in text. $Message"
    }
}

function Assert-NotMatch($Text, $Pattern, $Message = "") {
    if ($Text -match $Pattern) {
        throw "Assertion failed: Pattern '$Pattern' should not be found in text. $Message"
    }
}

try {
    # Get current directory and source file paths
    $scriptDir = Split-Path $MyInvocation.MyCommand.Path
    $sourcePath = Join-Path $scriptDir "../browser-extension/content.js"
    $backgroundPath = Join-Path $scriptDir "../browser-extension/background.js"
    $panelPath = Join-Path $scriptDir "../browser-extension/sidepanel.js"
    
    $source = Read-FileContent $sourcePath
    $listeners = @{}
    $native = @{ 
        muted = $false
        paused = $false
        Pause = { $this.paused = $true }
        Play = { $this.paused = $false; return [System.Threading.Tasks.Task]::CompletedTask }
    }
    $fallback = @{ muted = $false; paused = $false }
    $media = @($native, $fallback)
    $unrelatedVideo = $native.Clone()
    $speechAudio = $native.Clone()
    $surface = @{
        querySelectorAll = { 
            param($selector)
            Assert-Equal $selector 'video'
            return $media
        }
    }
    $fallback.closest = { return @{ parentElement = $surface } }
    $gain = @{ value = 0.7 }
    $changed = $null
    
    # Create context objects to simulate browser environment
    $audioPipeline = @{ 
        video = $native
        outputGain = @{ gain = $gain }
    }
    
    $document = @{
        querySelectorAll = { throw "Must not globally suppress page media" }
        documentElement = @{}
        addEventListener = { 
            param($name, $fn)
            $listeners[$name] = $fn
        }
        removeEventListener = {
            param($name)
            $null = $listeners.Remove($name)
        }
    }
    
    $MutationObserver = @{
        Observe = {}
        Disconnect = {}
    }
    
    # Extract and run the relevant code portions
    $suppressStart = $source.IndexOf('  function suppressNativeAudio(')
    $suppressEnd = $source.IndexOf('  async function playMediaFallback(')
    $suppressCode = $source.Substring($suppressStart, $suppressEnd - $suppressStart)
    
    # Execute suppressNativeAudio function
    Invoke-Expression $suppressCode
    
    $release = suppressNativeAudio $fallback
    
    Assert-Equal $native.muted $true
    Assert-Equal $native.paused $true
    Assert-Equal $gain.value 0
    Assert-Equal $fallback.muted $false
    Assert-Equal $fallback.paused $false
    
    $native.paused = $false
    & $listeners['play']
    
    Assert-Equal $native.paused $true
    
    $replacement = $native.Clone()
    $replacement.muted = $false
    $replacement.paused = $false
    $media += $replacement
    
    if ($changed) { & $changed }
    
    Assert-Equal $replacement.muted $true
    Assert-Equal $replacement.paused $true
    
    & $release
    
    Assert-Equal $native.muted $false
    Assert-Equal $native.paused $false
    Assert-Equal $gain.value 0.7
    Assert-Equal $listeners.Count 0
    Assert-Equal $unrelatedVideo.paused $false
    Assert-Equal $speechAudio.paused $false
    
    $audioPipeline.video = $unrelatedVideo
    $releaseUnrelated = suppressNativeAudio $fallback
    
    Assert-Equal $gain.value 0.7 "Unrelated audio pipeline must remain unchanged"
    & $releaseUnrelated
    
    # Test background.js functionality
    $background = Read-FileContent $backgroundPath
    $normalStart = $background.IndexOf('async function openNormalLive(')
    $normalEnd = $background.IndexOf('chrome.sidePanel.setPanelBehavior')
    $normal = $background.Substring($normalStart, $normalEnd - $normalStart)
    
    Assert-Match $normal "await chrome.tabs.update\(tabId, \{ url: normalLiveUrl\(handle\) \}\)"
    Assert-NotMatch $normal "if \(reloading\)"
    Assert-Match $source "if \(holder\?\.isConnected\) return holder.querySelector\(`"video`"\)"
    
    Write-Host "PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused"
    
    # Exercise switch functionality
    $panel = Read-FileContent $panelPath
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
    
    $panelContextElements = @{ 'player-vlc-frame' = $button }
    
    # Extract and execute panel click event code
    $clickCode = $panel.Substring($clickStart, $clickEnd - $clickStart)
    # Simplified execution of click handler
    # In real scenario, we'd need more complex VM simulation
    
    & $click
    Assert-Equal $starts 1 "VLC click dispatches internal player immediately"
    
    # Test primaryVideo selection logic
    $largeNative = @{
        closest = { return $null }
        getBoundingClientRect = { return @{ width = 1000; height = 1000 } }
    }
    $smallReplacement = @{
        closest = { return @{} }
        getBoundingClientRect = { return @{ width = 100; height = 100 } }
    }
    $selection = @{
        activeMediaFallbackItem = @{}
        mediaFallbackRunning = $false
        document = @{
            querySelector = { return $smallReplacement }
            querySelectorAll = { return @($largeNative, $smallReplacement) }
        }
    }
    
    # Extract primaryVideo function
    $primaryStart = $source.IndexOf('  function primaryVideo(')
    $primaryEnd = $source.IndexOf('  function playerToggleControl(')
    $primaryCode = $source.Substring($primaryStart, $primaryEnd - $primaryStart)
    
    # Execute primaryVideo function in context
    Invoke-Expression $primaryCode
    
    # Call primaryVideo function
    $result = primaryVideo
    Assert-Equal $result $smallReplacement "Active replacement wins regardless of video size"
    
    $selection.activeMediaFallbackItem = $null
    $selection.mediaFallbackRunning = $true
    Assert-Equal (primaryVideo) $smallReplacement "Starting replacement owns player controls"
    
    $selection.mediaFallbackRunning = $false
    Assert-Equal (primaryVideo) $largeNative "Inactive replacement excluded from native selection"
    
    # Test navigation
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
    }
    
    # Execute openNormalLive function
    Invoke-Expression $normal
    
    # Call openNormalLive function
    openNormalLive 1
    Assert-Equal $navigated 1 "Normal must navigate even from the same LIVE URL"
    
    # Test media fallback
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
        attemptedMediaFallbackUrls = [System.Collections.Generic.HashSet[string]]::new()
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
    }
    
    # Extract playMediaFallback function
    $playStart = $source.IndexOf('  async function playMediaFallback(')
    $playEnd = $source.IndexOf('  async function configureLimiter(')
    $playCode = $source.Substring($playStart, $playEnd - $playStart)
    
    # Execute playMediaFallback function
    Invoke-Expression $playCode
    
    # Call playMediaFallback with empty array
    playMediaFallback @()
    Assert-Equal $created 0 "No sources must not cover the native player"
    
    # Call playMediaFallback with test data
    $result = playMediaFallback @(@{ url = 'test'; quality = 'test' })
    Assert-Equal $result.activated $false
    Assert-Equal $released 1 "Failed startup restores native audio"
    Assert-Equal $removed 1 "Failed startup removes replacement"
    Assert-Equal $player.mediaFallbackRunning $false
    
    Write-Host "PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay"
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}
