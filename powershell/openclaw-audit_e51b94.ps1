#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "59beb8e74411d6ecd840674a6cc9c596029a45c35193cd94abbd7414e8c8e7b7", "source_sha256": "e51b94641336291974fe14bf4bb7299a75ec7dcce49e1d413282c8043e9f09f1", "target_language": "powershell"}
# openclaw-audit.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/openclaw-audit.sh
# auch in: OpenClaw@gateway2:scripts/openclaw-audit.sh
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

# OpenClaw read-only audit/diagnostic sweep
# Output: openclaw-audit-YYYY-MM-DD.log in the same directory as this script

$ErrorActionPreference = 'Continue'

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).ProviderPath }
$DateStamp = Get-Date -Format 'yyyy-MM-dd'
$Out = Join-Path $ScriptDir "openclaw-audit-$DateStamp.log"

$OC = @('openclaw', '--no-color')

function Get-IsoTimestamp {
    (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
}

$HostName = $env:COMPUTERNAME
try { $HostName = [System.Net.Dns]::GetHostName() } catch { }

$UserName = [Environment]::UserName
if ($env:USERDOMAIN) { $UserName = "$env:USERDOMAIN\$env:USERNAME" }

$Version = 'unknown'
try {
    $v = & openclaw --version 2>$null
    if ($LASTEXITCODE -eq 0 -and $v) {
        $Version = ($v | Out-String).Trim()
    }
}
catch { }

Set-Content -LiteralPath $Out -Encoding utf8NoBOM -Value @(
    '================================================================'
    'OpenClaw audit run'
    "Started:  $(Get-IsoTimestamp)"
    "Host:     $HostName"
    "User:     $UserName"
    "Version:  $Version"
    "Output:   $Out"
    '================================================================'
)

function Invoke-AuditCommand {
    param(
        [Parameter(Mandatory, Position = 0)][string]$Title,
        [Parameter(Mandatory, Position = 1)][string[]]$Command
    )

    Add-Content -LiteralPath $Out -Encoding utf8NoBOM -Value @(
        ''
        '----------------------------------------------------------------'
        "### $Title"
        "### `$ $($Command -join ' ')"
        "### $(Get-IsoTimestamp)"
        '----------------------------------------------------------------'
    )

    $exe = $Command[0]
    $exeArgs = @($Command | Select-Object -Skip 1)

    $rc = 0
    $text = ''
    try {
        $global:LASTEXITCODE = 0
        $text = (& $exe @exeArgs 2>&1 | Out-String)
        $rc = $LASTEXITCODE
    }
    catch {
        $text = $_.Exception.Message
        $rc = 127
    }

    $text = $text.TrimEnd("`r", "`n")
    if ($text) {
        Add-Content -LiteralPath $Out -Encoding utf8NoBOM -Value $text
    }
    Add-Content -LiteralPath $Out -Encoding utf8NoBOM -Value "[exit: $rc]"
}

Invoke-AuditCommand 'tasks audit --severity error' ($OC + @('tasks', 'audit', '--severity', 'error'))
Invoke-AuditCommand 'secrets audit'                ($OC + @('secrets', 'audit'))
Invoke-AuditCommand 'security audit'               ($OC + @('security', 'audit'))
Invoke-AuditCommand 'plugins doctor'               ($OC + @('plugins', 'doctor'))
Invoke-AuditCommand 'plugins deps'                 ($OC + @('plugins', 'deps'))
Invoke-AuditCommand 'plugins registry'             ($OC + @('plugins', 'registry'))
Invoke-AuditCommand 'skills check'                 ($OC + @('skills', 'check'))
Invoke-AuditCommand 'hooks check'                  ($OC + @('hooks', 'check'))
Invoke-AuditCommand 'gateway status --deep'        ($OC + @('gateway', 'status', '--deep'))
Invoke-AuditCommand 'channels status --probe'      ($OC + @('channels', 'status', '--probe'))
Invoke-AuditCommand 'memory status --deep'         ($OC + @('memory', 'status', '--deep'))
Invoke-AuditCommand 'sessions --all-agents'        ($OC + @('sessions', '--all-agents'))
Invoke-AuditCommand 'tasks list'                   ($OC + @('tasks', 'list'))
Invoke-AuditCommand 'cron list'                    ($OC + @('cron', 'list'))

Add-Content -LiteralPath $Out -Encoding utf8NoBOM -Value @(
    ''
    '================================================================'
    "Audit complete: $(Get-IsoTimestamp)"
    '================================================================'
)

Write-Output "Audit complete. Output: $Out"
