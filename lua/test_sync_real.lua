#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "8c3f4a482f5facf6fb2a640322fb68c46305588201366a6435701bb0c224a961", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "lua"}
-- test_sync_real.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
-- auch in: OpenClaw@gateway2:scripts/test_sync_real.py
-- Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

-- Test echte Synchronisation

package.path = package.path .. ';/home/openclaw/.openclaw/workspace/scripts/?.lua;/home/openclaw/.openclaw/workspace/scripts/?/init.lua'
local sync_clawhub_git = require('sync_clawhub_git')
local sync_to_git = sync_clawhub_git.sync_to_git
local log = sync_clawhub_git.log

-- Test: db-maintainer ClawHub → Git (ECHT)
print("=== TEST: db-maintainer sync (REAL) ===")
local skill = "db-maintainer"
local result = sync_to_git(skill, false)
print(string.format("Result: %s", result and "SUCCESS" or "FAILED"))

-- Prüfe Ergebnis
local target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer"

local function exists(path)
    local ok = os.execute('test -e "' .. path .. '"')
    return ok == true or ok == 0
end

local function is_dir(path)
    local ok = os.execute('test -d "' .. path .. '"')
    return ok == true or ok == 0
end

local function list_dir(path)
    local entries = {}
    local p = io.popen('find "' .. path .. '" -mindepth 1 -maxdepth 1 -print 2>/dev/null')
    if p then
        for line in p:lines() do
            table.insert(entries, line)
        end
        p:close()
    end
    return entries
end

local function walk(root, target)
    local rel = root:sub(#target + 1)
    local level = 0
    for _ in rel:gmatch("/") do level = level + 1 end
    local indent = string.rep(" ", 2 * level)
    local base = root:match("([^/]+)$") or root
    print(string.format("%s%s/", indent, base))
    local subindent = string.rep(" ", 2 * (level + 1))
    local entries = list_dir(root)
    local dirs = {}
    local files = {}
    for _, e in ipairs(entries) do
        if is_dir(e) then
            table.insert(dirs, e)
        else
            table.insert(files, e)
        end
    end
    for _, f in ipairs(files) do
        local fname = f:match("([^/]+)$") or f
        print(string.format("%s%s", subindent, fname))
    end
    for _, d in ipairs(dirs) do
        walk(d, target)
    end
end

if exists(target) then
    print(string.format("\n✅ Git-Repo erstellt: %s", target))
    walk(target, target)
end
