#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "3758c474b3dcfdf5d97537e95889da5b0b7a0efee0515ca37e39b9e57c2b73ad", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "lua"}
-- sync_agent.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

-- Permanenter ClawHub ↔ Git Sync Agent
-- Multi-Node-fähig, stündliche Ausführung

package.path = package.path .. ";/home/openclaw/.openclaw/workspace/scripts/?.lua"

local lfs = require("lfs")
local json = require("cjson")
local sync_module = require("sync_clawhub_git")

local sync_to_git = sync_module.sync_to_git
local sync_to_clawhub = sync_module.sync_to_clawhub
local log = sync_module.log
local validate_skill = sync_module.validate_skill
local get_file_hash = sync_module.get_file_hash

local CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
local GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills"
local STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
local BACKUP_ROOT = "/home/openclaw/.openclaw/workspace/backups/sync_agent"

if type(json.encode_empty_table_as_object) == "function" then
    pcall(json.encode_empty_table_as_object, false)
end

local function is_dir(path)
    local attrs = lfs.attributes(path)
    return attrs ~= nil and attrs.mode == "directory"
end

local function is_file(path)
    local attrs = lfs.attributes(path)
    return attrs ~= nil and attrs.mode == "file"
end

local function exists(path)
    return lfs.attributes(path) ~= nil
end

local function join_path(left, right)
    if left:sub(-1) == "/" then
        return left .. right
    end
    return left .. "/" .. right
end

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function run_command(command)
    local ok, _, code = os.execute(command)
    if type(ok) == "number" then
        return ok == 0
    end
    return ok == true and (code == nil or code == 0)
end

local function mkdir_p(path)
    if is_dir(path) then
        return
    end
    local parent = path:match("^(.*)/[^/]+$")
    if parent and parent ~= "" and parent ~= path then
        mkdir_p(parent)
    end
    local ok, err = lfs.mkdir(path)
    if not ok and not is_dir(path) then
        error(err or ("Could not create directory: " .. path))
    end
end

local function make_array()
    local value = {}
    if json.array_mt then
        return setmetatable(value, json.array_mt)
    end
    return value
end

local function load_state()
    -- Lädt den Sync-State.
    if exists(STATE_FILE) then
        local file, err = io.open(STATE_FILE, "r")
        if not file then
            error(err)
        end
        local contents = file:read("*a")
        file:close()
        return json.decode(contents)
    end
    return {
        sync_history = make_array(),
        pending = make_array()
    }
end

local function save_state(state)
    -- Speichert den Sync-State.
    local parent = STATE_FILE:match("^(.*)/[^/]+$")
    if parent then
        mkdir_p(parent)
    end
    local file, err = io.open(STATE_FILE, "w")
    if not file then
        error(err)
    end
    file:write(json.encode(state))
    file:write("\n")
    file:close()
end

local function get_skill_names(directory)
    local names = {}
    local iter, state, var = lfs.dir(directory)
    if not iter then
        error(state or ("Could not list directory: " .. directory))
    end

    for name in iter, state, var do
        if name ~= "." and name ~= ".."
            and name:sub(1, 1) ~= "."
            and name:sub(1, 1) ~= "_"
        then
            local path = join_path(directory, name)
            if is_dir(path) and is_file(join_path(path, "SKILL.md")) then
                names[name] = true
            end
        end
    end
    return names
end

local function get_all_skills()
    -- Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen.
    local skills = get_skill_names(CLAWHUB_DIR)
    local git_skills = get_skill_names(GIT_DIR)
    for name in pairs(git_skills) do
        skills[name] = true
    end
    return skills
end

local function init_git_repo(skill_path, skill_name)
    -- Initialisiert das Git-Repo, falls nötig.
    local git_dir = join_path(skill_path, ".git")
    if not exists(git_dir) then
        local quoted_path = shell_quote(skill_path)
        run_command("cd " .. quoted_path .. " && git init >/dev/null 2>&1")
        run_command("cd " .. quoted_path .. " && git add . >/dev/null 2>&1")
        run_command(
            "cd " .. quoted_path .. " && git commit -m "
                .. shell_quote("Initial commit: " .. skill_name .. " skill")
                .. " >/dev/null 2>&1"
        )
        log("Git initialized for " .. skill_name)
    end
end

local function backup_skill_dir(skill_path, skill_name)
    -- Erstellt ein mit Zeitstempel versehenes tar.gz-Backup eines Skill-Verzeichnisses.
    if not exists(skill_path) then
        return
    end

    local timestamp = os.date("%Y%m%d%H%M%S")
    local backup_dir = join_path(BACKUP_ROOT, timestamp)
    mkdir_p(backup_dir)

    local archive_name = skill_name .. "_" .. timestamp .. ".tar.gz"
    local archive_path = join_path(backup_dir, archive_name)
    local archive_base = archive_path:gsub("%.tar%.gz$", "")
    run_command(
        "tar -czf " .. shell_quote(archive_base .. ".tar.gz")
            .. " -C " .. shell_quote(skill_path) .. " . >/dev/null 2>&1"
    )
    log("Backup created for " .. skill_name .. " at " .. archive_path)
end

local function get_hashes(skill_dir)
    -- Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner.
    local hashes = {}

    local function walk(directory, relative_directory)
        local iter, state, var = lfs.dir(directory)
        if not iter then
            error(state or ("Could not list directory: " .. directory))
        end

        for name in iter, state, var do
            if name ~= "." and name ~= ".." then
                local path = join_path(directory, name)
                local relative_path = relative_directory == ""
                    and name
                    or (relative_directory .. "/" .. name)

                if not path:find(".git", 1, true) then
                    local attrs = lfs.attributes(path)
                    if attrs and attrs.mode == "directory" then
                        walk(path, relative_path)
                    elseif attrs and attrs.mode == "file" then
                        hashes[relative_path] = get_file_hash(path)
                    end
                end
            end
        end
    end

    walk(skill_dir, "")
    return hashes
end

local function hashes_equal(left, right)
    for key, value in pairs(left) do
        if right[key] ~= value then
            return false
        end
    end
    for key in pairs(right) do
        if left[key] == nil then
            return false
        end
    end
    return true
end

local function sync_skill_bidirectional(skill_name, dry_run)
    -- Bidirektionale Synchronisation eines Skills.
    local clawhub_path = join_path(CLAWHUB_DIR, skill_name)
    local git_path = join_path(GIT_DIR, skill_name)

    -- Fall 1: Nur in ClawHub → zu Git.
    if exists(clawhub_path) and not exists(git_path) then
        log("NEW in ClawHub: " .. skill_name .. " → syncing to Git")
        if not dry_run then
            backup_skill_dir(clawhub_path, skill_name .. "_clawhub")
        end
        if sync_to_git(skill_name, dry_run) then
            if not dry_run then
                init_git_repo(git_path, skill_name)
            end
            return "synced_to_git"
        end

    -- Fall 2: Nur in Git → zu ClawHub.
    elseif exists(git_path) and not exists(clawhub_path) then
        log("NEW in Git: " .. skill_name .. " → syncing to ClawHub")
        if not dry_run then
            backup_skill_dir(git_path, skill_name .. "_git")
        end
        if sync_to_clawhub(skill_name, dry_run) then
            return "synced_to_clawhub"
        end

    -- Fall 3: In beiden vorhanden → vergleiche Datei-Hashes.
    elseif exists(clawhub_path) and exists(git_path) then
        if not validate_skill(clawhub_path) then
            log("Validation failed for ClawHub skill: " .. skill_name, "ERROR")
            return "error"
        end
        if not validate_skill(git_path) then
            log("Validation failed for Git skill: " .. skill_name, "ERROR")
            return "error"
        end

        local clawhub_hashes = get_hashes(clawhub_path)
        local git_hashes = get_hashes(git_path)

        if not hashes_equal(clawhub_hashes, git_hashes) then
            log("Content difference detected for: " .. skill_name)

            -- Bei Unterschieden wird ClawHub bevorzugt, sofern es nicht älter ist.
            local clawhub_mtime = lfs.attributes(clawhub_path, "modification") or 0
            local git_mtime = lfs.attributes(git_path, "modification") or 0
            local direction = clawhub_mtime >= git_mtime and "to-git" or "to-clawhub"
            log("UPDATE: " .. skill_name .. " → syncing " .. direction)

            if not dry_run then
                backup_skill_dir(clawhub_path, skill_name .. "_clawhub")
                backup_skill_dir(git_path, skill_name .. "_git")
            end

            local sync_function = direction == "to-git" and sync_to_git or sync_to_clawhub
            if sync_function(skill_name, dry_run) then
                if not dry_run and direction == "to-git" then
                    local quoted_path = shell_quote(git_path)
                    run_command("cd " .. quoted_path .. " && git add . >/dev/null 2>&1")
                    run_command(
                        "cd " .. quoted_path .. " && git commit -m "
                            .. shell_quote(
                                "Sync from ClawHub content diff: "
                                    .. os.date("%Y-%m-%d %H:%M")
                            )
                            .. " >/dev/null 2>&1"
                    )
                end
                return direction == "to-git" and "updated_git" or "updated_clawhub"
            end

            log("Failed to sync " .. skill_name .. " to Git after content diff", "ERROR")
            return "error"
        end

        log("Content is identical for: " .. skill_name)
        return "no_change"
    end

    return "no_change"
end

local function format_list(values)
    local parts = {}
    for i, value in ipairs(values) do
        parts[i] = "'" .. tostring(value):gsub("\\", "\\\\"):gsub("'", "\\'") .. "'"
    end
    return "[" .. table.concat(parts, ", ") .. "]"
end

local function main()
    local dry_run = false
    for _, argument in ipairs(arg or {}) do
        if argument == "--dry-run" then
            dry_run = true
        else
            io.stderr:write("Usage: sync_agent.lua [--dry-run]\n")
            os.exit(2)
        end
    end

    log("=== ClawHub ↔ Git Sync Agent gestartet ===")

    local state = load_state()
    local all_skills = get_all_skills()
    local skills = {}
    for skill in pairs(all_skills) do
        skills[#skills + 1] = skill
    end
    table.sort(skills)
    log("Gefundene Skills: " .. #skills)

    local results = {
        synced_to_git = make_array(),
        synced_to_clawhub = make_array(),
        updated_git = make_array(),
        updated_clawhub = make_array(),
        no_change = make_array(),
        errors = make_array()
    }

    for _, skill in ipairs(skills) do
        local ok, result = pcall(sync_skill_bidirectional, skill, dry_run)
        if ok then
            if results[result] then
                results[result][#results[result] + 1] = skill
            else
                log("ERROR syncing " .. skill .. ": unknown result " .. tostring(result), "ERROR")
                results.errors[#results.errors + 1] = skill
            end
        else
            log("ERROR syncing " .. skill .. ": " .. tostring(result), "ERROR")
            results.errors[#results.errors + 1] = skill
        end
    end

    -- Zusammenfassung.
    log("\n=== SYNC ZUSAMMENFASSUNG ===")
    log("Neu in Git: " .. #results.synced_to_git .. " - " .. format_list(results.synced_to_git))
    log("Neu in ClawHub: " .. #results.synced_to_clawhub .. " - " .. format_list(results.synced_to_clawhub))
    log("Git aktualisiert: " .. #results.updated_git .. " - " .. format_list(results.updated_git))
    log("ClawHub aktualisiert: " .. #results.updated_clawhub .. " - " .. format_list(results.updated_clawhub))
    log("Keine Änderung: " .. #results.no_change)
    log("Fehler: " .. #results.errors .. " - " .. format_list(results.errors))

    -- Ein Dry-Run bleibt vollständig nicht-mutierend, abgesehen vom Audit-Log.
    if not dry_run then
        if state.sync_history == nil then
            state.sync_history = make_array()
        end
        state.sync_history[#state.sync_history + 1] = {
            timestamp = os.date("%Y-%m-%dT%H:%M:%S"),
            results = results
        }

        -- Nur die letzten 100 Einträge behalten.
        while #state.sync_history > 100 do
            table.remove(state.sync_history, 1)
        end
        save_state(state)
    end

    log("=== Sync Agent beendet ===\n")
end

main()
