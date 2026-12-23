#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4b9e3d124acbb682e58a6d6371f607cc7fcbe7813cb447cbee7d8cf98fb4610e", "source_sha256": "9b43ff0b7c1b1efc46dd3aa02e7389449fc2e4336f4f5554288ad090f7856353", "target_language": "lua"}
-- test_background_runtime.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_background_runtime.cjs
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

-- Führt den unveränderten Node.js-Integrationstest aus. Der Test benötigt
-- Node.js, dessen VM sowie die Chrome-API-Simulation.
local script = arg[0] or "test_background_runtime.lua"
local directory = script:match("^(.*[/\\])") or ""
local test_file = directory .. "test_background_runtime.cjs"

local file = io.open(test_file, "r")
if not file then
  io.stderr:write("Nicht gefunden: " .. test_file .. "\n")
  os.exit(1)
end
file:close()

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local node = os.getenv("NODE") or "node"
local command = shell_quote(node) .. " --test " .. shell_quote(test_file)
local success, kind, code = os.execute(command)

if success == true or success == 0 then
  os.exit(0)
end

os.exit(code or 1)
