#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "61ab3d66d688c3f12521da6f5260e6d97919bc28b7ca3da6406b21d02ff38e96", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "lua"}
-- sync_clawhub_git.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Bidirektionale ClawHub ↔ Git Synchronisation

local os = require("os")
local io = require("io")
local lfs = require("lfs")
local posix = require("posix")
local argparse = require("argparse")

-- Konfiguration
local CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
local GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills"
local BACKUP_DIR = "/home/openclaw/.openclaw/workspace/backups/sync"
local LOG_FILE = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"

-- Erstelle Verzeichnisse
os.execute("mkdir -p " .. GIT_DIR)
os.execute("mkdir -p " .. BACKUP_DIR)
os.execute("mkdir -p " .. LOG_FILE:match("(.*)/"))

-- Logging
local function log(message, level)
    level = level or "INFO"
    local timestamp = os.date("%Y-%m-%d %H:%M:%S")
    local entry = string.format("[%s] [%s] %s", timestamp, level, message)
    print(entry)
    local file = io.open(LOG_FILE, "a")
    if file then
        file:write(entry .. "\n")
        file:close()
    end
end

-- Validierung
local function validate_skill(skill_dir)
    -- Prüft Skill-Struktur - SKILL.md required, scripts/ optional
    local skill_md = skill_dir .. "/SKILL.md"
    local attr = lfs.attributes(skill_md)
    if not attr or attr.mode ~= "file" then
        log("Validation failed: " .. skill_dir:match("([^/]+)$") .. " missing SKILL.md", "ERROR")
        return false
    end
    return true
end

-- Backup
local function create_backup(source, skill_name)
    -- Erstellt Backup eines Skills
    local timestamp = os.date("%Y%m%d_%H%M%S")
    local backup_path = BACKUP_DIR .. "/" .. skill_name .. "_" .. timestamp
    
    -- Backup verzeichnis löschen falls es existiert
    local attr = lfs.attributes(backup_path)
    if attr then
        local success, err = os.execute("rm -rf " .. backup_path)
        if not success then
            log("Failed to remove existing backup " .. backup_path .. ": " .. err, "ERROR")
            return false
        end
        log("Removed existing backup: " .. backup_path)
    end
    
    local success, err = os.execute("cp -r " .. source .. " " .. backup_path)
    if success then
        log("Backup created: " .. backup_path)
        return true
    else
        log("Backup failed: " .. err, "ERROR")
        return false
    end
end

-- Hash-Vergleich
local function get_file_hash(file_path)
    -- SHA256-Hash einer Datei
    local file = io.open(file_path, "rb")
    if not file then return nil end
    
    local hasher = require("openssl.sha256")
    local hash = hasher.new()
    
    while true do
        local chunk = file:read(4096)
        if not chunk then break end
        hash:update(chunk)
    end
    
    file:close()
    return hash:final()
end

-- Sync Richtung ClawHub → Git
local function sync_to_git(skill_name, dry_run)
    dry_run = dry_run or false
    local source = CLAWHUB_DIR .. "/" .. skill_name
    local target = GIT_DIR .. "/" .. skill_name
    
    if not validate_skill(source) then
        return false
    end
    
    -- Backup vor Änderungen (nur wenn target existiert)
    if not dry_run and lfs.attributes(target) then
        create_backup(target, skill_name)
    end
    
    -- Änderungen erkennen
    local changes = {}
    
    local function walk_directory(path, base_path, callback)
        for entry in lfs.dir(path) do
            if entry ~= "." and entry ~= ".." then
                local full_path = path .. "/" .. entry
                local attr = lfs.attributes(full_path)
                
                if attr then
                    local rel_path = full_path:sub(#base_path + 2)
                    
                    if attr.mode == "directory" then
                        walk_directory(full_path, base_path, callback)
                    elseif attr.mode == "file" then
                        callback(full_path, rel_path)
                    end
                end
            end
        end
    end
    
    walk_directory(source, source, function(src_file, rel_path)
        local tgt_file = target .. "/" .. rel_path
        
        -- Vergleich
        local tgt_attr = lfs.attributes(tgt_file)
        if not tgt_attr or tgt_attr.mode ~= "file" then
            table.insert(changes, "ADD " .. rel_path)
        else
            local src_hash = get_file_hash(src_file)
            local tgt_hash = get_file_hash(tgt_file)
            if src_hash ~= tgt_hash then
                table.insert(changes, "UPDATE " .. rel_path)
            end
        end
    end)
    
    -- Dry-Run Report
    if dry_run then
        log("DRY-RUN: " .. skill_name .. " - " .. #changes .. " changes")
        for _, change in ipairs(changes) do
            log("  " .. change)
        end
        return true
    end
    
    -- Echte Synchronisation
    log("SYNC: " .. skill_name .. " - Applying " .. #changes .. " changes")
    
    local target_attr = lfs.attributes(target)
    if target_attr then
        os.execute("cp -r " .. source .. "/* " .. target .. "/")
    else
        os.execute("cp -r " .. source .. " " .. target)
    end
    
    -- .git Verzeichnis entfernen falls vorhanden
    os.execute("rm -rf " .. target .. "/.git")
    
    log("SYNC: " .. skill_name .. " - Complete")
    return true
end

-- Sync Richtung Git → ClawHub
local function sync_to_clawhub(skill_name, dry_run)
    dry_run = dry_run or false
    local source = GIT_DIR .. "/" .. skill_name
    local target = CLAWHUB_DIR .. "/" .. skill_name
    
    if not validate_skill(source) then
        return false
    end
    
    -- Backup vor Änderungen (nur wenn target existiert)
    if not dry_run and lfs.attributes(target) then
        create_backup(target, skill_name)
    end
    
    -- Änderungen erkennen (gleiche Logik wie oben)
    local changes = {}
    
    local function walk_directory(path, base_path, callback)
        for entry in lfs.dir(path) do
            if entry ~= "." and entry ~= ".." then
                local full_path = path .. "/" .. entry
                local attr = lfs.attributes(full_path)
                
                if attr then
                    local rel_path = full_path:sub(#base_path + 2)
                    
                    if attr.mode == "directory" then
                        walk_directory(full_path, base_path, callback)
                    elseif attr.mode == "file" then
                        callback(full_path, rel_path)
                    end
                end
            end
        end
    end
    
    walk_directory(source, source, function(src_file, rel_path)
        local tgt_file = target .. "/" .. rel_path
        
        local tgt_attr = lfs.attributes(tgt_file)
        if not tgt_attr or tgt_attr.mode ~= "file" then
            table.insert(changes, "ADD " .. rel_path)
        else
            local src_hash = get_file_hash(src_file)
            local tgt_hash = get_file_hash(tgt_file)
            if src_hash ~= tgt_hash then
                table.insert(changes, "UPDATE " .. rel_path)
            end
        end
    end)
    
    -- Dry-Run Report
    if dry_run then
        log("DRY-RUN: " .. skill_name .. " - " .. #changes .. " changes")
        for _, change in ipairs(changes) do
            log("  " .. change)
        end
        return true
    end
    
    -- Echte Synchronisation
    log("SYNC: " .. skill_name .. " - Applying " .. #changes .. " changes")
    
    local target_attr = lfs.attributes(target)
    if target_attr then
        os.execute("cp -r " .. source .. "/* " .. target .. "/")
    else
        os.execute("cp -r " .. source .. " " .. target)
    end
    
    -- .git Verzeichnis entfernen falls vorhanden
    os.execute("rm -rf " .. target .. "/.git")
    
    log("SYNC: " .. skill_name .. " - Complete")
    return true
end

-- Hauptfunktion
local function main()
    local parser = argparse()
    parser:description("Bidirektionaler Sync ClawHub ↔ Git")
    parser:argument("--skill"):args(1):required(true):help("Skill name")
    parser:argument("--direction"):args(1):required(true):choices({"to-git", "to-clawhub"}):help("Sync direction")
    parser:flag("--dry-run"):help("Nur Änderungen anzeigen")
    parser:flag("--force"):help("Ohne Backup")
    
    local args = parser:parse()
    
    log("Starting sync: " .. args.skill .. " (" .. args.direction .. ")")
    
    local success
    if args.direction == "to-git" then
        success = sync_to_git(args.skill, args.dry_run)
    else
        success = sync_to_clawhub(args.skill, args.dry_run)
    end
    
    if not success then
        log("Sync failed", "ERROR")
        os.exit(1)
    end
    
    log("Sync completed")
end

main()
