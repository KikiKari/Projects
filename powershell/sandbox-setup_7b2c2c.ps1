#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "9d93f3f25cab606dc4242c77170e6fa3f6fec567ba43dee797a9f524a392c96a", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "powershell"}
# sandbox-setup.sh — portiert nach powershell
# Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Provisioniert die Claude-Code-Sandbox (Remote-Umgebung) reproduzierbar:
  - Node-Dependencies (Frontend, npm)
  - Python-Dependencies (Backend inkl. pytest)
  - Medien-Tools: ffmpeg, ImageMagick, GIMP, Blender headless (apt) —
    Fehlschlag blockiert die Session nicht; --skip-heavy laesst GIMP/Blender aus
Idempotent: bereits Vorhandenes wird uebersprungen; der Container-Cache der
Umgebung macht die apt-Installation zum Einmal-Aufwand.
#>

param(
    [string]$SkipHeavy = ""
)

$ErrorActionPreference = "Stop"

$SKIP_HEAVY = if ($SkipHeavy -eq "--skip-heavy") { $true } else { $false }

Set-Location -Path (Join-Path $PSScriptRoot "..")

function Write-Log {
    param([string]$Message)
    Write-Host "[sandbox-setup] $Message"
}

function Test-CommandExists {
    param([string]$Command)
    try {
        $null = Get-Command $Command -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

function Install-AptPackage {
    param(
        [string]$PackageName,
        [string]$BinaryName
    )

    if (Test-CommandExists $BinaryName) {
        try {
            $versionOutput = & $BinaryName --version 2>&1 | Select-Object -First 1
        }
        catch {
            $versionOutput = "unknown version"
        }
        Write-Log "$PackageName bereits vorhanden ($versionOutput)"
        return
    }

    Write-Log "Installiere $PackageName ..."
    
    # Update apt if not done yet
    if (-not (Get-Variable -Name APT_UPDATED -ValueOnly -ErrorAction SilentlyContinue)) {
        $env:DEBIAN_FRONTEND = "noninteractive"
        apt-get update -qq
        Set-Variable -Name APT_UPDATED -Value 1 -Scope Script
    }

    $env:DEBIAN_FRONTEND = "noninteractive"
    try {
        $output = apt-get install -y -qq $PackageName 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Log "WARNUNG: $PackageName konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt"
        }
    }
    catch {
        Write-Log "WARNUNG: $PackageName konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt"
    }
}

Write-Log "Node-Dependencies (npm install) ..."
try {
    npm install --no-audit --no-fund
    if ($LASTEXITCODE -ne 0) {
        Write-Log "FEHLER: npm install fehlgeschlagen"
        exit 1
    }
}
catch {
    Write-Log "FEHLER: npm install fehlgeschlagen"
    exit 1
}

Write-Log "Python-Dependencies (backend/requirements-dev.txt) ..."
try {
    pip3 install --quiet -r backend/requirements-dev.txt
    if ($LASTEXITCODE -ne 0) {
        Write-Log "FEHLER: pip install fehlgeschlagen"
        exit 1
    }
}
catch {
    Write-Log "FEHLER: pip install fehlgeschlagen"
    exit 1
}

Install-AptPackage "ffmpeg" "ffmpeg"
Install-AptPackage "imagemagick" "convert"

if (-not $SKIP_HEAVY) {
    Install-AptPackage "gimp" "gimp"
    Install-AptPackage "blender" "blender"
}

# Visual QA tools
Install-AptPackage "xvfb" "Xvfb"
Install-AptPackage "x11-utils" "xdpyinfo"
Install-AptPackage "libnss3-tools" "certutil"

# Google Chrome installation
if (-not (Test-CommandExists "google-chrome-stable")) {
    Write-Log "Installiere Google Chrome Stable ..."
    $tempDeb = [System.IO.Path]::GetTempFileName()
    $tempDeb = $tempDeb -replace '\.tmp$', '.deb'
    
    try {
        Invoke-WebRequest -Uri "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" -OutFile $tempDeb -UseBasicParsing
        if (Test-Path $tempDeb) {
            $env:DEBIAN_FRONTEND = "noninteractive"
            apt-get install -y -qq $tempDeb 2>$null
            if ($LASTEXITCODE -eq 0) {
                try {
                    $chromeVersion = google-chrome-stable --version 2>$null
                    Write-Log "Chrome installiert: $chromeVersion"
                }
                catch {
                    Write-Log "Chrome installiert"
                }
            }
            else {
                Write-Log "WARNUNG: Chrome-Installation fehlgeschlagen"
            }
        }
        else {
            Write-Log "WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)"
        }
    }
    catch {
        Write-Log "WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)"
    }
    finally {
        if (Test-Path $tempDeb) {
            Remove-Item $tempDeb -Force
        }
    }
}

# Proxy-CA import into Chrome NSS store
if ((Test-CommandExists "certutil") -and (Test-Path "/root/.ccr/ca-bundle.crt")) {
    $nssdbPath = "$HOME/.pki/nssdb"
    New-Item -ItemType Directory -Path $nssdbPath -Force | Out-Null
    
    try {
        certutil -d sql:$nssdbPath -N --empty-password 2>$null
        $certList = certutil -d sql:$nssdbPath -L 2>$null
        if (-not ($certList -match "ccr-proxy-ca")) {
            certutil -d sql:$nssdbPath -A -t "C,," -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt 2>$null
            Write-Log "Proxy-CA in Chrome-NSS-Store importiert"
        }
    }
    catch {
        # Silent failure as this is optional
    }
}

# Playwright installation
if ((Test-Path "node_modules") -and (-not (Test-Path "node_modules/playwright"))) {
    if (Test-CommandExists "npm") {
        try {
            npm install --no-audit --no-fund --no-save playwright 2>$null
            if ($LASTEXITCODE -eq 0) {
                Write-Log "Playwright (Node) installiert"
            }
            else {
                Write-Log "WARNUNG: Playwright-npm-Install fehlgeschlagen"
            }
        }
        catch {
            Write-Log "WARNUNG: Playwright-npm-Install fehlgeschlagen"
        }
    }
}

# Git push configuration
try {
    $gitCheck = git rev-parse --is-inside-work-tree 2>$null
    if ($LASTEXITCODE -eq 0) {
        $scriptPath = (Get-Location).Path
        $credentialHelperScript = Join-Path $scriptPath ".claude/git-credential-pat.sh"
        
        git config credential."https://x-access-token@github.com".helper "!$credentialHelperScript"
        git remote set-url --push origin "https://x-access-token@github.com/KikiKari/Onboarding.git"
        Write-Log "Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)"
    }
}
catch {
    # Continue silently if git commands fail
}

# Docker daemon setup
if ((Test-CommandExists "dockerd") -and (-not (docker info >$null 2>$null))) {
    Write-Log "Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) ..."
    
    $dockerDir = "/etc/docker"
    if (-not (Test-Path $dockerDir)) {
        New-Item -ItemType Directory -Path $dockerDir -Force | Out-Null
    }
    
    $daemonJson = Join-Path $dockerDir "daemon.json"
    if (-not (Test-Path $daemonJson)) {
        '{"registry-mirrors":["https://mirror.gcr.io"]}' | Out-File -FilePath $daemonJson -Encoding UTF8
    }
    
    # Start docker daemon in background
    Start-Job -ScriptBlock {
        dockerd > /tmp/dockerd.log 2>&1
    } | Out-Null
    
    # Wait for docker to start
    for ($i = 1; $i -le 15; $i++) {
        try {
            docker info >$null 2>$null
            if ($LASTEXITCODE -eq 0) {
                break
            }
        }
        catch {}
        Start-Sleep -Seconds 1
    }
    
    try {
        docker info >$null 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Log "Docker-Daemon laeuft"
        }
        else {
            Write-Log "WARNUNG: Docker-Daemon nicht gestartet"
        }
    }
    catch {
        Write-Log "WARNUNG: Docker-Daemon nicht gestartet"
    }
}

Write-Log "Fertig. Versionen:"
try { node --version | ForEach-Object { Write-Log "  node $_" } } catch {}
try { python3 --version | ForEach-Object { Write-Log "  $_" } } catch {}
if (Test-CommandExists "ffmpeg") { try { ffmpeg -version 2>$null | Select-Object -First 1 | ForEach-Object { Write-Log "  $_" } } catch {} }
if (Test-CommandExists "convert") { try { convert -version 2>$null | Select-Object -First 1 | ForEach-Object { Write-Log "  $_" } } catch {} }
if (Test-CommandExists "gimp") { try { gimp --version 2>$null | Select-Object -First 1 | ForEach-Object { Write-Log "  $_" } } catch {} }
if (Test-CommandExists "blender") { try { blender --version 2>$null | Select-Object -First 1 | ForEach-Object { Write-Log "  $_" } } catch {} }

exit 0
