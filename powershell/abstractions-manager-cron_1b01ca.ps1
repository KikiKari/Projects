#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "a9e2cf3542477d5bc23fb39aadb0d7b86b0e735274436bbba3248639d0a66d04", "source_sha256": "1b01ca0f5943b16d3905faf557953600ee54f15ecf1dc18c1461585eba94d376", "target_language": "powershell"}
# abstractions-manager-cron.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/abstractions-manager-cron.sh
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$env:PATH = '/home/openclaw/.local/bin:/usr/local/bin:/usr/bin:/bin'

# .env einlesen und alle Variablen exportieren
$envFile = '/home/openclaw/.openclaw/.env'
if (Test-Path -LiteralPath $envFile) {
    foreach ($line in Get-Content -LiteralPath $envFile) {
        $trimmed = $line.Trim()
        if ($trimmed -eq '' -or $trimmed.StartsWith('#')) { continue }
        if ($trimmed -match '^(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
            $name = $Matches[1]
            $value = $Matches[2].Trim()
            if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
                $value = $value.Substring(1, $value.Length - 2)
            }
            Set-Item -Path "Env:$name" -Value $value
        }
    }
}

if (-not $env:OPENROUTER_API_KEY) {
    [Console]::Error.WriteLine('OPENROUTER_API_KEY fehlt')
    exit 1
}

if (-not $env:GITHUB_TOKEN) {
    if ($env:GH_TOKEN) {
        $env:GITHUB_TOKEN = $env:GH_TOKEN
    } elseif ($env:GH_ACCESS_TOKEN) {
        $env:GITHUB_TOKEN = $env:GH_ACCESS_TOKEN
    } else {
        $env:GITHUB_TOKEN = ''
    }
}

$lockPath = '/home/openclaw/.openclaw/locks/abstractions-manager.lock'
$pythonPath = '/usr/bin/python3'
$scriptPath = '/home/openclaw/.openclaw/workspace/skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py'

$lockStream = $null
try {
    $lockStream = [System.IO.File]::Open(
        $lockPath,
        [System.IO.FileMode]::OpenOrCreate,
        [System.IO.FileAccess]::ReadWrite,
        [System.IO.FileShare]::None
    )
} catch {
    # Sperre wird bereits gehalten -> nonblock: sofort beenden
    exit 1
}

try {
    & $pythonPath $scriptPath @args
    $exitCode = $LASTEXITCODE
} finally {
    if ($null -ne $lockStream) { $lockStream.Dispose() }
}

exit $exitCode
