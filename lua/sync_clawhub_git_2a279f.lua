#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "a636408e3dc2528a1278ada19df86f3d23afa03f112b68d751b32d264dc9caa8", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "lua"}
-- sync_clawhub_git.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
-- auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
-- Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

-- Bidirektionale ClawHub ↔ Git Synchronisation

local os = os
local io = io
local string = string
local table = table
local math = math
local pairs = pairs
local ipairs = ipairs
local type = type
local tostring = tostring
local setmetatable = setmetatable
local pcall = pcall
local assert = assert
local loadfile = loadfile
local require = require

-- Hilfsfunktionen für Pfade
local function path_join(...)
    local args = {...}
    local result = ""
    for i, part in ipairs(args) do
        if part ~= "" then
            if result == "" then
                result = part
            else
                result = result .. "/" .. part
            end
        end
    end
    return result
end

local function path_dirname(path)
    local pos = path:match("^(.+)/[^/]*$")
    return pos or "."
end

local function path_basename(path)
    return path:match("([^/]+)$") or path
end

local function path_exists(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

local function path_isdir(path)
    local f = io.open(path .. "/.", "r")
    if f then
        f:close()
        return true
    end
    return false
end

local function path_mkdir_p(path)
    local parts = {}
    for part in path:gmatch("[^/]+") do
        table.insert(parts, part)
    end
    local current = ""
    for i, part in ipairs(parts) do
        current = current == "" and part or current .. "/" .. part
        if not path_exists(current) then
            os.execute("mkdir -p " .. current)
        end
    end
end

local function path_remove_recursive(path)
    if path_isdir(path) then
        local handle = io.popen("rm -rf " .. path)
        handle:close()
    else
        os.execute("rm -f " .. path)
    end
end

local function path_copy_file(src, dst)
    local src_file = io.open(src, "rb")
    if not src_file then return false end
    local dst_file = io.open(dst, "wb")
    if not dst_file then
        src_file:close()
        return false
    end
    local content = src_file:read("*a")
    src_file:close()
    dst_file:write(content)
    dst_file:close()
    return true
end

local function path_copy_dir(src, dst, ignore_func)
    if not path_exists(dst) then
        path_mkdir_p(dst)
    end
    local handle = io.popen("ls -1 " .. src)
    local files = {}
    for line in handle:lines() do
        table.insert(files, line)
    end
    handle:close()
    for _, name in ipairs(files) do
        local src_path = src .. "/" .. name
        local dst_path = dst .. "/" .. name
        if ignore_func and ignore_func(name) then
            goto continue
        end
        if path_isdir(src_path) then
            path_copy_dir(src_path, dst_path, ignore_func)
        else
            path_copy_file(src_path, dst_path)
        end
        ::continue::
    end
end

local function path_getmtime(path)
    local handle = io.popen("stat -c %Y " .. path)
    local mtime = handle:read("*l")
    handle:close()
    return tonumber(mtime) or 0
end

local function path_getsize(path)
    local handle = io.popen("stat -c %s " .. path)
    local size = handle:read("*l")
    handle:close()
    return tonumber(size) or 0
end

-- SHA256 Hash berechnen (ohne externe Abhängigkeiten)
local function sha256_file(path)
    local handle = io.popen("sha256sum " .. path)
    local line = handle:read("*l")
    handle:close()
    if line then
        local hash = line:match("^([a-f0-9]+)")
        return hash or ""
    end
    return ""
end

-- Konfiguration
local WORKSPACE_ROOT = debug.getinfo(1, "S").source:match("@(.*)/[^/]+$")
if WORKSPACE_ROOT then
    WORKSPACE_ROOT = path_dirname(path_dirname(WORKSPACE_ROOT))
else
    WORKSPACE_ROOT = "."
end

local CLAWHUB_DIR = WORKSPACE_ROOT .. "/skills"
local GIT_DIR = WORKSPACE_ROOT .. "/git/skills"
local BACKUP_DIR = WORKSPACE_ROOT .. "/backups/sync"
local LOG_FILE = WORKSPACE_ROOT .. "/logs/sync-agent.log"
local IGNORED_NAMES = {[".git"] = true, [".clawhub"] = true, ["node_modules"] = true, ["__pycache__"] = true, [".pytest_cache"] = true}
local RESERVED_SKILL_NAMES = {["github-clones"] = true, ["skills"] = true, ["backups"] = true, [".restore"] = true, ["git"] = true, ["Abstraktionen"] = true}
local PRESERVED_TARGET_NAMES = {}
for k, v in pairs(IGNORED_NAMES) do
    PRESERVED_TARGET_NAMES[k] = v
end

-- Erstelle Verzeichnisse
path_mkdir_p(GIT_DIR)
path_mkdir_p(BACKUP_DIR)
path_mkdir_p(path_dirname(LOG_FILE))

-- Logging
local function log(message, level)
    level = level or "INFO"
    local timestamp = os.date("%Y-%m-%d %H:%M:%S")
    local entry = "[" .. timestamp .. "] [" .. level .. "] " .. message
    print(entry)
    local f = io.open(LOG_FILE, "a")
    if f then
        f:write(entry .. "\n")
        f:close()
    end
end

-- Validierung
local function validate_skill(skill_dir)
    if RESERVED_SKILL_NAMES[path_basename(skill_dir)] then
        log("Validation failed: " .. path_basename(skill_dir) .. " is reserved and must not be synced as a skill", "ERROR")
        return false
    end
    if not path_exists(skill_dir .. "/SKILL.md") then
        log("Validation failed: " .. path_basename(skill_dir) .. " missing SKILL.md", "ERROR")
        return false
    end
    return true
end

local function is_ignored_path(rel_path)
    local parts = {}
    for part in rel_path:gmatch("[^/]+") do
        table.insert(parts, part)
    end
    for _, part in ipairs(parts) do
        if IGNORED_NAMES[part] then
            return true
        end
    end
    if rel_path:match("%.pyc$") then
        return true
    end
    return false
end

local function is_generated_duplicate_path(root_name, rel_path)
    local parts = {}
    for part in rel_path:gmatch("[^/]+") do
        table.insert(parts, part)
    end
    if #parts == 0 then
        return false
    end
    if parts[1] == root_name then
        return true
    end
    for i = 2, #parts do
        if parts[i] == parts[i - 1] then
            return true
        end
    end
    return false
end

local function iter_sync_files(root)
    local function walk(current_root)
        local handle = io.popen("ls -1 " .. current_root)
        local files = {}
        for line in handle:lines() do
            table.insert(files, line)
        end
        handle:close()
        local kept_dirs = {}
        for _, name in ipairs(files) do
            local full_path = current_root .. "/" .. name
            local rel_path = current_root == root and name or current_root:sub(#root + 2) .. "/" .. name
            if IGNORED_NAMES[name] or name:match("^__pycache__") then
                goto continue
            end
            if is_generated_duplicate_path(path_basename(root), rel_path) then
                goto continue
            end
            if path_isdir(full_path) then
                table.insert(kept_dirs, name)
            end
            ::continue::
        end
        for _, dir in ipairs(kept_dirs) do
            walk(current_root .. "/" .. dir)
        end
        for _, name in ipairs(files) do
            local full_path = current_root .. "/" .. name
            local rel_path = current_root == root and name or current_root:sub(#root + 2) .. "/" .. name
            if IGNORED_NAMES[name] or name:match("%.pyc$") then
                goto continue
            end
            if is_ignored_path(rel_path) then
                goto continue
            end
            if is_generated_duplicate_path(path_basename(root), rel_path) then
                goto continue
            end
            if name == "SKILL.md" and rel_path ~= "SKILL.md" then
                goto continue
            end
            if not path_exists(full_path) or path_isdir(full_path) then
                goto continue
            end
            yield(full_path, rel_path)
            ::continue::
        end
    end
    return walk(root)
end

local function copy_ignore(names)
    local result = {}
    for _, name in ipairs(names) do
        if IGNORED_NAMES[name] or name:match("%.pyc$") then
            table.insert(result, name)
        end
    end
    return result
end

local function reset_sync_target(target)
    path_mkdir_p(target)
    local handle = io.popen("ls -1 " .. target)
    local children = {}
    for line in handle:lines() do
        table.insert(children, line)
    end
    handle:close()
    for _, name in ipairs(children) do
        local child_path = target .. "/" .. name
        if PRESERVED_TARGET_NAMES[name] then
            goto continue
        end
        if path_isdir(child_path) then
            path_remove_recursive(child_path)
        else
            os.execute("rm -f " .. child_path)
        end
        ::continue::
    end
end

local function copy_sync_files(source, target)
    reset_sync_target(target)
    for src_file, rel_path in iter_sync_files(source) do
        local dest_file = target .. "/" .. rel_path
        local dest_dir = path_dirname(dest_file)
        path_mkdir_p(dest_dir)
        path_copy_file(src_file, dest_file)
    end
end

-- Backup
local function create_backup(source, skill_name)
    local timestamp = os.date("%Y%m%d_%H%M%S")
    local backup_path = BACKUP_DIR .. "/" .. skill_name .. "_" .. timestamp
    
    if path_exists(backup_path) then
        local success, err = pcall(path_remove_recursive, backup_path)
        if not success then
            log("Failed to remove existing backup " .. backup_path .. ": " .. tostring(err), "ERROR")
            return false
        end
        log("Removed existing backup: " .. backup_path)
    end
    
    local success, err = pcall(path_copy_dir, source, backup_path, function(name)
        return IGNORED_NAMES[name] or name:match("%.pyc$")
    end)
    if not success then
        log("Backup failed: " .. tostring(err), "ERROR")
        return false
    end
    log("Backup created: " .. backup_path)
    return true
end

-- Hash-Vergleich
local function get_file_hash(file_path)
    if not path_exists(file_path) or path_isdir(file_path) then
        return ""
    end
    return sha256_file(file_path)
end

-- Sync Richtung ClawHub → Git
local function sync_to_git(skill_name, dry_run)
    dry_run = dry_run or true
    local source = CLAWHUB_DIR .. "/" .. skill_name
    local target = GIT_DIR .. "/" .. skill_name
    
    if not validate_skill(source) then
        return false
    end
    
    if not dry_run and path_exists(target) then
        create_backup(target, skill_name)
    end
    
    local changes = {}
    for src_file, rel_path in iter_sync_files(source) do
        local tgt_file = target .. "/" .. rel_path
        if not path_exists(tgt_file) then
            table.insert(changes, "ADD " .. rel_path)
        elseif get_file_hash(src_file) ~= get_file_hash(tgt_file) then
            table.insert(changes, "UPDATE " .. rel_path)
        end
    end
    
    if dry_run then
        log("DRY-RUN: " .. skill_name .. " - " .. #changes .. " changes")
        for _, change in ipairs(changes) do
            log("  " .. change)
        end
        return true
    end
    
    log("SYNC: " .. skill_name .. " - Applying " .. #changes .. " changes")
    copy_sync_files(source, target)
    log("SYNC: " .. skill_name .. " - Complete")
    return true
end

-- Sync Richtung Git → ClawHub
local function sync_to_clawhub(skill_name, dry_run)
    dry_run = dry_run or true
    local source = GIT_DIR .. "/" .. skill_name
    local target = CLAWHUB_DIR .. "/" .. skill_name
    
    if not validate_skill(source) then
        return false
    end
    
    if not dry_run and path_exists(target) then
        create_backup(target, skill_name)
    end
    
    local changes = {}
    for src_file, rel_path in iter_sync_files(source) do
        local tgt_file = target .. "/" .. rel_path
        if not path_exists(tgt_file) then
            table.insert(changes, "ADD " .. rel_path)
        elseif get_file_hash(src_file) ~= get_file_hash(tgt_file) then
            table.insert(changes, "UPDATE " .. rel_path)
        end
    end
    
    if dry_run then
        log("DRY-RUN: " .. skill_name .. " - " .. #changes .. " changes")
        for _, change in ipairs(changes) do
            log("  " .. change)
        end
        return true
    end
    
    log("SYNC: " .. skill_name .. " - Applying " .. #changes .. " changes")
    copy_sync_files(source, target)
    log("SYNC: " .. skill_name .. " - Complete")
    return true
end

-- Hauptfunktion
local function main()
    local args = {}
    for i, arg in ipairs(arg) do
        if arg == "--skill" and arg[i + 1] then
            args.skill = arg[i + 1]
            i = i + 1
        elseif arg == "--direction" and arg[i + 1] then
            args.direction = arg[i + 1]
            i = i + 1
        elseif arg == "--dry-run" then
            args.dry_run = true
        elseif arg == "--force" then
            args.force = true
        end
    end
    
    if not args.skill or not args.direction then
        print("Usage: " .. arg[0] .. " --skill <name> --direction [to-git|to-clawhub] [--dry-run] [--force]")
        return
    end
    
    log("Starting sync: " .. args.skill .. " (" .. args.direction .. ")")
    
    local success
    if args.direction == "to-git" then
        success = sync_to_git(args.skill, not args.force)
    else
        success = sync_to_clawhub(args.skill, not args.force)
    end
    
    if not success then
        log("Sync failed", "ERROR")
        os.exit(1)
    end
    
    log("Sync completed")
end

main()
