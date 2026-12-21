#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "762e9ca64bc76d50e8c66c49fb3400014dd285541b3e8d9439feada4dafa82c3", "source_sha256": "a137d03b3b37332439a1592831d60479ff86315c7e6d6ed7da0fb799db0f13f7", "target_language": "powershell"}
# find-sessions.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/find-sessions.sh
# auch in: OpenClaw@gateway2:skills/tmux/scripts/find-sessions.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

function Show-Usage {
    @'
Usage: find-sessions.sh [-L socket-name|-S socket-path|-A] [-q pattern]

List tmux sessions on a socket (default tmux socket if none provided).

Options:
  -L, --socket       tmux socket name (passed to tmux -L)
  -S, --socket-path  tmux socket path (passed to tmux -S)
  -A, --all          scan all sockets under CLAWDBOT_TMUX_SOCKET_DIR
  -q, --query        case-insensitive substring to filter session names
  -h, --help         show this help
'@ | ForEach-Object { [Console]::Out.WriteLine($_) }
}

function Write-ErrorLine([string] $Message) {
    [Console]::Error.WriteLine($Message)
}

function List-Sessions([string] $Label, [string[]] $TmuxArgs) {
    $commandArgs = @($TmuxArgs) + @(
        'list-sessions',
        '-F',
        '#{session_name}\t#{session_attached}\t#{session_created_string}'
    )

    $sessionLines = @(& tmux @commandArgs 2>$null)
    $tmuxExitCode = $LASTEXITCODE

    if ($tmuxExitCode -ne 0) {
        Write-ErrorLine "No tmux server found on $Label"
        return 1
    }

    if ($script:Query -ne '') {
        try {
            $regex = [regex]::new($script:Query, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
            $sessionLines = @($sessionLines | Where-Object { $regex.IsMatch([string] $_) })
        }
        catch [System.ArgumentException] {
            $sessionLines = @()
        }
    }

    if ($sessionLines.Count -eq 0 -or ($sessionLines.Count -eq 1 -and [string]::IsNullOrEmpty([string] $sessionLines[0]))) {
        [Console]::Out.WriteLine("No sessions found on $Label")
        return 0
    }

    [Console]::Out.WriteLine("Sessions on ${Label}:")
    foreach ($lineObject in $sessionLines) {
        $line = [string] $lineObject
        $firstTab = $line.IndexOf("`t")
        if ($firstTab -ge 0) {
            $name = $line.Substring(0, $firstTab)
            $remaining = $line.Substring($firstTab + 1)
            $secondTab = $remaining.IndexOf("`t")
            if ($secondTab -ge 0) {
                $attached = $remaining.Substring(0, $secondTab)
                $created = $remaining.Substring($secondTab + 1)
            }
            else {
                $attached = $remaining
                $created = ''
            }
        }
        else {
            $name = $line
            $attached = ''
            $created = ''
        }

        $attachedLabel = if ($attached -eq '1') { 'attached' } else { 'detached' }
        [Console]::Out.WriteLine("  - ${name} (${attachedLabel}, started ${created})")
    }

    return 0
}

$socketName = ''
$socketPath = ''
$script:Query = ''
$scanAll = $false

if ([string]::IsNullOrEmpty($env:CLAWDBOT_TMUX_SOCKET_DIR)) {
    $temporaryDirectory = if ([string]::IsNullOrEmpty($env:TMPDIR)) { '/tmp' } else { $env:TMPDIR }
    $socketDirectory = Join-Path $temporaryDirectory 'clawdbot-tmux-sockets'
}
else {
    $socketDirectory = $env:CLAWDBOT_TMUX_SOCKET_DIR
}

$arguments = @($args)
$index = 0
while ($index -lt $arguments.Count) {
    $option = [string] $arguments[$index]
    switch -CaseSensitive ($option) {
        { $_ -in @('-L', '--socket') } {
            if ($index + 1 -ge $arguments.Count) {
                Write-ErrorLine "Missing value for $option"
                exit 1
            }
            $socketName = [string] $arguments[$index + 1]
            $index += 2
            continue
        }
        { $_ -in @('-S', '--socket-path') } {
            if ($index + 1 -ge $arguments.Count) {
                Write-ErrorLine "Missing value for $option"
                exit 1
            }
            $socketPath = [string] $arguments[$index + 1]
            $index += 2
            continue
        }
        { $_ -in @('-A', '--all') } {
            $scanAll = $true
            $index++
            continue
        }
        { $_ -in @('-q', '--query') } {
            if ($index + 1 -ge $arguments.Count) {
                Write-ErrorLine "Missing value for $option"
                exit 1
            }
            $script:Query = [string] $arguments[$index + 1]
            $index += 2
            continue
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

if ($scanAll -and ($socketName -ne '' -or $socketPath -ne '')) {
    Write-ErrorLine 'Cannot combine --all with -L or -S'
    exit 1
}

if ($socketName -ne '' -and $socketPath -ne '') {
    Write-ErrorLine 'Use either -L or -S, not both'
    exit 1
}

if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-ErrorLine 'tmux not found in PATH'
    exit 1
}

if ($scanAll) {
    if (-not (Test-Path -LiteralPath $socketDirectory -PathType Container)) {
        Write-ErrorLine "Socket directory not found: $socketDirectory"
        exit 1
    }

    $sockets = @(
        Get-ChildItem -LiteralPath $socketDirectory -Force -ErrorAction SilentlyContinue |
            Where-Object { -not $_.Name.StartsWith('.') } |
            Sort-Object -Property Name |
            ForEach-Object { Join-Path $socketDirectory $_.Name }
    )

    if ($sockets.Count -eq 0) {
        Write-ErrorLine "No sockets found under $socketDirectory"
        exit 1
    }

    $exitCode = 0
    foreach ($socket in $sockets) {
        & test -S $socket 2>$null
        if ($LASTEXITCODE -ne 0) {
            continue
        }

        $label = "socket path '$socket'"
        $result = List-Sessions $label @('-S', $socket)
        if ($result -ne 0) {
            $exitCode = $result
        }
    }

    exit $exitCode
}

$tmuxArgs = @()
$socketLabel = 'default socket'

if ($socketName -ne '') {
    $tmuxArgs = @('-L', $socketName)
    $socketLabel = "socket name '$socketName'"
}
elseif ($socketPath -ne '') {
    $tmuxArgs = @('-S', $socketPath)
    $socketLabel = "socket path '$socketPath'"
}

$result = List-Sessions $socketLabel $tmuxArgs
exit $result
