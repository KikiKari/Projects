#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "35fae6f4a45a69330cf36b67002f3d4c696740a1c9495a021ecb4d83b9773128", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "lua"}
-- ABSTRACTIONS_MANAGER.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- Skill-Einstieg fuer den kanonischen Abstractions Manager.

local KANONISCHER_MANAGER = "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py"

local function file_exists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

if not file_exists(KANONISCHER_MANAGER) then
    io.stderr:write("Kanonischer Abstractions Manager fehlt: " .. KANONISCHER_MANAGER .. "\n")
    os.exit(1)
end

-- Fuehre das Python-Skript als __main__ aus.
-- Da Lua Python nicht direkt ausfuehren kann, wird python3 als Subprozess gestartet.
local quoted_path = "'" .. KANONISCHER_MANAGER:gsub("'", "'\\''") .. "'"
local cmd = "python3 " .. quoted_path
local ok, how, code = os.execute(cmd)
if ok == true or ok == 0 then
    os.exit(0)
else
    os.exit(code or 1)
end
