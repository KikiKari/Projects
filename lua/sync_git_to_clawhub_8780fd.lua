#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "10e401d2c883573f8e1606fdff75152945efe75d747996c3290c379aa6f54c93", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "lua"}
-- sync_git_to_clawhub.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
-- Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

-- Sync die 4 Git-Repos zu ClawHub

package.path = "/home/openclaw/.openclaw/workspace/scripts/?.lua;/home/openclaw/.openclaw/workspace/scripts/?/init.lua;" .. package.path

local sync_clawhub_git = require("sync_clawhub_git")
local sync_to_clawhub = sync_clawhub_git.sync_to_clawhub
local log = sync_clawhub_git.log

-- Die 4 Git-Repos die zu ClawHub müssen
local git_repos = {
    "abstractions-utils",
    "sub-agents-utils",
    "multi-nodes-utils",
    "Abstraktionen"
}

local function file_exists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    local ok = os.rename(path, path)
    return ok == true
end

-- Check if in git/
local git_path = "/home/openclaw/.openclaw/workspace/git"
for _, repo in ipairs(git_repos) do
    if file_exists(string.format("%s/%s", git_path, repo)) then
        log(string.format("Syncing %s from Git to ClawHub...", repo))
        -- Rename für sync function
        if repo ~= "Abstraktionen" then
            sync_to_clawhub(repo, false)
            log(string.format("✅ %s synced to ClawHub", repo))
        end
    end
end
