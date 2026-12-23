#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "2b2663f42f04fb33eafe1596334c8274cf2e4afd019f3d0c5fb2f855db6e0529", "source_sha256": "33748cf0f21a3e30b437a3c37b0ee80afb7d64596a8903cf655efb1cb9f198d0", "target_language": "lua"}
-- test_extension.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_extension.cjs
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

local scriptPath = arg[0] or ""
local separator = package.config:sub(1, 1)
local directory = scriptPath:match("^(.*)[/\\][^/\\]*$") or "."

local function quote(value)
  if separator == "\\" then
    return '"' .. value:gsub('"', '\\"') .. '"'
  end
  return "'" .. value:gsub("'", "'\\''") .. "'"
end

local sourcePath = directory .. separator .. "test_extension.cjs"
local command = "node " .. quote(sourcePath)
local success, reason, code = os.execute(command)

if type(success) == "number" then
  os.exit(success)
elseif success then
  os.exit(0)
else
  os.exit(code or 1)
end
