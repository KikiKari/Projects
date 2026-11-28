#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "b37b102fe5589c54a63ecde1b64135d382d597484dc3e6f82a9426d4c2ae50b9", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "lua"}
-- sync-local.ps1 — portiert nach lua
-- Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[
.SYNOPSIS
  Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.

.DESCRIPTION
  Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
  der Diff, was nötig ist:
    - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
    - package.json / package-lock.json  -> Frontend-Container neu starten
                                           (Entrypoint installiert Dependencies nur
                                           bei geändertem Lockfile-Hash nach)
    - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
    - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
  Es wird nie „blind" der ganze Branch neu gebaut.

.EXAMPLE
  lua scripts/sync-local.lua                # Dauerbetrieb, 20-s-Intervall
  lua scripts/sync-local.lua --once         # genau ein Sync-Durchlauf
  lua scripts/sync-local.lua --branch main # anderen Branch verfolgen
--]]

local argparse = require "argparse"
local parser = argparse("sync-local", "Hält den lokalen Dev-Stack mit GitHub synchron.")
parser:option("--branch", "Zu verfolgender Branch", "claude/onboarding-persistent-sandbox-vjfmcx")
parser:option("--interval", "Polling-Intervall in Sekunden", 20):convert(tonumber)
parser:option("--compose-file", "Docker Compose Datei", "docker-compose.dev.yml")
parser:flag("--once", "Nur einen Sync-Durchlauf ausführen")

local args = parser:parse()

local repo_root = arg[0]:match("(.*)[/\\][^/\\]*$")
if not repo_root then repo_root = "." end

local function log(msg)
  print(os.date("[%H:%M:%S] ") .. msg)
end

local function execute(cmd)
  local handle = io.popen(cmd .. " 2>&1", "r")
  local result = handle:read("*a")
  local success, exit_code, signal = handle:close()
  return result, exit_code or 0
end

local function invoke_compose(compose_args)
  local cmd = "docker compose -f " .. args.compose_file .. " " .. table.concat(compose_args, " ")
  local _, exit_code = execute(cmd)
  if exit_code ~= 0 then
    log("WARNUNG: docker compose " .. table.concat(compose_args, " ") .. " fehlgeschlagen (Exit " .. exit_code .. ")")
  end
end

-- Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
local current_branch = execute("git rev-parse --abbrev-ref HEAD"):gsub("%s+", "")
if current_branch ~= args.branch then
  log("Wechsle von '" .. current_branch .. "' auf '" .. args.branch .. "' …")
  execute("git fetch origin " .. args.branch)
  local _, switch_exit = execute("git switch " .. args.branch .. " 2>/dev/null")
  if switch_exit ~= 0 then
    execute("git switch -c " .. args.branch .. " --track origin/" .. args.branch)
  end
  local _, track_exit = execute("git rev-parse --verify " .. args.branch)
  if track_exit ~= 0 then
    error("Branch '" .. args.branch .. "' konnte nicht ausgecheckt werden.")
  end
end

log("Sync aktiv: origin/" .. args.branch .. " -> " .. repo_root .. " (Intervall " .. args.interval .. "s, Compose: " .. args.compose_file .. ")")

while true do
  local fetch_result, fetch_exit = execute("git fetch origin " .. args.branch .. " --quiet")
  if fetch_exit ~= 0 then
    log("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in " .. args.interval .. "s")
  else
    local local_hash = execute("git rev-parse HEAD"):gsub("%s+", "")
    local remote_hash = execute("git rev-parse origin/" .. args.branch):gsub("%s+", "")

    if local_hash ~= remote_hash then
      local ancestor_check, ancestor_exit = execute("git merge-base --is-ancestor " .. local_hash .. " " .. remote_hash)
      if ancestor_exit ~= 0 then
        log("ACHTUNG: Lokaler Stand ist von origin/" .. args.branch .. " abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.")
      else
        local changed_files_raw = execute("git diff --name-only " .. local_hash .. ".." .. remote_hash)
        local changed = {}
        for file in changed_files_raw:gmatch("[^\r\n]+") do
          table.insert(changed, file)
        end
        
        execute("git merge --ff-only " .. remote_hash .. " --quiet")
        log(string.format("Aktualisiert %s -> %s (%d Datei(en))", 
                          local_hash:sub(1, 7), remote_hash:sub(1, 7), #table.getn(changed)))
        
        local frontend_deps = false
        local backend_image = false
        local compose_changed = false
        
        for _, file in ipairs(changed) do
          if file == "package.json" or file == "package-lock.json" then
            frontend_deps = true
          elseif file:match("^backend/(Dockerfile|requirements.*%.txt)$") then
            backend_image = true
          elseif file == args.compose_file then
            compose_changed = true
          end
        end
        
        if compose_changed then
          log("Compose-Datei geändert — erzeuge Dev-Stack neu …")
          invoke_compose({"up", "-d"})
        end
        if backend_image then
          log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …")
          invoke_compose({"up", "-d", "--build", "backend"})
        end
        if frontend_deps then
          log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …")
          invoke_compose({"restart", "frontend"})
        end
        if not (compose_changed or backend_image or frontend_deps) then
          log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.")
        end
      end
    end
  end

  if args.once then break end
  os.execute("sleep " .. args.interval)
end
