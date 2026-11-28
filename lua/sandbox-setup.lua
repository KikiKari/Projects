#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "e5887b98ef6812bb4d4348aa6e7702450e3a07c121e5955aa86bd9c9ab550d0c", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "lua"}
-- sandbox-setup.sh — portiert nach lua
-- Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local SKIP_HEAVY = arg[1] == "--skip-heavy" and 1 or 0

local function dirname(path)
  local dir = path:match("(.+)/")
  return dir or "."
end

local script_dir = dirname(debug.getinfo(1).source:sub(2))
package.path = script_dir .. "/?.lua;" .. package.path

local function log(msg)
  print("[sandbox-setup] " .. msg)
end

local function execute_command(cmd)
  local handle = io.popen(cmd .. " 2>/dev/null", "r")
  if not handle then return nil end
  local result = handle:read("*a")
  handle:close()
  return result and result:gsub("%s+$", "")
end

local function file_exists(name)
  local f = io.open(name, "r")
  if f ~= nil then
    io.close(f)
    return true
  else
    return false
  end
end

local function command_exists(cmd)
  return os.execute("command -v " .. cmd .. " >/dev/null 2>&1") == 0
end

log("Node-Dependencies (npm install) …")
if os.execute("npm install --no-audit --no-fund") ~= 0 then
  log("FEHLER: npm install fehlgeschlagen")
  os.exit(1)
end

log("Python-Dependencies (backend/requirements-dev.txt) …")
if os.execute("pip3 install --quiet -r backend/requirements-dev.txt") ~= 0 then
  log("FEHLER: pip install fehlgeschlagen")
  os.exit(1)
end

local APT_UPDATED = 0

local function apt_install(pkg, bin)
  if command_exists(bin) then
    local version_output = execute_command(bin .. " -version 2>&1 | head -1") or ""
    log(pkg .. " bereits vorhanden (" .. version_output .. ")")
    return true
  end
  
  log("Installiere " .. pkg .. " …")
  if APT_UPDATED == 0 then
    if os.execute("DEBIAN_FRONTEND=noninteractive apt-get update -qq") == 0 then
      APT_UPDATED = 1
    end
  end
  
  local result = os.execute("DEBIAN_FRONTEND=noninteractive apt-get install -y -qq " .. pkg .. " >/dev/null 2>&1")
  if result ~= 0 then
    log("WARNUNG: " .. pkg .. " konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt")
  end
  return result == 0
end

apt_install("ffmpeg", "ffmpeg")
apt_install("imagemagick", "convert")

if SKIP_HEAVY == 0 then
  apt_install("gimp", "gimp")
  apt_install("blender", "blender")
end

apt_install("xvfb", "Xvfb")
apt_install("x11-utils", "xdpyinfo")
apt_install("libnss3-tools", "certutil")

if not command_exists("google-chrome-stable") then
  log("Installiere Google Chrome Stable …")
  local tmpdeb = "/tmp/chrome.deb"
  local download_result = os.execute("curl -fsSL -o " .. tmpdeb .. " https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb")
  
  if download_result == 0 then
    local install_result = os.execute("DEBIAN_FRONTEND=noninteractive apt-get install -y -qq " .. tmpdeb .. " >/dev/null 2>&1")
    if install_result == 0 then
      local chrome_version = execute_command("google-chrome-stable --version 2>/dev/null")
      if chrome_version then
        log("Chrome installiert: " .. chrome_version)
      end
    else
      log("WARNUNG: Chrome-Installation fehlgeschlagen")
    end
  else
    log("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)")
  end
  
  os.remove(tmpdeb)
end

if command_exists("certutil") and file_exists("/root/.ccr/ca-bundle.crt") then
  os.execute("mkdir -p $HOME/.pki/nssdb")
  os.execute("certutil -d sql:$HOME/.pki/nssdb -N --empty-password 2>/dev/null || true")
  
  local cert_check = execute_command("certutil -d sql:$HOME/.pki/nssdb -L 2>/dev/null")
  if cert_check and not cert_check:find("ccr%-proxy%-ca") then
    local import_result = os.execute("certutil -d sql:$HOME/.pki/nssdb -A -t \"C,,\" -n ccr-proxy-ca -i /root/.ccr/ca-bundle.crt 2>/dev/null")
    if import_result == 0 then
      log("Proxy-CA in Chrome-NSS-Store importiert")
    end
  end
end

if file_exists("node_modules") and not file_exists("node_modules/playwright") then
  if command_exists("npm") then
    local result = os.execute("npm install --no-audit --no-fund --no-save playwright >/dev/null 2>&1")
    if result == 0 then
      log("Playwright (Node) installiert")
    else
      log("WARNUNG: Playwright-npm-Install fehlgeschlagen")
    end
  end
end

if os.execute("git rev-parse --is-inside-work-tree >/dev/null 2>&1") == 0 then
  local pwd = execute_command("pwd")
  if pwd then
    os.execute("git config credential.\"https://x-access-token@github.com\".helper \"!" .. pwd .. "/.claude/git-credential-pat.sh\"")
    os.execute("git remote set-url --push origin \"https://x-access-token@github.com/KikiKari/Onboarding.git\"")
    log("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)")
  end
end

if command_exists("dockerd") and os.execute("docker info >/dev/null 2>&1") ~= 0 then
  log("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …")
  os.execute("mkdir -p /etc/docker")
  if not file_exists("/etc/docker/daemon.json") then
    local daemon_file = io.open("/etc/docker/daemon.json", "w")
    if daemon_file then
      daemon_file:write('{"registry-mirrors":["https://mirror.gcr.io"]}')
      daemon_file:close()
    end
  end
  
  os.execute("(dockerd >/tmp/dockerd.log 2>&1 &)")
  
  for i = 1, 15 do
    if os.execute("docker info >/dev/null 2>&1") == 0 then
      break
    end
    os.execute("sleep 1")
  end
  
  if os.execute("docker info >/dev/null 2>&1") == 0 then
    log("Docker-Daemon laeuft")
  else
    log("WARNUNG: Docker-Daemon nicht gestartet")
  end
end

log("Fertig. Versionen:")
local node_version = execute_command("node --version")
if node_version then
  print("[sandbox-setup]   node " .. node_version)
end

local python_version = execute_command("python3 --version")
if python_version then
  print("[sandbox-setup]   " .. python_version)
end

if command_exists("ffmpeg") then
  local ffmpeg_version = execute_command("ffmpeg -version 2>/dev/null | head -1")
  if ffmpeg_version then
    print("[sandbox-setup]   " .. ffmpeg_version)
  end
end

if command_exists("convert") then
  local convert_version = execute_command("convert -version 2>/dev/null | head -1")
  if convert_version then
    print("[sandbox-setup]   " .. convert_version)
  end
end

if command_exists("gimp") then
  local gimp_version = execute_command("gimp --version 2>/dev/null | head -1")
  if gimp_version then
    print("[sandbox-setup]   " .. gimp_version)
  end
end

if command_exists("blender") then
  local blender_version = execute_command("blender --version 2>/dev/null | head -1")
  if blender_version then
    print("[sandbox-setup]   " .. blender_version)
  end
end

os.exit(0)
