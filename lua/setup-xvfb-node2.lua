#!/usr/bin/lua
-- abstraction-provenance: {"artifact_sha256": "5209ad6396e8eee71be3e26be9b70e6240fb48ad3e6a1fe4975ef19120d2b02b", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "lua"}
-- setup-xvfb-node2.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
-- auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Xvfb Setup für Node 2 (Netcup VPS)
-- Erstellt: 2026-04-09

local function execute_command(command)
    local handle = io.popen(command)
    local result = handle:read("*a")
    local success, _, exit_code = handle:close()
    return result, exit_code
end

local function write_file(filename, content)
    local file = io.open(filename, "w")
    if file then
        file:write(content)
        file:close()
        return true
    else
        return false
    end
end

print("=== Xvfb + Chromium Setup für Node 2 ===")

-- Update & Install
os.execute("sudo apt-get update")
local packages = {
    "xvfb",
    "chromium-browser",
    "chromium-chromedriver",
    "fonts-liberation",
    "libappindicator3-1",
    "libasound2",
    "libatk-bridge2.0-0",
    "libatk1.0-0",
    "libcups2",
    "libgtk-3-0",
    "libnspr4",
    "libnss3",
    "libxss1",
    "xdg-utils"
}

local install_cmd = "sudo apt-get install -y "
for i, package in ipairs(packages) do
    install_cmd = install_cmd .. package
    if i < #packages then
        install_cmd = install_cmd .. " "
    end
end

os.execute(install_cmd)

-- Xvfb Systemd Service erstellen
local service_content = [[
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
]]

if not write_file("/tmp/xvfb.service", service_content) then
    print("Fehler beim Schreiben der Service-Datei")
    os.exit(1)
end

os.execute("sudo mv /tmp/xvfb.service /etc/systemd/system/xvfb.service")

-- Service aktivieren
os.execute("sudo systemctl daemon-reload")
os.execute("sudo systemctl enable xvfb")
os.execute("sudo systemctl start xvfb")

print("=== Xvfb läuft auf DISPLAY :99 ===")
print("Chromium Version:")

local chromium_version, exit_code = execute_command("chromium-browser --version")
if exit_code == 0 then
    print(chromium_version)
else
    print("Chromium nicht gefunden")
end

print("=== Setup abgeschlossen ===")
