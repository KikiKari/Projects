#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "6819137dc8bb4cab86840c32f0275abe9032aab9d2a5c13393a55ff6df8d9d99", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "lua"}
-- test_status_overview.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local source = debug.getinfo(1, "S").source
local script_path

if source:sub(1, 1) == "@" then
    script_path = source:sub(2)
else
    script_path = arg[0] or ""
end

local directory = script_path:match("^(.*[/\\])") or ""
local test_path = directory .. "test_status_overview.cjs"

local function shell_quote(value)
    return "'" .. value:gsub("'", "'\"'\"'") .. "'"
end

local ok, kind, code = os.execute("node --test " .. shell_quote(test_path))

if ok == true then
    os.exit(0)
elseif type(ok) == "number" then
    os.exit(ok)
elseif kind == "exit" then
    os.exit(code)
elseif kind == "signal" then
    os.exit(128 + code)
else
    os.exit(1)
end
