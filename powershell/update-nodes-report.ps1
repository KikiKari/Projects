#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "3236b6217bf861ac2333253bb8d2bb2ababf0776d33c2d3ecea9be71091714d8", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "powershell"}
# update-nodes-report.js — portiert nach powershell
# Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

# Pfade
$dashboardPath = [System.IO.Path]::GetFullPath(
    [System.IO.Path]::Combine($PSScriptRoot, '../dashboards/nodes-overview.md')
)

# Farbcodes für Konsole
$C = @{
    Green  = "$([char]27)[32m"
    Yellow = "$([char]27)[33m"
    Red    = "$([char]27)[31m"
    Blue   = "$([char]27)[34m"
    Reset  = "$([char]27)[0m"
}

function Get-NodeStatus {
    try {
        $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
        $startInfo.FileName = 'openclaw'
        $startInfo.UseShellExecute = $false
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true
        $startInfo.ArgumentList.Add('nodes')
        $startInfo.ArgumentList.Add('status')
        $startInfo.ArgumentList.Add('--json')

        $process = [System.Diagnostics.Process]::new()
        $process.StartInfo = $startInfo

        if (-not $process.Start()) {
            throw 'Der Prozess konnte nicht gestartet werden.'
        }

        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        $process.WaitForExit()

        $output = $stdoutTask.GetAwaiter().GetResult()
        $errorOutput = $stderrTask.GetAwaiter().GetResult()

        if ($process.ExitCode -ne 0) {
            $message = "Command failed: openclaw nodes status --json"
            if (-not [string]::IsNullOrWhiteSpace($errorOutput)) {
                $message += "`n$errorOutput"
            }
            throw $message
        }

        return ,(ConvertFrom-Json -InputObject $output -AsHashtable)
    }
    catch {
        [Console]::Error.WriteLine("$($C.Red)❌ Fehler beim Abrufen des Node-Status:$($C.Reset) $($_.Exception.Message)")
        return ,@()
    }
}

function Format-GermanDate {
    param(
        [Parameter(Mandatory)]
        [System.DateTime] $Date
    )

    return $Date.ToString('dd.MM.yyyy, HH:mm:ss', [System.Globalization.CultureInfo]::GetCultureInfo('de-DE'))
}

function Get-NodeLastCheck {
    param(
        [Parameter(Mandatory)]
        $Node
    )

    if (-not $Node.ContainsKey('lastSeen')) {
        return 'Invalid Date'
    }

    try {
        if ($null -eq $Node['lastSeen']) {
            $seconds = 0.0
        }
        else {
            $seconds = [double]::Parse(
                [string]$Node['lastSeen'],
                [System.Globalization.CultureInfo]::InvariantCulture
            )
        }

        $milliseconds = [long][Math]::Truncate($seconds * 1000)
        $utcDate = [DateTimeOffset]::FromUnixTimeMilliseconds($milliseconds)
        return Format-GermanDate -Date $utcDate.LocalDateTime
    }
    catch {
        return 'Invalid Date'
    }
}

function Update-Dashboard {
    param(
        [AllowNull()]
        [object[]] $Nodes
    )

    $berlinTimeZone = [System.TimeZoneInfo]::FindSystemTimeZoneById('Europe/Berlin')
    $now = Format-GermanDate -Date ([System.TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $berlinTimeZone))

    # Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
    $nodeConfig = [ordered]@{
        '1' = @{ name = 'Gateway';       os = 'Ubuntu 22.04'; ip = '152.53.145.65'; wg = '10.10.0.1'; tunnel = '–'; mode = 'Gateway' }
        '2' = @{ name = 'Netcup Server'; os = 'Ubuntu 22.04'; ip = '78.46.123.10';  wg = '10.10.0.2'; tunnel = '–'; mode = 'Node' }
        '3' = @{ name = 'xNetX VPS';     os = 'Debian 11';    ip = '5.45.105.20';   wg = '–';        tunnel = 'Port 18794'; mode = 'Node' }
        '4' = @{ name = 'Webhosting';    os = 'Shared Linux'; ip = '–';              wg = '–';        tunnel = '–'; mode = '–' }
        '5' = @{ name = 'Redmi Note 11'; os = 'Android';      ip = '–';              wg = '10.10.0.5'; tunnel = '–'; mode = 'Node' }
        '6' = @{ name = 'Lenovo (Win)';  os = 'Windows 11';   ip = '–';              wg = '–';        tunnel = '–'; mode = 'Node' }
    }

    $rows = [System.Collections.Generic.List[string]]::new()

    foreach ($nodeId in $nodeConfig.Keys) {
        $cfg = $nodeConfig[$nodeId]
        $node = $null
        $namePrefix = ($cfg.name -split ' ')[0]

        foreach ($candidate in $Nodes) {
            if ($null -eq $candidate) {
                continue
            }

            $matchesId = $false
            if ($candidate.ContainsKey('nodeId') -and $candidate['nodeId'] -is [string]) {
                $matchesId = [string]::Equals(
                    $candidate['nodeId'],
                    $nodeId,
                    [System.StringComparison]::Ordinal
                )
            }

            $matchesName = $false
            if ($candidate.ContainsKey('name') -and $candidate['name'] -is [string]) {
                $matchesName = $candidate['name'].Contains($namePrefix, [System.StringComparison]::Ordinal)
            }

            if ($matchesId -or $matchesName) {
                $node = $candidate
                break
            }
        }

        if ($null -ne $node) {
            $statusVPN = if ($node['status'] -ceq 'paired') { '✅' } else { '🔴' }
        }
        else {
            $statusVPN = '⚠️'
        }

        $statusSSH = if ($cfg.tunnel -cne '–') { '✅' } else { '❌' }

        if ($nodeId -in @('2', '3')) {
            $sshKey = '❌ (Pending)'
        }
        elseif ($nodeId -ceq '1') {
            $sshKey = 'Local (id_ed25519)'
        }
        else {
            $sshKey = '❌'
        }

        $lastCheck = if ($null -ne $node) {
            Get-NodeLastCheck -Node $node
        }
        else {
            '–'
        }

        $rows.Add("| $nodeId    | $($cfg.name) | $($cfg.os) | $($cfg.ip) | $($cfg.mode)       | $($cfg.wg)             | $($cfg.tunnel) | $statusVPN | $statusSSH | $sshKey | $lastCheck |")
    }

    $contentLines = @(
        '# Nodes Overview (Network Status)'
        ''
        '| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |'
        '|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|'
        $rows.ToArray()
        ''
        '> 💡 **Legende:** '
        '> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes'
        '> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)'
        '> - **StatusVPN**: Verbunden über OpenClaw/WireGuard'
        '> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv'
        '> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist'
        "> - Letzter Stand: **$now CET**"
        ''
        '*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*'
    )
    $content = $contentLines -join "`n"

    try {
        [System.IO.File]::WriteAllText(
            $dashboardPath,
            $content,
            [System.Text.UTF8Encoding]::new($false)
        )
        Write-Host "$($C.Green)✅ Dashboard aktualisiert:$($C.Reset) $dashboardPath"
    }
    catch {
        [Console]::Error.WriteLine("$($C.Red)❌ Fehler beim Schreiben der Datei:$($C.Reset) $($_.Exception.Message)")
    }
}

# Hauptausführung
Write-Host "$($C.Blue)🔄 Aktualisiere Nodes-Übersicht...$($C.Reset)"
$nodes = Get-NodeStatus
Update-Dashboard -Nodes $nodes
