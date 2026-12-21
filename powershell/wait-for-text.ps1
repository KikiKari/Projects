#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "c971158fef6c2c7df5167c0d7a51d1c019f79debdb10395ebf087ccd0c9e1d1c", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "powershell"}
# wait-for-text.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

function Show-Usage {
    $text = @'
Usage: wait-for-text.sh -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help
USAGE
'@
    [Console]::Out.WriteLine($text)
}

function Write-ErrorLine([string] $Message) {
    [Console]::Error.WriteLine($Message)
}

$target = ''
$pattern = ''
$fixed = $false
$timeoutText = '15'
$intervalText = '0.5'
$lines = '1000'
$arguments = @($args)
$index = 0

while ($index -lt $arguments.Count) {
    $option = [string]$arguments[$index]

    switch -CaseSensitive ($option) {
        { $_ -in @('-t', '--target') } {
            if ($index + 1 -lt $arguments.Count) {
                $target = [string]$arguments[$index + 1]
            } else {
                $target = ''
            }
            $index += 2
            break
        }
        { $_ -in @('-p', '--pattern') } {
            if ($index + 1 -lt $arguments.Count) {
                $pattern = [string]$arguments[$index + 1]
            } else {
                $pattern = ''
            }
            $index += 2
            break
        }
        '-F' {
            $fixed = $true
            $index++
            break
        }
        '--fixed' {
            $fixed = $true
            $index++
            break
        }
        { $_ -in @('-T', '--timeout') } {
            if ($index + 1 -lt $arguments.Count) {
                $timeoutText = [string]$arguments[$index + 1]
            } else {
                $timeoutText = ''
            }
            $index += 2
            break
        }
        { $_ -in @('-i', '--interval') } {
            if ($index + 1 -lt $arguments.Count) {
                $intervalText = [string]$arguments[$index + 1]
            } else {
                $intervalText = ''
            }
            $index += 2
            break
        }
        { $_ -in @('-l', '--lines') } {
            if ($index + 1 -lt $arguments.Count) {
                $lines = [string]$arguments[$index + 1]
            } else {
                $lines = ''
            }
            $index += 2
            break
        }
        { $_ -in @('-h', '--help') } {
            Show-Usage
            exit 0
        }
        default {
            Write-ErrorLine "Unknown option: $option"
            Show-Usage
            exit 1
        }
    }
}

if ([string]::IsNullOrEmpty($target) -or [string]::IsNullOrEmpty($pattern)) {
    Write-ErrorLine 'target and pattern are required'
    Show-Usage
    exit 1
}

if ($timeoutText -cnotmatch '\A[0-9]+\z') {
    Write-ErrorLine 'timeout must be an integer number of seconds'
    exit 1
}

if ($lines -cnotmatch '\A[0-9]+\z') {
    Write-ErrorLine 'lines must be an integer'
    exit 1
}

try {
    $timeout = [long]::Parse(
        $timeoutText,
        [System.Globalization.NumberStyles]::None,
        [System.Globalization.CultureInfo]::InvariantCulture
    )
} catch {
    Write-ErrorLine 'timeout must be an integer number of seconds'
    exit 1
}

if ($null -eq (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-ErrorLine 'tmux not found in PATH'
    exit 1
}

$deadline = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + $timeout

while ($true) {
    # -J joins wrapped lines, -S uses negative index to read last N lines
    $paneOutput = & tmux capture-pane -p -J -t $target -S "-$lines" 2>$null
    $paneText = (@($paneOutput) -join "`n")
    $paneLines = @($paneText -split "`n")
    $matched = $false

    foreach ($patternLine in ($pattern -split "`n")) {
        foreach ($paneLine in $paneLines) {
            if ($fixed) {
                if ($paneLine.Contains($patternLine, [System.StringComparison]::Ordinal)) {
                    $matched = $true
                    break
                }
            } else {
                try {
                    if ([regex]::IsMatch($paneLine, $patternLine)) {
                        $matched = $true
                        break
                    }
                } catch {
                    # grep reports an invalid pattern without matching.
                }
            }
        }

        if ($matched) {
            break
        }
    }

    if ($matched) {
        exit 0
    }

    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    if ($now -ge $deadline) {
        Write-ErrorLine "Timed out after ${timeout}s waiting for pattern: $pattern"
        Write-ErrorLine "Last ${lines} lines from ${target}:"
        [Console]::Error.WriteLine($paneText)
        exit 1
    }

    try {
        $interval = [double]::Parse(
            $intervalText,
            [System.Globalization.NumberStyles]::Float,
            [System.Globalization.CultureInfo]::InvariantCulture
        )
        Start-Sleep -Seconds $interval
    } catch {
        Write-ErrorLine $_.Exception.Message
        exit 1
    }
}
