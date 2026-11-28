#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "ab36c69cc1a975b52e463f4c3025dead17980e347c8fc618a7302eff5a93926c", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "powershell"}
# setup-xvfb-node2.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
# auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Xvfb Setup für Node 2 (Netcup VPS)
# Erstellt: 2026-04-09

Write-Host "=== Xvfb + Chromium Setup für Node 2 ==="

# Update & Install
Write-Host "Updating package list..."
& sudo apt-get update
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to update package list"
    exit 1
}

Write-Host "Installing packages..."
$packages = @(
    "xvfb"
    "chromium-browser"
    "chromium-chromedriver"
    "fonts-liberation"
    "libappindicator3-1"
    "libasound2"
    "libatk-bridge2.0-0"
    "libatk1.0-0"
    "libcups2"
    "libgtk-3-0"
    "libnspr4"
    "libnss3"
    "libxss1"
    "xdg-utils"
)

& sudo apt-get install -y $packages
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to install packages"
    exit 1
}

# Xvfb Systemd Service erstellen
$xvfbServiceContent = @'
[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=openclaw
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
'@

Write-Host "Creating Xvfb systemd service..."
$xvfbServiceContent | sudo tee /etc/systemd/system/xvfb.service > $null
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to create xvfb service file"
    exit 1
}

# Service aktivieren
Write-Host "Reloading systemd and enabling Xvfb service..."
& sudo systemctl daemon-reload
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to reload systemd"
    exit 1
}

& sudo systemctl enable xvfb
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to enable xvfb service"
    exit 1
}

& sudo systemctl start xvfb
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to start xvfb service"
    exit 1
}

Write-Host "=== Xvfb läuft auf DISPLAY :99 ==="

Write-Host "Chromium Version:"
$chromiumVersion = & chromium-browser --version
if ($LASTEXITCODE -eq 0) {
    Write-Host $chromiumVersion
} else {
    Write-Host "Chromium nicht gefunden"
}

Write-Host "=== Setup abgeschlossen ==="
