#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "daae50efcb029d33a2e23c28845caf8d9c9159ec03a1ac309e420d905f5651fb", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "powershell"}
# sandbox-vpn.sh — portiert nach powershell
# Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.

Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.

Aufruf: scripts/sandbox-vpn.ps1   (idempotent; No-op ohne Auth-Key/tailscale)
#>

$ErrorActionPreference = "Stop"
Set-Location -Path (Join-Path $PSScriptRoot "..")

function Log {
    param([string]$Message)
    Write-Host "[sandbox-vpn] $Message"
}

# Auth-Key aus .env lesen (ohne die gesamte .env zu sourcen)
$KEY = ""
if (Test-Path ".env") {
    $envContent = Get-Content ".env" | Where-Object { $_ -match '^TAILSCALE_AUTH_KEY="' }
    if ($envContent) {
        $KEY = $envContent -replace '^TAILSCALE_AUTH_KEY="(.*)"$', '$1'
    }
}
if ([string]::IsNullOrWhiteSpace($KEY)) {
    Log "kein TAILSACLE_AUTH_KEY in .env — überspringe VPN"
    exit 0
}

# Tailscale installieren, falls nicht vorhanden
if (!(Get-Command tailscale -ErrorAction SilentlyContinue)) {
    # Prüfe, ob winget verfügbar ist
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Log "installiere Tailscale …"
        try {
            winget install --id Tailscale.Tailscale --silent
        } catch {
            Log "WARNUNG: Tailscale-Install fehlgeschlagen"
            exit 0
        }
    } else {
        Log "WARNUNG: Tailscale nicht gefunden und winget nicht verfügbar"
        exit 0
    }
}

# tailscaled im userspace-Modus starten (SOCKS5 + HTTP-Proxy für Tailnet-Egress)
$tailscaleStatus = tailscale status 2>$null
if ($LASTEXITCODE -ne 0) {
    Log "starte tailscaled (userspace, SOCKS5 localhost:1055) …"
    
    # Erstelle das Verzeichnis für Tailscale State
    $stateDir = "C:\ProgramData\Tailscale"
    if (!(Test-Path $stateDir)) {
        New-Item -ItemType Directory -Path $stateDir -Force > $null
    }
    
    # Starte tailscaled im Hintergrund
    $job = Start-Job {
        $env:USERPROFILE = $using:stateDir
        & tailscaled --tun=userspace-networking `
                     --socks5-server=localhost:1055 `
                     --outbound-http-proxy-listen=localhost:1056 `
                     --statedir=$using:stateDir 2>&1 | Out-File -FilePath "$env:TEMP\tailscaled.log" -Append
    }
    
    Start-Sleep -Seconds 4
}

# Ins Tailnet, mit Tailscale-SSH aktiviert
$tailscaleOutput = tailscale status 2>$null
if ($LASTEXITCODE -eq 0 -and $tailscaleOutput -like "*claude-sandbox*") {
    tailscale set --ssh >$null 2>&1
} else {
    Log "tailscale up (hostname=claude-sandbox, --ssh) …"
    tailscale up --authkey="$KEY" --hostname=claude-sandbox --ssh --accept-routes >$null 2>&1
    if ($LASTEXITCODE -ne 0) {
        Log "WARNUNG: tailscale up fehlgeschlagen"
    }
}

$tailscaleStatusCheck = tailscale status >$null 2>&1
if ($LASTEXITCODE -eq 0) {
    $ip = (tailscale ip -4 2>$null) -split "`n" | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace($ip)) { $ip = "?" }
    Log "im Tailnet: claude-sandbox $ip · SSH aktiv · SOCKS5 localhost:1055"
}

exit 0
