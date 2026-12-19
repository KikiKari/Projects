#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "65d3e6b574697e71e6c7ef3769045627eaaa985146a0e69d299daf24e578bc64", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "powershell"}
# test_mobile_bridge.cjs — portiert nach powershell
# Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-JsSyntax {
    param(
        [string]$Path,
        [string]$Text
    )

    # Wenn Node vorhanden ist, die echte Syntaxprüfung von Node verwenden.
    $node = Get-Command -Name node -CommandType Application -ErrorAction SilentlyContinue
    if ($null -ne $node) {
        $output = & $node.Source --check $Path 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "SyntaxError in ${Path}: $output"
        }
        return
    }

    # Bordmittel-Fallback: Klammern, Strings und Kommentare ausbalancieren.
    $stack = [System.Collections.Generic.Stack[char]]::new()
    $closers = @{ ')' = '('; ']' = '['; '}' = '{' }
    $i = 0
    $n = $Text.Length
    while ($i -lt $n) {
        $c = $Text[$i]
        if ($c -eq [char]'/' -and ($i + 1) -lt $n) {
            $next = $Text[$i + 1]
            if ($next -eq [char]'/') {
                $nl = $Text.IndexOf("`n", $i)
                if ($nl -lt 0) { break }
                $i = $nl + 1
                continue
            }
            if ($next -eq [char]'*') {
                $end = $Text.IndexOf('*/', $i + 2)
                if ($end -lt 0) { throw "SyntaxError in ${Path}: unterminated block comment" }
                $i = $end + 2
                continue
            }
        }
        if ($c -eq [char]'"' -or $c -eq [char]"'" -or $c -eq [char]'`') {
            $quote = $c
            $i++
            $closed = $false
            while ($i -lt $n) {
                $ch = $Text[$i]
                if ($ch -eq [char]'\') { $i += 2; continue }
                if ($ch -eq $quote) { $closed = $true; break }
                if ($ch -eq [char]"`n" -and $quote -ne [char]'`') { break }
                $i++
            }
            if (-not $closed) { throw "SyntaxError in ${Path}: unterminated string literal" }
            $i++
            continue
        }
        if ($c -eq [char]'(' -or $c -eq [char]'[' -or $c -eq [char]'{') {
            $stack.Push($c)
        }
        elseif ($c -eq [char]')' -or $c -eq [char]']' -or $c -eq [char]'}') {
            $expected = $closers[[string]$c]
            if ($stack.Count -eq 0 -or $stack.Peek() -ne [char]$expected) {
                throw "SyntaxError in ${Path}: unbalanced '$c'"
            }
            $stack.Pop()
        }
        $i++
    }
    if ($stack.Count -ne 0) {
        throw "SyntaxError in ${Path}: unbalanced delimiters"
    }
}

$root = Split-Path -Parent $PSScriptRoot
$bridgePath = [System.IO.Path]::Combine($root, 'mobile-shared', 'webview-bridge.js')
$source = Get-Content -LiteralPath $bridgePath -Raw -Encoding utf8
if ($null -eq $source) { $source = '' }

Assert-JsSyntax -Path $bridgePath -Text $source

$required = @(
    'location.hostname !== "www.tiktok.com"',
    'root.top === root',
    'if (!isTop) return',
    'MAX_MESSAGE_BYTES = 64 * 1024',
    'MAX_AUDIO_SECONDS = 12',
    'QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400',
    'ALLOWED_COMMANDS',
    '"set-auto-reconnect"',
    '"set-limiter"',
    '"scan-recommendations"',
    '"cancel-recommendation-scan"',
    'MAX_MEDIA_URLS = 12',
    'const mediaUrls = new Map()',
    'emit("media-url"',
    'addEventListener("message"',
    'FORCE_RETURN_KEY = "tlc-force-return"',
    'sessionStorage.getItem(FORCE_RETURN_KEY)'
)

foreach ($needle in $required) {
    if (-not $source.Contains($needle)) {
        throw "AssertionError: expected bridge source to contain: $needle"
    }
}

$forbidden = @(
    '.send =',
    'document.cookie',
    'localStorage',
    'sessionStorage.clear',
    'innerHTML'
)

foreach ($needle in $forbidden) {
    if ($source.Contains($needle)) {
        throw "AssertionError: expected bridge source not to contain: $needle"
    }
}

$copies = @()
if ($env:TLC_IOS_ROOT) {
    $copies += [System.IO.Path]::Combine($env:TLC_IOS_ROOT, 'mobile', 'ios', 'Resources', 'webview-bridge.js')
}
$copies += [System.IO.Path]::Combine(
    (Split-Path -Parent $root),
    'mobile', 'android', 'app', 'src', 'main', 'res', 'raw', 'webview_bridge.js'
)

foreach ($copy in $copies) {
    $copySource = Get-Content -LiteralPath $copy -Raw -Encoding utf8
    if ($null -eq $copySource) { $copySource = '' }
    if ($copySource -cne $source) {
        throw "AssertionError: Bridge copy drifted: $copy"
    }
}

Write-Output 'PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards'
