#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "56d5c49ca22c2650fe4b95f8332dfa81f427cc1acd7b26258630ba37df45eba6", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "lua"}
-- sync_git_to_clawhub.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
-- Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

-- Sync die aktiven Skill-Repositories zu ClawHub.

package.path = "/home/openclaw/.openclaw/workspace/scripts/?.lua;/home/openclaw/.openclaw/workspace/scripts/?/init.lua;" .. package.path
local sync_clawhub_git = require("sync_clawhub_git")
local sync_to_clawhub = sync_clawhub_git.sync_to_clawhub
local log = sync_clawhub_git.log

-- Nur aktive Skill-Repositories synchronisieren.
local git_repos = {
    "sub-agents-utils",
    "multi-nodes-utils",
}

-- Check if in git/
local git_path = "/home/openclaw/.openclaw/workspace/git"

local function exists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    local ok = os.rename(path, path)
    return ok ~= nil
end

for _, repo in ipairs(git_repos) do
    local path = git_path .. "/" .. repo
    if exists(path) then
        log(string.format("Syncing %s from Git to ClawHub...", repo))
        sync_to_clawhub(repo, { dry_run = false })
        log(string.format("✅ %s synced to ClawHub", repo))
    end
end
