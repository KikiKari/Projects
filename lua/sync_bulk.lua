#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "2c9311e04f9e372a5565284a0ad725b8064d6041199e6e5e720d83776c11f6b8", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "lua"}
-- sync_bulk.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
-- auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

-- Bulk Sync - Synchronisiert alle Skills

package.path = "/home/openclaw/.openclaw/workspace/scripts/?.lua;" .. package.path
local sync_module = require("sync_clawhub_git")
local sync_to_git = sync_module.sync_to_git
local sync_to_clawhub = sync_module.sync_to_clawhub
local log = sync_module.log
local validate_skill = sync_module.validate_skill

local CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
local GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills"

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function command_output(command)
    local pipe = io.popen(command, "r")
    if not pipe then
        error("Could not run command")
    end
    local output = pipe:read("*a")
    pipe:close()
    return output
end

local function directory_exists(path)
    local result = os.execute("test -d " .. shell_quote(path) .. " 2>/dev/null")
    return result == true or result == 0
end

local function path_exists(path)
    local result = os.execute("test -e " .. shell_quote(path) .. " 2>/dev/null")
    return result == true or result == 0
end

local function list_directories(path)
    local output = command_output(
        "find " .. shell_quote(path) ..
        " -mindepth 1 -maxdepth 1 -type d -printf '%f\\0' 2>/dev/null"
    )
    local directories = {}
    for name in output:gmatch("([^%z]+)%z") do
        if name:sub(1, 1) ~= "." then
            directories[#directories + 1] = name
        end
    end
    return directories
end

local function max_file_mtime(path, exclude_git_paths)
    local output = command_output(
        "find " .. shell_quote(path) .. " -type f -printf '%T@ %p\\0' 2>/dev/null"
    )
    local maximum = nil

    for entry in output:gmatch("([^%z]+)%z") do
        local timestamp, file_path = entry:match("^([^ ]+) (.*)$")
        if timestamp and file_path
            and not (exclude_git_paths and file_path:find(".git", 1, true)) then
            local mtime = tonumber(timestamp)
            if mtime and (maximum == nil or mtime > maximum) then
                maximum = mtime
            end
        end
    end

    if maximum == nil then
        error("max() arg is an empty sequence")
    end
    return maximum
end

local function sync_all_skills(dry_run)
    if dry_run == nil then
        dry_run = true
    end

    local all_skills = {}
    if directory_exists(CLAWHUB_DIR) then
        for _, name in ipairs(list_directories(CLAWHUB_DIR)) do
            all_skills[name] = true
        end
    end
    if directory_exists(GIT_DIR) then
        for _, name in ipairs(list_directories(GIT_DIR)) do
            all_skills[name] = true
        end
    end

    local skills = {}
    for name in pairs(all_skills) do
        skills[#skills + 1] = name
    end
    table.sort(skills)

    log("Bulk Sync: " .. #skills .. " Skills gefunden")

    local results = {
        synced = {},
        skipped = {},
        failed = {}
    }

    for _, skill in ipairs(skills) do
        local clawhub_path = CLAWHUB_DIR .. "/" .. skill
        local git_path = GIT_DIR .. "/" .. skill

        local ok, err = pcall(function()
            -- Nur in ClawHub → zu Git
            if path_exists(clawhub_path) and not path_exists(git_path) then
                if validate_skill(clawhub_path) then
                    log("Syncing " .. skill .. " to Git...")
                    if sync_to_git(skill, dry_run) then
                        results.synced[#results.synced + 1] = skill .. " → Git"
                    else
                        results.failed[#results.failed + 1] = skill
                    end
                else
                    results.skipped[#results.skipped + 1] = skill .. " (validation failed)"
                end

            -- Nur in Git → zu ClawHub
            elseif path_exists(git_path) and not path_exists(clawhub_path) then
                if validate_skill(git_path) then
                    log("Syncing " .. skill .. " to ClawHub...")
                    if sync_to_clawhub(skill, dry_run) then
                        results.synced[#results.synced + 1] = skill .. " → ClawHub"
                    else
                        results.failed[#results.failed + 1] = skill
                    end
                else
                    results.skipped[#results.skipped + 1] = skill .. " (validation failed)"
                end

            -- In beiden - prüfe ob Update nötig
            elseif path_exists(clawhub_path) and path_exists(git_path) then
                -- Vereinfachte Prüfung
                local clawhub_mtime = max_file_mtime(clawhub_path, false)
                local git_mtime = max_file_mtime(git_path, true)

                if math.abs(clawhub_mtime - git_mtime) > 60 then
                    if clawhub_mtime > git_mtime then
                        log("Updating " .. skill .. " in Git...")
                        if sync_to_git(skill, dry_run) then
                            results.synced[#results.synced + 1] = skill .. " → Git (update)"
                        else
                            results.failed[#results.failed + 1] = skill
                        end
                    else
                        log("Updating " .. skill .. " in ClawHub...")
                        if sync_to_clawhub(skill, dry_run) then
                            results.synced[#results.synced + 1] = skill .. " → ClawHub (update)"
                        else
                            results.failed[#results.failed + 1] = skill
                        end
                    end
                else
                    results.skipped[#results.skipped + 1] = skill .. " (already synced)"
                end
            end
        end)

        if not ok then
            log("Error processing " .. skill .. ": " .. tostring(err), "ERROR")
            results.failed[#results.failed + 1] = skill
        end
    end

    -- Zusammenfassung
    print("\n" .. string.rep("=", 60))
    print("Bulk Sync " .. (dry_run and "DRY-RUN" or "EXECUTED") .. " - Zusammenfassung")
    print(string.rep("=", 60))
    print("✅ Synchronisiert: " .. #results.synced)
    for _, item in ipairs(results.synced) do
        print("   - " .. item)
    end
    print("\n⏭️  Übersprungen: " .. #results.skipped)
    if #results.skipped <= 10 then
        for _, item in ipairs(results.skipped) do
            print("   - " .. item)
        end
    else
        print("   - " .. #results.skipped .. " Skills (bereits synchron oder Validierung fehlgeschlagen)")
    end
    print("\n❌ Fehlgeschlagen: " .. #results.failed)
    for _, item in ipairs(results.failed) do
        print("   - " .. item)
    end
    print(string.rep("=", 60))
end

local function main()
    local dry_run = false
    local execute = false

    for index = 1, #arg do
        if arg[index] == "--dry-run" then
            dry_run = true
        elseif arg[index] == "--execute" then
            execute = true
        elseif arg[index] == "--help" or arg[index] == "-h" then
            print("usage: " .. (arg[0] or "sync_bulk.lua") .. " [--dry-run] [--execute]")
            print("Bulk Sync für alle Skills")
            print("  --dry-run   Nur Änderungen anzeigen")
            print("  --execute   Sync ausführen")
            os.exit(0)
        else
            io.stderr:write("usage: " .. (arg[0] or "sync_bulk.lua") .. " [--dry-run] [--execute]\n")
            io.stderr:write("error: unrecognized argument '" .. arg[index] .. "'\n")
            os.exit(2)
        end
    end

    if not dry_run and not execute then
        print("Bitte --dry-run oder --execute angeben")
        os.exit(1)
    end

    sync_all_skills(dry_run)
end

if ... == nil then
    main()
end
