#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "07be84d888c1adc02f56d46c790b82c11c471dfcb34fc696a975a0e5a576ac45", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "lua"}
-- sandbox-vpn.sh — portiert nach lua
-- Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
-- als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
-- Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.
--
-- Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
-- userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
-- Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.
--
-- Aufruf: scripts/sandbox-vpn.sh   (idempotent; No-op ohne Auth-Key/tailscale)

local function log(msg)
    print("[sandbox-vpn] " .. msg)
end

-- Hilfsfunktion zum Lesen einer Datei
local function read_file(path)
    local file = io.open(path, "r")
    if not file then return nil end
    local content = file:read("*all")
    file:close()
    return content
end

-- Hilfsfunktion zum Ausführen von Kommandos
local function execute_command(cmd)
    local handle = io.popen(cmd .. " 2>/dev/null", "r")
    if not handle then return nil, "Failed to execute command" end
    local result = handle:read("*a")
    local success, _, code = handle:close()
    return result, success and code or -1
end

-- Hilfsfunktion zum Prüfen, ob ein Kommando existiert
local function command_exists(cmd)
    local _, code = os.execute("command -v " .. cmd .. " >/dev/null 2>&1")
    return code == 0
end

-- Auth-Key aus .env lesen (ohne die gesamte .env zu sourcen)
local KEY = ""
local env_content = read_file(".env")
if env_content then
    for line in env_content:gmatch("[^\r\n]+") do
        local key = line:match('^TAILSCALE_AUTH_KEY="(.*)"')
        if key then
            KEY = key
            break
        end
    end
end

if KEY == "" then 
    log("kein TAILSCALE_AUTH_KEY in .env — überspringe VPN") 
    os.exit(0)
end

-- Tailscale installieren, falls nicht vorhanden
if not command_exists("tailscale") then
    log("installiere Tailscale …")
    local success = os.execute('curl -fsSL https://tailscale.com/install.sh | sh >/dev/null 2>&1')
    if not success then
        log("WARNUNG: Tailscale-Install fehlgeschlagen")
        os.exit(0)
    end
end

-- tailscaled im userspace-Modus starten (SOCKS5 + HTTP-Proxy für Tailnet-Egress)
local _, status_code = execute_command("tailscale status")
if status_code ~= 0 then
    log("starte tailscaled (userspace, SOCKS5 localhost:1055) …")
    
    -- Erstelle Verzeichnis
    os.execute("mkdir -p /var/lib/tailscale")
    
    -- Starte tailscaled im Hintergrund
    os.execute([[nohup tailscaled --tun=userspace-networking \
        --socks5-server=localhost:1055 \
        --outbound-http-proxy-listen=localhost:1056 \
        --statedir=/var/lib/tailscale >/tmp/tailscaled.log 2>&1 &]])
    
    -- Warte etwas
    os.execute("sleep 4")
end

-- Ins Tailnet, mit Tailscale-SSH aktiviert
local status_output, _ = execute_command("tailscale status")
if not status_output or not status_output:find("claude%-sandbox") then
    log("tailscale up (hostname=claude-sandbox, --ssh) …")
    local success = os.execute(string.format(
        'tailscale up --authkey="%s" --hostname=claude-sandbox --ssh --accept-routes >/dev/null 2>&1', 
        KEY))
    if not success then
        log("WARNUNG: tailscale up fehlgeschlagen")
    end
else
    os.execute("tailscale set --ssh >/dev/null 2>&1")
end

_, status_code = execute_command("tailscale status")
if status_code == 0 then
    local ip_output = execute_command("tailscale ip -4 2>/dev/null")
    local IP = "?"
    if ip_output then
        IP = ip_output:match("[^\n]*") or "?"
    end
    log("im Tailnet: claude-sandbox " .. IP .. " · SSH aktiv · SOCKS5 localhost:1055")
end

os.exit(0)
