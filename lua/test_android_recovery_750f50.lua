#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "7d0d38482e26623fda7f4603d0b23462983f1cfd0e71ea1786f5b9209b189d7a", "source_sha256": "750f50436323d094eecc918e91795662dc9139f5561f750cb00dcb3b12a775bc", "target_language": "lua"}
-- test_android_recovery.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

local source = debug.getinfo(1, "S").source
local script_path

if source:sub(1, 1) == "@" then
    script_path = source:sub(2)
else
    script_path = arg[0]
end

local directory = script_path:match("^(.*[/\\])") or ""
local test_path = directory .. "test_android_recovery.cjs"

local function shell_quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
end

local file = io.open(test_path, "rb")
if not file then
    io.stderr:write("Cannot find the Node.js test suite: ", test_path, "\n")
    os.exit(1)
end
file:close()

local command = "node --test " .. shell_quote(test_path)
local result, reason, code = os.execute(command)

if type(result) == "number" then
    os.exit(result)
elseif result then
    os.exit(0)
else
    os.exit(code or 1)
end
