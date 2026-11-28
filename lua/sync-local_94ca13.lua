#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "7f0ed2e21b1e4cab6f3232f5e88f0f7b962b2d1da93b515e52aacf2b297120ca", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "lua"}
-- sync-local.sh — portiert nach lua
-- Quelle: shell, Onboarding@main:scripts/sync-local.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Lua-Äquivalent zu sync-local.ps1 — inkrementeller Git-Sync für den Dev-Stack.
-- Nutzung: scripts/sync-local.lua [--branch <name>] [--interval <s>] [--once]

local function split(str, sep)
  local res = {}
  for part in string.gmatch(str, "[^"..sep.."]+") do
    table.insert(res, part)
  end
  return res
end

local function trim(s)
  return s:match("^%s*(.-)%s*$")
end

local function read_file(path)
  local file = io.open(path, "r")
  if not file then return nil end
  local content = file:read("*a")
  file:close()
  return content
end

local function which(cmd)
  local handle = io.popen("which " .. cmd .. " 2>/dev/null")
  local result = handle:read("*l")
  handle:close()
  return result ~= nil and result or nil
end

local function execute(cmd, quiet)
  local full_cmd = cmd .. (quiet and " >/dev/null 2>&1" or "")
  local success, _, code = os.execute(full_cmd)
  return success and code == 0 or false
end

local function log(msg)
  print(string.format("[%s] %s", os.date("%H:%M:%S"), msg))
end

local function compose(...)
  local args = {...}
  local cmd = "docker compose -f " .. COMPOSE_FILE .. " " .. table.concat(args, " ")
  local success = execute(cmd, true)
  if not success then
    log("WARNUNG: docker compose " .. table.concat(args, " ") .. " fehlgeschlagen")
  end
  return success
end

local BRANCH = "claude/onboarding-persistent-sandbox-vjfmcx"
local INTERVAL = 20
local COMPOSE_FILE = "docker-compose.dev.yml"
local ONCE = false

local args = {...}
local i = 1
while i <= #args do
  local arg = args[i]
  if arg == "--branch" then
    BRANCH = args[i + 1]
    i = i + 2
  elseif arg == "--interval" then
    INTERVAL = tonumber(args[i + 1])
    i = i + 2
  elseif arg == "--once" then
    ONCE = true
    i = i + 1
  else
    print("Unbekannte Option: " .. arg)
    os.exit(1)
  end
end

-- Change directory to script's parent directory
local script_path = debug.getinfo(1).source:sub(2)
local script_dir = script_path:match("(.*/)")
if script_dir then
  local dir_parts = split(script_dir, "/")
  local parent_dir = ""
  for j = 1, #dir_parts - 2 do
    parent_dir = parent_dir .. dir_parts[j] .. "/"
  end
  if parent_dir == "" then parent_dir = ".." else parent_dir = parent_dir .. ".." end
  os.execute("cd " .. parent_dir)
end

-- Check if required commands exist
if not which("git") then
  print("Git ist nicht installiert.")
  os.exit(1)
end

if not which("docker") then
  print("Docker ist nicht installiert.")
  os.exit(1)
end

-- Get current branch
local function get_current_branch()
  local handle = io.popen("git rev-parse --abbrev-ref HEAD 2>/dev/null")
  local result = handle:read("*l")
  handle:close()
  return result
end

local current = get_current_branch()
if current ~= BRANCH then
  log("Wechsle von '" .. current .. "' auf '" .. BRANCH .. "' …")
  execute("git fetch origin " .. BRANCH, true)
  local success = execute("git switch " .. BRANCH, true)
  if not success then
    execute("git switch -c " .. BRANCH .. " --track origin/" .. BRANCH, true)
  end
end

log("Sync aktiv: origin/" .. BRANCH .. " -> " .. os.getenv("PWD") .. " (Intervall " .. INTERVAL .. "s, Compose: " .. COMPOSE_FILE .. ")")

while true do
  local fetch_success = execute("git fetch origin " .. BRANCH .. " --quiet", true)
  if not fetch_success then
    log("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in " .. INTERVAL .. "s")
  else
    local function get_revision(ref)
      local handle = io.popen("git rev-parse " .. ref .. " 2>/dev/null")
      local result = handle:read("*l")
      handle:close()
      return result
    end

    local local_rev = get_revision("HEAD")
    local remote_rev = get_revision("origin/" .. BRANCH)

    if local_rev ~= remote_rev then
      local function is_ancestor(a, b)
        return execute("git merge-base --is-ancestor " .. a .. " " .. b, true)
      end

      if not is_ancestor(local_rev, remote_rev) then
        log("ACHTUNG: Lokaler Stand von origin/" .. BRANCH .. " abgewichen — kein automatischer Merge, bitte manuell auflösen.")
      else
        local function get_changed_files(from, to)
          local handle = io.popen("git diff --name-only " .. from .. ".." .. to .. " 2>/dev/null")
          local result = handle:read("*a")
          handle:close()
          return result
        end

        local changed = get_changed_files(local_rev, remote_rev)
        execute("git merge --ff-only " .. remote_rev .. " --quiet", true)
        local line_count = 0
        for _ in changed:gmatch("[^\r\n]+") do
          line_count = line_count + 1
        end
        log("Aktualisiert " .. local_rev:sub(1, 7) .. " -> " .. remote_rev:sub(1, 7) .. " (" .. line_count .. " Datei(en))")

        local needs_none = true
        if changed:find(COMPOSE_FILE, 1, true) then
          log("Compose-Datei geändert — erzeuge Dev-Stack neu …")
          compose("up", "-d")
          needs_none = false
        end

        for line in changed:gmatch("[^\r\n]+") do
          if line:match("^backend/(Dockerfile$)") or line:match("^backend/requirements.*%.txt$") then
            log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …")
            compose("up", "-d", "--build", "backend")
            needs_none = false
            break
          end
        end

        for line in changed:gmatch("[^\r\n]+") do
          if line == "package.json" or line == "package-lock.json" then
            log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …")
            compose("restart", "frontend")
            needs_none = false
            break
          end
        end

        if needs_none then
          log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.")
        end
      end
    end
  end

  if ONCE then break end
  os.execute("sleep " .. INTERVAL)
end
