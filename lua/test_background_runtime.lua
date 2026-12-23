#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "7ad34f77bc080b4bce41d5a3d18ae13c91d34843d29bb2131e9bd1923d4419cd", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "lua"}
-- test_background_runtime.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

local script = arg[0] or "test_background_runtime.lua"
local directory = script:match("^(.*)[/\\]") or "."
local source = directory .. "/test_background_runtime.cjs"

local file = io.open(source, "r")
if not file then
  io.stderr:write("Cannot run the JavaScript integration tests: sibling file not found: ", source, "\n")
  os.exit(1)
end
file:close()

local function quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local command = { "node", "--test", quote(source) }
for i = 1, #arg do
  command[#command + 1] = quote(arg[i])
end

local ok, kind, code = os.execute(table.concat(command, " "))
if ok == true or code == 0 then
  os.exit(0)
end
os.exit(code or 1)
