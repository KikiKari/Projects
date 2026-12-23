#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4ab9547ecb50da05764d25fa97514d3093e92ce3b19138c83e261f601c6ae211", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "lua"}
-- test_extension.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

local source = arg[0] or ""
if source:sub(1, 1) == "@" then
  source = source:sub(2)
end

local separator = package.config:sub(1, 1)
local directory = source:match("^(.*)[/\\][^/\\]*$")
if not directory then
  directory = "."
end

local function shellQuote(value)
  if separator == "\\" then
    return '"' .. value:gsub('"', '\\"') .. '"'
  end
  return "'" .. value:gsub("'", "'\\''") .. "'"
end

local command = "node " .. shellQuote(directory .. separator .. "test_extension.cjs")
local ok, reason, status = os.execute(command)

if ok == true or ok == 0 then
  os.exit(0)
end

os.exit(status or (type(ok) == "number" and ok) or 1)
