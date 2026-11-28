#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "01f3ab6561391b5c39401567b6b95301becefb644f6e432c0b2c03c9b1c55a8b", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "powershell"}
# sync-local.sh — portiert nach powershell
# Quelle: shell, Onboarding@main:scripts/sync-local.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# PowerShell-Äquivalent zu sync-local.sh — inkrementeller Git-Sync für den Dev-Stack.
# Nutzung: scripts/sync-local.ps1 [-Branch <string>] [-Interval <int>] [-Once]

param(
    [string]$Branch = "claude/onboarding-persistent-sandbox-vjfmcx",
    [int]$Interval = 20,
    [switch]$Once
)

$ErrorActionPreference = "Stop"
$COMPOSE_FILE = "docker-compose.dev.yml"

function Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "HH:mm:ss"
    Write-Host "[$timestamp] $Message"
}

function Compose {
    param([string[]]$Arguments)
    $result = docker compose -f $COMPOSE_FILE @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) {
        Log "WARNUNG: docker compose $($Arguments -join ' ') fehlgeschlagen"
    }
    return $result
}

Set-Location (Join-Path $PSScriptRoot "..")

$current = git rev-parse --abbrev-ref HEAD
if ($current -ne $Branch) {
    Log "Wechsle von '$current' auf '$Branch' …"
    git fetch origin $Branch
    try {
        git switch $Branch 2>$null
    } catch {
        git switch -c $Branch --track "origin/$Branch"
    }
}

Log "Sync aktiv: origin/$Branch -> $PWD (Intervall ${Interval}s, Compose: $COMPOSE_FILE)"

while ($true) {
    try {
        git fetch origin $Branch --quiet
        if ($LASTEXITCODE -ne 0) {
            throw "Git fetch failed"
        }
        
        $local_rev = git rev-parse HEAD
        $remote_rev = git rev-parse "origin/$Branch"
        
        if ($local_rev -ne $remote_rev) {
            $isAncestor = git merge-base --is-ancestor "$local_rev" "$remote_rev"
            if ($LASTEXITCODE -ne 0) {
                Log "ACHTUNG: Lokaler Stand von origin/$Branch abgewichen — kein automatischer Merge, bitte manuell auflösen."
            } else {
                $changed = git diff --name-only "$local_rev..$remote_rev"
                git merge --ff-only "$remote_rev" --quiet
                
                $shortLocal = $local_rev.Substring(0, 7)
                $shortRemote = $remote_rev.Substring(0, 7)
                $fileCount = ($changed | Measure-Object).Count
                Log "Aktualisiert $shortLocal -> $shortRemote ($fileCount Datei(en))"
                
                $needs_none = $true
                if ($changed -contains $COMPOSE_FILE) {
                    Log "Compose-Datei geändert — erzeuge Dev-Stack neu …"
                    Compose up -d
                    $needs_none = $false
                }
                
                $backendChanged = $changed | Where-Object { 
                    $_ -match "^backend/(Dockerfile|requirements.*\.txt)$" 
                }
                if ($backendChanged) {
                    Log "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …"
                    Compose up -d --build backend
                    $needs_none = $false
                }
                
                $frontendChanged = $changed | Where-Object { 
                    $_ -match "^(package\.json|package-lock\.json)$" 
                }
                if ($frontendChanged) {
                    Log "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …"
                    Compose restart frontend
                    $needs_none = $false
                }
                
                if ($needs_none) {
                    Log "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig."
                }
            }
        }
    } catch {
        Log "Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in ${Interval}s"
    }
    
    if ($Once) {
        break
    }
    Start-Sleep -Seconds $Interval
}
