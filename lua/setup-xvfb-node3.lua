#!/usr/bin/lua
-- abstraction-provenance: {"artifact_sha256": "3788a211ef1f840f3a6a20710604c0e92b2c03895622cab7ca28fa55791788ee", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "lua"}
-- setup-xvfb-node3.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
-- auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Xvfb Setup für Node 3 (xNetX VPS)
-- Erstellt: 2026-04-09
-- Hinweis: Altes VNC-Setup wird entfernt

local function execute_command(command)
    local handle = io.popen(command)
    local result = handle:read("*a")
    local success, _, exit_code = handle:close()
    return result, success, exit_code
end

local function print_separator()
    print("========================================")
end

print("=== Xvfb + Chromium Setup für Node 3 ===")
print("=== Entferne altes VNC-Setup ===")

-- Altes VNC stoppen & entfernen (falls vorhanden)
execute_command("sudo systemctl stop vncserver@* 2>/dev/null || true")
execute_command("sudo systemctl disable vncserver@* 2>/dev/null || true")
execute_command("sudo apt-get remove -y tightvncserver tigervnc-standalone-server 2>/dev/null || true")
execute_command("sudo rm -rf ~/.vnc /tmp/.X11-unix/X*")

print("=== Installiere Xvfb + Chromium ===")

-- Update & Install
execute_command("sudo apt-get update")
execute_command([[
sudo apt-get install -y \
    xvfb \
    chromium \
    chromium-driver \
    fonts-liberation \
    libappindicator3-1 \
    libasound2 \
    libatk-bridge2.0-0 \
    libatk1.0-0 \
    libcups2 \
    libgtk-3-0 \
    libnspr4 \
    libnss3 \
    libxss1 \
    xdg-utils
]])

-- Xvfb Systemd Service erstellen
local service_content = [[
[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
]]

local file = io.open("/etc/systemd/system/xvfb.service", "w")
if file then
    file:write(service_content)
    file:close()
else
    print("Fehler beim Schreiben der Service-Datei")
    os.exit(1)
end

-- Service aktivieren
execute_command("sudo systemctl daemon-reload")
execute_command("sudo systemctl enable xvfb")
execute_command("sudo systemctl start xvfb")

print("=== Xvfb läuft auf DISPLAY :99 ===")
print("Chromium Version:")

local chromium_version, success = execute_command("chromium --version")
if success and chromium_version ~= "" then
    print(chromium_version)
else
    print("Chromium nicht gefunden")
end

print("=== Setup abgeschlossen ===")
print("=== Altes VNC-Setup wurde entfernt ===")
