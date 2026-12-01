#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "3fc7d495c0b8c39447359095fdca7f996e475f356cf310b90929455cb6854d7a", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "lua"}
-- test_sync.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
-- auch in: OpenClaw@gateway2:scripts/test_sync.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

--[[Test für Sync-Script]]

package.path = package.path .. ';/home/openclaw/.openclaw/workspace/scripts/?.lua'

local sync_clawhub_git = require("sync_clawhub_git")
local sync_to_git = sync_clawhub_git.sync_to_git
local log = sync_clawhub_git.log

-- Test: db-maintainer ClawHub → Git (DRY-RUN)
print("=== TEST: db-maintainer sync (DRY-RUN) ===")
local skill = "db-maintainer"
local result = sync_to_git(skill, true)
print("Result: " .. (result and "SUCCESS" or "FAILED"))
print("\n=== LOG-Inhalt ===")
local file = io.open("/home/openclaw/.openclaw/workspace/logs/sync.log", "r")
if file then
    print(file:read("*a"))
    file:close()
end
