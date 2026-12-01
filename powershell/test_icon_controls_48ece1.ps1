#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "b640824c4fbfec2e534953b4853c41f7218a549dc415071249db598af66ca7bc", "source_sha256": "48ece16cbd0f836612f20d68807ba5b8f2ba474277b0c45590a6cfe5b8e507e8", "target_language": "powershell"}
# test_icon_controls.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_icon_controls.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_icon_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

using namespace System.Security.Cryptography
using namespace System.Text
using namespace System.Text.Json

$ErrorActionPreference = "Stop"

# Define paths
$root = Join-Path $PSScriptRoot "../browser-extension"
$scriptPath = Join-Path $root "icon-controls.js"
$cssPath = Join-Path $root "icon-controls.css"
$sidepanelPath = Join-Path $root "sidepanel.js"
$manifestPath = Join-Path $root "icons/manifest.json"

# Read main script
$scriptContent = Get-Content -Path $scriptPath -Raw

function harness($saved) {
    $elements = @{}
    
    function element($id) {
        if (-not $elements.ContainsKey($id)) {
            $el = @{
                dataset = @{ }
                value = ""
                textContent = switch ($id) {
                    "player-play" { "Play" }
                    "player-mute" { "Mute" }
                    default { "On" }
                }
                handlers = @{ }
                attributes = @{ }
                classList = @{ add = { } }
                setAttribute = { param($k, $v) $this.attributes[$k] = $v }
                getAttribute = { param($k) return $this.attributes[$k] }
                addEventListener = { param($n, $f) $this.handlers[$n] = $f }
                before = { throw "Unexpected decorative control image" }
            }
            $elements[$id] = $el
        }
        return $elements[$id]
    }

    $storage = @{ "tlc-icon-style" = $saved }
    $observerCallback = $null
    
    # Create mock document object
    $document = @{
        documentElement = @{ dataset = @{ } }
        body = @{ }
        getElementById = { param($id) element $id }
        createElement = { element ([System.Guid]::NewGuid().ToString()) }
        querySelectorAll = { return $elements.Values }
    }
    
    # Mock MutationObserver
    $global:MutationObserver = [PSCustomObject]@{
        constructor = { param($f) $observerCallback = $f }
        observe = { }
    }
    
    # Run the script in a constrained environment
    $ExecutionContext.InvokeCommand.NewScriptBlock($scriptContent).Invoke()
    
    return @{
        elements = $elements
        document = $document
        storage = $storage
        observer = { if ($observerCallback) { & $observerCallback } }
    }
}

# Test each style
foreach ($style in @($null, "invalid", "plastisch", "glass", "linear")) {
    $h = harness $style
    $expectedStyle = if (@("plastisch", "glass", "linear") -contains $style) { $style } else { "plastisch" }
    if ($h.document.documentElement.dataset.iconStyle -ne $expectedStyle) {
        throw "Assertion failed: Expected iconStyle '$expectedStyle', got '$($h.document.documentElement.dataset.iconStyle)'"
    }
    
    $picker = $h.elements["icon-style"]
    $picker.value = "glass"
    & $picker.handlers.change
    if ($h.storage["tlc-icon-style"] -ne "glass") {
        throw "Storage assertion failed"
    }
    if ($h.document.documentElement.dataset.iconStyle -ne "glass") {
        throw "Document style assertion failed"
    }
    
    foreach ($playing in @($false, $true)) {
        foreach ($muted in @($false, $true)) {
            $h.elements["player-play"].textContent = if ($playing) { "Stop" } else { "Play" }
            $h.elements["player-mute"].textContent = if ($muted) { "Unmute" } else { "Mute" }
            & $h.observer
            
            $playIcon = $h.elements["player-play"].dataset.controlIcon
            $expectedPlayIcon = if ($playing) { "stop" } else { "play" }
            if ($playIcon -ne $expectedPlayIcon) {
                throw "Play button icon assertion failed: expected '$expectedPlayIcon', got '$playIcon'"
            }
            
            $muteIcon = $h.elements["player-mute"].dataset.controlIcon
            $expectedMuteIcon = if ($muted) { "unmute" } else { "mute" }
            if ($muteIcon -ne $expectedMuteIcon) {
                throw "Mute button icon assertion failed: expected '$expectedMuteIcon', got '$muteIcon'"
            }
        }
    }
}

# Validate manifest and assets
$manifest = Get-Content -Path $manifestPath | ConvertFrom-Json
if ($manifest.Count -ne 60) {
    throw "Manifest count assertion failed: expected 60, got $($manifest.Count)"
}

foreach ($m in $manifest) {
    $filePath = Join-Path $root "icons/$($m.style)/$($m.component).png"
    $bytes = [System.IO.File]::ReadAllBytes($filePath)
    $hash = (Get-FileHash -InputStream ([System.IO.MemoryStream]::new($bytes)) -Algorithm SHA256).Hash.ToLower()
    if ($hash -ne $m.sha256) {
        throw "SHA256 mismatch for $($m.component): expected $($m.sha256), got $hash"
    }
}

# Additional tests with plastisch style
$h = harness "plastisch"

if ($h.elements["refresh-page-info"].attributes.title -ne "Refresh") {
    throw "Title attribute assertion failed"
}
if ($h.elements["refresh-page-info"].attributes["aria-label"] -ne "Refresh") {
    throw "Aria-label attribute assertion failed"
}

# Check that certain elements don't get decorative icons
$decorativeForbiddenIds = @("chat-count", "player-volume", "speech-volume", "limiter-strength", "recommendation-limit", "auto-chat-refresh-minutes")
foreach ($id in $decorativeForbiddenIds) {
    if ($h.elements.ContainsKey($id)) {
        throw "$id must not receive a decorative icon"
    }
}

# Test aria-label and title updates
$controlTests = @{
    "player-play" = @("Play", "Stop")
    "player-mute" = @("Mute", "Unmute")
    "toggle-speech" = @("On", "Off")
    "toggle-hook" = @("On", "Off")
}

foreach ($entry in $controlTests.GetEnumerator()) {
    $id = $entry.Key
    $values = $entry.Value
    
    foreach ($value in $values) {
        $el = $h.elements[$id]
        $el.textContent = $value
        & $h.observer
        
        if (-not $el.attributes["aria-label"].EndsWith($value)) {
            throw "aria-label does not end with '$value' for $id"
        }
        if (-not $el.attributes.title.EndsWith($value)) {
            throw "title does not end with '$value' for $id"
        }
    }
}

# CSS validation
$css = Get-Content -Path $cssPath -Raw
if ($css -notmatch "button\[data-control-icon\] \{[^}]*font-size:0") {
    throw "CSS font-size assertion failed"
}

# Sidepanel validation
$sidepanel = Get-Content -Path $sidepanelPath -Raw
if ($sidepanel -match "von bis zu \$\{requested\}") {
    throw "Sidepanel contains forbidden template string"
}

Write-Host "PASS: defaults, invalid stored style, three styles, persistence, 20 state combinations and 60 packaged asset hashes"
