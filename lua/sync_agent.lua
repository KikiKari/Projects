#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "3b980af932167c586f911d5175d4d602673f9f22c2cbb2a50f25a224bffbd9cf", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "lua"}
-- sync_agent.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[
Permanenter ClawHub ↔ Git Sync Agent
Multi-Node fähig, stündliche Ausführung
]]

local json = require("cjson")
local posix = require("posix")
local lfs = require("lfs")

-- Configuration paths
local CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
local GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills"
local STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json"

-- Reserved skill names (would need to be defined or imported)
local RESERVED_SKILL_NAMES = {} -- Placeholder - would need actual values

-- Load sync functions (simulated here since direct import isn't possible)
-- These would need to be implemented or properly required
local function sync_to_git(skill_name, dry_run)
    -- Implementation needed
    return true
end

local function sync_to_clawhub(skill_name, dry_run)
    -- Implementation needed
    return true
end

local function log(message, level)
    print(os.date("%Y-%m-%d %H:%M:%S") .. " [" .. (level or "INFO") .. "] " .. message)
end

local function validate_skill(path)
    -- Implementation needed
    return true
end

local function get_file_hash(filepath)
    -- Implementation needed
    return ""
end

local function iter_sync_files(dir_path)
    local files = {}
    local function scan(current_path, base_path)
        for file in lfs.dir(current_path) do
            if file ~= "." and file ~= ".." then
                local full_path = current_path .. "/" .. file
                local attr = lfs.attributes(full_path)
                if attr.mode == "directory" then
                    scan(full_path, base_path)
                elseif attr.mode == "file" then
                    local rel_path = string.sub(full_path, #base_path + 2)
                    table.insert(files, {full_path, rel_path})
                end
            end
        end
    end
    scan(dir_path, dir_path)
    return ipairs(files)
end

function load_state()
    -- Lädt den Sync-State
    local file = io.open(STATE_FILE, "r")
    if file then
        local content = file:read("*a")
        file:close()
        return json.decode(content)
    end
    return {sync_history = {}, pending = {}}
end

function save_state(state)
    -- Speichert den Sync-State
    local dir = string.match(STATE_FILE, "(.+)/[^/]*$")
    posix.mkdir(dir)
    
    local file = io.open(STATE_FILE, "w")
    if file then
        file:write(json.encode(state))
        file:close()
    end
end

function get_all_skills()
    -- Findet alle Skills in beiden Verzeichnissen
    local skills = {}
    
    local function add_skills_from_dir(dir, skill_set)
        local attr = lfs.attributes(dir)
        if attr and attr.mode == "directory" then
            for item in lfs.dir(dir) do
                if item ~= "." and item ~= ".." then
                    local full_path = dir .. "/" .. item
                    local attrs = lfs.attributes(full_path)
                    if attrs.mode == "directory" 
                       and not string.match(item, "^%.") 
                       and not RESERVED_SKILL_NAMES[item] then
                        local skill_md = full_path .. "/SKILL.md"
                        local md_attr = lfs.attributes(skill_md)
                        if md_attr and md_attr.mode == "file" then
                            skill_set[item] = true
                        end
                    end
                end
            end
        end
    end
    
    local clawhub_skills = {}
    local git_skills = {}
    add_skills_from_dir(CLAWHUB_DIR, clawhub_skills)
    add_skills_from_dir(GIT_DIR, git_skills)
    
    for skill, _ in pairs(clawhub_skills) do
        skills[skill] = true
    end
    for skill, _ in pairs(git_skills) do
        skills[skill] = true
    end
    
    return skills
end

function init_git_repo(skill_path, skill_name)
    -- Initialisiert Git-Repo wenn nötig
    local git_dir = skill_path .. "/.git"
    local git_attr = lfs.attributes(git_dir)
    if not git_attr or git_attr.mode ~= "directory" then
        os.execute("cd " .. skill_path .. " && git init >/dev/null 2>&1")
        os.execute("cd " .. skill_path .. " && git add . >/dev/null 2>&1")
        os.execute("cd " .. skill_path .. " && git commit -m 'Initial commit: " .. skill_name .. " skill' >/dev/null 2>&1")
        log("Git initialized for " .. skill_name)
    end
end

function sync_skill_bidirectional(skill_name)
    -- Bidirektionale Synchronisation eines Skills
    local clawhub_path = CLAWHUB_DIR .. "/" .. skill_name
    local git_path = GIT_DIR .. "/" .. skill_name
    
    local clawhub_exists = lfs.attributes(clawhub_path, "mode") == "directory"
    local git_exists = lfs.attributes(git_path, "mode") == "directory"
    
    -- Fall 1: Nur in ClawHub → zu Git
    if clawhub_exists and not git_exists then
        log("NEW in ClawHub: " .. skill_name .. " → syncing to Git")
        if sync_to_git(skill_name, false) then
            init_git_repo(git_path, skill_name)
            return "synced_to_git"
        end
    
    -- Fall 2: Nur in Git → zu ClawHub
    elseif git_exists and not clawhub_exists then
        log("NEW in Git: " .. skill_name .. " → syncing to ClawHub")
        if sync_to_clawhub(skill_name, false) then
            return "synced_to_clawhub"
        end
    
    -- Fall 3: In beiden vorhanden
    elseif clawhub_exists and git_exists then
        if not validate_skill(clawhub_path) then
            log("Validation failed for ClawHub skill: " .. skill_name, "ERROR")
            return "error"
        end
        if not validate_skill(git_path) then
            log("Validation failed for Git skill: " .. skill_name, "ERROR")
            return "error"
        end

        local clawhub_changes = preview_changes(clawhub_path, git_path)
        local git_changes = preview_changes(git_path, clawhub_path)

        if #clawhub_changes == 0 and #git_changes == 0 then
            log("Content is identical for: " .. skill_name)
            return "no_change"
        end

        if #clawhub_changes > 0 and #git_changes == 0 then
            log("Content difference detected for: " .. skill_name)
            log("UPDATE: " .. skill_name .. " ClawHub content is newer or different → syncing to Git")
            if sync_to_git(skill_name, false) then
                os.execute("cd " .. git_path .. " && git add . >/dev/null 2>&1")
                os.execute("cd " .. git_path .. " && git commit -m 'Sync from ClawHub content diff: " .. 
                          os.date("%Y-%m-%d %H:%M") .. "' >/dev/null 2>&1")
                return "updated_git"
            end
            log("Failed to sync " .. skill_name .. " to Git after content diff", "ERROR")
            return "error"
        end

        if #git_changes > 0 and #clawhub_changes == 0 then
            log("Content difference detected for: " .. skill_name)
            log("UPDATE: " .. skill_name .. " Git content is newer or different → syncing to ClawHub")
            if sync_to_clawhub(skill_name, false) then
                return "updated_clawhub"
            end
            log("Failed to sync " .. skill_name .. " to ClawHub after content diff", "ERROR")
            return "error"
        end

        log("Content difference detected for: " .. skill_name)
        if newest_mtime(clawhub_path) >= newest_mtime(git_path) then
            log("UPDATE: " .. skill_name .. " ClawHub content is newer or different → syncing to Git")
            if sync_to_git(skill_name, false) then
                os.execute("cd " .. git_path .. " && git add . >/dev/null 2>&1")
                os.execute("cd " .. git_path .. " && git commit -m 'Sync from ClawHub content diff: " .. 
                          os.date("%Y-%m-%d %H:%M") .. "' >/dev/null 2>&1")
                return "updated_git"
            end
        else
            log("UPDATE: " .. skill_name .. " Git content is newer or different → syncing to ClawHub")
            if sync_to_clawhub(skill_name, false) then
                return "updated_clawhub"
            end
        end

        log("Failed to resolve content diff for " .. skill_name, "ERROR")
        return "error"
    end
    
    return "no_change"
end

function get_hashes(skill_dir)
    -- Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner
    local hashes = {}
    for _, file_info in iter_sync_files(skill_dir) do
        local src_file, rel_path = table.unpack(file_info)
        hashes[rel_path] = get_file_hash(src_file)
    end
    return hashes
end

function preview_changes(source_dir, target_dir)
    -- Berechnet Sync-Änderungen in einer Richtung, ohne zu schreiben
    local changes = {}
    for _, file_info in iter_sync_files(source_dir) do
        local src_file, rel_path = table.unpack(file_info)
        local tgt_file = target_dir .. "/" .. rel_path
        local tgt_attr = lfs.attributes(tgt_file)
        if not tgt_attr or tgt_attr.mode ~= "file" then
            table.insert(changes, "ADD " .. rel_path)
        else
            if get_file_hash(src_file) ~= get_file_hash(tgt_file) then
                table.insert(changes, "UPDATE " .. rel_path)
            end
        end
    end
    return changes
end

function newest_mtime(skill_dir)
    -- Ermittelt die neueste mtime über alle relevanten Dateien
    local mtimes = {}
    for _, file_info in iter_sync_files(skill_dir) do
        local src_file = file_info[1]
        local attr = lfs.attributes(src_file)
        if attr then
            table.insert(mtimes, attr.modification)
        end
    end
    
    local max_time = 0
    for _, time in ipairs(mtimes) do
        if time > max_time then
            max_time = time
        end
    end
    return max_time
end

function main()
    -- Hauptfunktion des Sync-Agents mit Dry-Run Phase
    log("=== ClawHub ↔ Git Sync Agent gestartet ===")
    
    -- Load previous state
    local state = load_state()
    local all_skills = get_all_skills()
    local skill_count = 0
    for _ in pairs(all_skills) do skill_count = skill_count + 1 end
    log("Gefundene Skills: " .. skill_count)
    
    -- Dry-Run Phase: only report changes, no actual modifications
    log("--- Dry-Run Phase Start ---")
    for skill, _ in pairs(all_skills) do
        -- Perform dry-run sync in both directions to capture potential changes
        sync_to_git(skill, true)
        sync_to_clawhub(skill, true)
    end
    log("--- Dry-Run Phase End ---")
    
    local results = {
        synced_to_git = {},
        synced_to_clawhub = {},
        updated_git = {},
        updated_clawhub = {},
        no_change = {},
        errors = {}
    }
    
    -- Actual Sync Phase
    local sorted_skills = {}
    for skill, _ in pairs(all_skills) do
        table.insert(sorted_skills, skill)
    end
    table.sort(sorted_skills)
    
    for _, skill in ipairs(sorted_skills) do
        local success, result = pcall(sync_skill_bidirectional, skill)
        if success then
            table.insert(results[result], skill)
        else
            log("ERROR syncing " .. skill .. ": " .. tostring(result), "ERROR")
            table.insert(results.errors, skill)
        end
    end
    
    -- Zusammenfassung
    log("\n=== SYNC ZUSAMMENFASSUNG ===")
    log("Neu in Git: " .. #results.synced_to_git .. " - " .. table.concat(results.synced_to_git, ", "))
    log("Neu in ClawHub: " .. #results.synced_to_clawhub .. " - " .. table.concat(results.synced_to_clawhub, ", "))
    log("Git aktualisiert: " .. #results.updated_git .. " - " .. table.concat(results.updated_git, ", "))
    log("ClawHub aktualisiert: " .. #results.updated_clawhub .. " - " .. table.concat(results.updated_clawhub, ", "))
    log("Keine Änderung: " .. #results.no_change)
    log("Fehler: " .. #results.errors .. " - " .. table.concat(results.errors, ", "))
    
    -- State speichern
    if not state.sync_history then
        state.sync_history = {}
    end
    
    table.insert(state.sync_history, {
        timestamp = os.date("%Y-%m-%dT%H:%M:%S"),
        results = results
    })
    
    -- Nur letzte 100 Einträge behalten
    while #state.sync_history > 100 do
        table.remove(state.sync_history, 1)
    end
    
    save_state(state)
    log("=== Sync Agent beendet ===\n")
end

main()
