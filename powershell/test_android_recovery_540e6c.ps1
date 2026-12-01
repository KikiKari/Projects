#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "60cab60b3ed526e90fcd8c1fadf126498a1f55a4c49a6f22c1132fa105358230", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "powershell"}
# test_android_recovery.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_android_recovery.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

#Requires -Version 7

using namespace System.Collections.Generic
using namespace System.IO
using namespace System.Text.Json

$ErrorActionPreference = 'Stop'

# Mock Node.js modules behavior with PowerShell equivalents
function Get-TestSuite {
    param(
        [string]$Name,
        [scriptblock]$TestBlock
    )
    
    Write-Host "Running test: $Name"
    try {
        & $TestBlock
        Write-Host "PASS: $Name" -ForegroundColor Green
    }
    catch {
        Write-Host "FAIL: $Name - $_" -ForegroundColor Red
        throw
    }
}

function Assert-Equal {
    param($Expected, $Actual, [string]$Message = "")
    
    if ($Expected -ne $Actual) {
        throw "Assertion failed: Expected '$Expected', but got '$Actual'. $Message"
    }
}

function Assert-Ok {
    param($Condition, [string]$Message = "")
    
    if (-not $Condition) {
        throw "Assertion failed: Condition is not true. $Message"
    }
}

function New-MockEnvironment {
    param([bool]$IsIOS = $false)
    
    $now = 10000
    $plays = 0
    $seq = 0
    $timers = @{}
    $intervals = @()
    $listeners = @{}
    $events = @()
    
    $video = @{
        clientWidth = 100
        clientHeight = 100
        currentTime = 1
        paused = $false
        ended = $false
        readyState = 4
        dataset = @{}
        addEventListener = { param($n, $f) $listeners[$n] = $f }.GetNewClosure()
        play = { 
            $script:plays++
            return [System.Threading.Tasks.Task]::CompletedTask
        }.GetNewClosure()
        textTracks = @()
    }
    
    $root = @{
        location = @{ origin = 'https://www.tiktok.com'; pathname = '/@creator/live' }
        crypto = @{ randomUUID = { 
            $script:seq++
            return "11111111-1111-1111-1111-$('{0:D12}' -f $script:seq)"
        }.GetNewClosure() }
        Date = [PSCustomObject]@{
            now = { return $script:now }.GetNewClosure()
        }
        document = @{
            scripts = @()
            body = @{ innerText = '' }
            querySelectorAll = { param($s) if ($s -eq 'video') { return @($video) } else { return @() } }.GetNewClosure()
            querySelector = { return $null }
        }
        tlcBridge = if (-not $IsIOS) { 
            @{ postMessage = { param($s) $events.Add(($s | ConvertFrom-Json)) }.GetNewClosure() } 
        } else { $null }
        addEventListener = { param($n, $f) $listeners[$n] = $f }.GetNewClosure()
        postMessage = { param($m) $events.Add($m) }.GetNewClosure()
        setInterval = { param($f) 
            $intervals += $f
            return $intervals.Count 
        }.GetNewClosure()
        clearInterval = { }.GetNewClosure()
        setTimeout = { param($f, $ms) 
            $script:seq++
            $id = $seq
            $timers[$id] = @{ f = $f; at = $now + $ms }
            return $id
        }.GetNewClosure()
        clearTimeout = { param($id) $timers.Remove($id) }.GetNewClosure()
    }
    
    if ($IsIOS) {
        $root.Remove('tlcBridge')
        $root['webkit'] = @{
            messageHandlers = @{
                tlcBridge = @{
                    postMessage = { param($m) $events.Add($m) }.GetNewClosure()
                }
            }
        }
    }
    
    $root['top'] = $root
    
    # Load the actual script content to execute in this mock environment
    $rawPath = Join-Path $PSScriptRoot "..\..\mobile\android\app\src\main\res\raw"
    $scriptContent = Get-Content (Join-Path $rawPath "android_recovery.js") -Raw
    
    # Execute script in context (limited emulation)
    Invoke-Expression $scriptContent
    
    # Create API reference if exists in global scope
    $api = Get-Variable -Name "TLC_MOBILE_RECOVERY" -ValueOnly -ErrorAction SilentlyContinue
    
    return [PSCustomObject]@{
        dispatch = { 
            param($data)
            $mockEventSource = [PSCustomObject]@{ }
            $fullData = @{ source = "tiktok-live-companion" } + $data
            if ($listeners.ContainsKey("message")) {
                & $listeners["message"] @{ 
                    source = $mockEventSource
                    origin = $root.location.origin
                    data = $fullData
                }
            }
        }.GetNewClosure()
        root = $root
        video = $video
        events = $events
        timers = $timers
        plays = { return $plays }.GetNewClosure()
        tick = { 
            param([int]$ms)
            $script:now += $ms
            foreach ($f in $intervals.Clone()) {
                & $f
            }
            $expiredTimers = @()
            foreach ($kv in $timers.GetEnumerator()) {
                if ($kv.Value.at -le $now) {
                    $expiredTimers += $kv.Key
                }
            }
            foreach ($id in $expiredTimers) {
                $timerFunc = $timers[$id].f
                $timers.Remove($id)
                & $timerFunc
            }
        }.GetNewClosure()
        api = $api
    }
}

# Test cases translated from JavaScript

Get-TestSuite "player recovery waits configured interval once and never touches navigation" {
    $s = New-MockEnvironment
    $s.api.command('set-auto-reconnect', @{ enabled = $true; delaySeconds = 3 })
    $s.api.recover('stalled')
    Assert-Equal 1 $s.timers.Count
    $s.tick(2999)
    Assert-Equal 0 $s.plays.Invoke()
    $s.tick(1)
    Assert-Equal 1 $s.plays.Invoke()
    Assert-Equal '/@creator/live' $s.root.location.pathname
}

Get-TestSuite "user pause and VLC cancel pending recovery" {
    foreach ($cmd in @('pause', 'set-vlc-active')) {
        $s = New-MockEnvironment
        $s.api.command('set-auto-reconnect', @{ enabled = $true })
        $s.api.recover('stalled')
        $s.api.command($cmd, @{ active = $true })
        $s.tick(4000)
        Assert-Equal 0 $s.plays.Invoke()
    }
}

Get-TestSuite "media progress cancels attempt without replacing media" {
    $s = New-MockEnvironment
    $s.api.command('set-auto-reconnect', @{ enabled = $true })
    $s.api.recover('waiting')
    $s.video.currentTime = 2
    $s.tick(3000)
    Assert-Equal 0 $s.plays.Invoke()
}

Get-TestSuite "caption websocket activity expires independently from menu" {
    $s = New-MockEnvironment
    $s.dispatch(@{ type = "caption"; caption = @{ contents = @(@{ lang = "de"; text = "test" }) } })
    $captionEvents = $s.events | Where-Object { $_.type -eq "caption-state" }
    $lastCaptionEvent = $captionEvents | Select-Object -Last 1
    Assert-Equal $true $lastCaptionEvent.payload.websocket
    $s.tick(16000)
    $captionEvents = $s.events | Where-Object { $_.type -eq "caption-state" }
    $lastCaptionEvent = $captionEvents | Select-Object -Last 1
    Assert-Equal $false $lastCaptionEvent.payload.websocket
    Assert-Equal 15000 $lastCaptionEvent.payload.activityTtlMs
}

Get-TestSuite "Android uses byte-identical browser controller and protocol parser" {
    $rawDir = Join-Path $PSScriptRoot "..\..\mobile\android\app\src\main\res\raw"
    $browserExtDir = Join-Path $PSScriptRoot "..\browser-extension"
    
    $filePairs = @{
        "hook_recovery.js" = "hook-recovery.js"
        "recovery_hook.js" = "hook.js"
        "proto_main.js" = "proto-main.js"
    }
    
    foreach ($pair in $filePairs.GetEnumerator()) {
        $mobileFile = Get-Content (Join-Path $rawDir $pair.Key) -Raw
        $browserFile = Get-Content (Join-Path $browserExtDir $pair.Value) -Raw
        Assert-Equal $mobileFile $browserFile
    }
}

Get-TestSuite "iOS WebKit bridge receives correlated recovery observations" {
    $s = New-MockEnvironment -IsIOS $true
    $s.tick(1000)
    $e = $s.events | Where-Object { $_.type -eq 'player-observation' } | Select-Object -First 1
    Assert-Ok ($null -ne $e)
    Assert-Equal 'top' $e.payload.frameKind
    Assert-Ok ($e.payload.documentId -match '^[a-f0-9-]{36}$')
    $s.dispatch(@{ type = 'caption'; caption = @{ text = 'ios-caption' } })
    $captionEvents = $s.events | Where-Object { $_.type -eq 'caption' }
    $lastCaption = $captionEvents | Select-Object -Last 1
    Assert-Equal 'ios-caption' $lastCaption.payload.text
}

Get-TestSuite "iOS and Android inject identical recovery implementations" {
    $rawDir = Join-Path $PSScriptRoot "..\..\mobile\android\app\src\main\res\raw"
    $iosDir = Join-Path $PSScriptRoot "..\..\mobile\ios\Resources"
    
    $filePairs = @{
        "android_recovery.js" = "mobile-recovery.js"
        "hook_recovery.js" = "hook-recovery.js"
        "recovery_hook.js" = "recovery-hook.js"
        "export_privacy.js" = "export-privacy.js"
        "proto_main.js" = "proto-main.js"
        "content_core.js" = "content-core.js"
    }
    
    foreach ($pair in $filePairs.GetEnumerator()) {
        $androidFile = Get-Content (Join-Path $rawDir $pair.Key) -Raw
        $iosFile = Get-Content (Join-Path $iosDir $pair.Value) -Raw
        Assert-Equal $androidFile $iosFile
    }
}

Get-TestSuite "Connection off stops Companion chat delivery, on resumes without touching player" {
    foreach ($isIOS in @($false, $true)) {
        $s = New-MockEnvironment -IsIOS $isIOS
        $s.api.command('set-connection', @{ enabled = $false })
        $s.dispatch(@{ type = 'chat-message'; chatMessage = @{ content = 'hidden from Companion' } })
        $chatEvents = $s.events | Where-Object { $_.type -eq 'chat' }
        Assert-Equal 0 $chatEvents.Count
        $s.api.command('set-connection', @{ enabled = $true })
        $s.dispatch(@{ type = 'chat-message'; chatMessage = @{ content = 'visible' } })
        $chatEvents = $s.events | Where-Object { $_.type -eq 'chat' }
        Assert-Equal 1 $chatEvents.Count
        Assert-Equal 0 $s.plays.Invoke()
    }
}
