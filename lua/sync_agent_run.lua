#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "fcc62a6bcdd05909d171c2192cfa071495c91d4328187b0b12f1f0395c89ec38", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "lua"}
-- sync_agent_run.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
-- auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

package.path = package.path .. ";/home/openclaw/.openclaw/workspace/scripts/?.lua"

local lfs = require("lfs")
local sync_module = require("sync_clawhub_git")
local sync_to_git = sync_module.sync_to_git
local sync_to_clawhub = sync_module.sync_to_clawhub
local log = sync_module.log
local validate_skill = sync_module.validate_skill

local CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
local GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills"

local function path_join(base, name)
    return base .. "/" .. name
end

local function file_mtime(path)
    local ok, result = pcall(function()
        local latest = 0

        local function walk(dir)
            for entry in lfs.dir(dir) do
                if entry ~= "." and entry ~= ".." then
                    local full_path = path_join(dir, entry)
                    local attributes = lfs.attributes(full_path)
                    if attributes then
                        if attributes.mode == "file" and not full_path:find(".git", 1, true) then
                            if attributes.modification > latest then
                                latest = attributes.modification
                            end
                        elseif attributes.mode == "directory" then
                            local link_attributes = lfs.symlinkattributes(full_path)
                            if link_attributes and link_attributes.mode == "directory" then
                                walk(full_path)
                            end
                        end
                    end
                end
            end
        end

        walk(path)
        return latest
    end)

    if ok then
        return result
    end
    return 0
end

local function list_skill_directories(path)
    local skills = {}
    for entry in lfs.dir(path) do
        if entry ~= "." and entry ~= ".." and entry:sub(1, 1) ~= "." then
            local attributes = lfs.attributes(path_join(path, entry))
            if attributes and attributes.mode == "directory" then
                skills[#skills + 1] = entry
            end
        end
    end
    return skills
end

local function make_set(values)
    local set = {}
    for _, value in ipairs(values) do
        set[value] = true
    end
    return set
end

local function sorted_difference(left, right)
    local result = {}
    local right_set = make_set(right)
    for _, value in ipairs(left) do
        if not right_set[value] then
            result[#result + 1] = value
        end
    end
    table.sort(result)
    return result
end

local function sorted_intersection(left, right)
    local result = {}
    local right_set = make_set(right)
    for _, value in ipairs(left) do
        if right_set[value] then
            result[#result + 1] = value
        end
    end
    table.sort(result)
    return result
end

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function now_iso()
    return os.date("%Y-%m-%dT%H:%M:%S")
end

local function now_commit_time()
    return os.date("%Y-%m-%d %H:%M")
end

local function array()
    return setmetatable({}, { __json_array = true })
end

local function object(order)
    return setmetatable({}, { __json_order = order })
end

local function json_escape(value)
    return '"' .. value:gsub('[%z\1-\31\\"]', function(char)
        local replacements = {
            ['"'] = '\\"',
            ["\\"] = "\\\\",
            ["\b"] = "\\b",
            ["\f"] = "\\f",
            ["\n"] = "\\n",
            ["\r"] = "\\r",
            ["\t"] = "\\t",
        }
        return replacements[char] or string.format("\\u%04x", char:byte())
    end) .. '"'
end

local function json_encode(value, depth)
    local value_type = type(value)
    if value_type == "string" then
        return json_escape(value)
    elseif value_type == "number" then
        return tostring(value)
    elseif value_type == "boolean" then
        return value and "true" or "false"
    elseif value_type ~= "table" then
        return "null"
    end

    local indent = string.rep("  ", depth)
    local child_indent = string.rep("  ", depth + 1)
    local metadata = getmetatable(value) or {}

    if metadata.__json_array then
        if #value == 0 then
            return "[]"
        end

        local entries = {}
        for index, item in ipairs(value) do
            entries[#entries + 1] = child_indent .. json_encode(item, depth + 1)
        end
        return "[\n" .. table.concat(entries, ",\n") .. "\n" .. indent .. "]"
    end

    local keys = {}
    if metadata.__json_order then
        for _, key in ipairs(metadata.__json_order) do
            if value[key] ~= nil then
                keys[#keys + 1] = key
            end
        end
    else
        for key in pairs(value) do
            keys[#keys + 1] = key
        end
        table.sort(keys)
    end

    if #keys == 0 then
        return "{}"
    end

    local entries = {}
    for _, key in ipairs(keys) do
        entries[#entries + 1] = child_indent
            .. json_escape(tostring(key))
            .. ": "
            .. json_encode(value[key], depth + 1)
    end
    return "{\n" .. table.concat(entries, ",\n") .. "\n" .. indent .. "}"
end

log(string.rep("=", 70))
log("CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF")
log("Zeitstempel: " .. now_iso())
log(string.rep("=", 70))

local clawhub_skills = list_skill_directories(CLAWHUB_DIR)
local git_skills = list_skill_directories(GIT_DIR)

local results = object({
    "synced_to_git",
    "synced_to_clawhub",
    "up_to_date",
    "errors",
})
results.synced_to_git = array()
results.synced_to_clawhub = array()
results.up_to_date = array()
results.errors = array()

-- 1. NEU in ClawHub → zu Git syncen
log("\n[PHASE 1] ClawHub → Git Synchronisation")
log(string.rep("-", 40))

local new_in_clawhub = sorted_difference(clawhub_skills, git_skills)
for _, skill in ipairs(new_in_clawhub) do
    local ok, err = pcall(function()
        if validate_skill(path_join(CLAWHUB_DIR, skill)) then
            log("→ Synchronisiere " .. skill .. " zu Git...")
            if sync_to_git(skill, false) then
                local git_path = path_join(GIT_DIR, skill)
                os.execute("git -C " .. shell_quote(git_path) .. " init -q 2>/dev/null")
                os.execute("git -C " .. shell_quote(git_path) .. " add . -f 2>/dev/null")
                os.execute(
                    "git -C " .. shell_quote(git_path)
                        .. " commit -m " .. shell_quote("Initial: " .. skill)
                        .. " -q 2>/dev/null"
                )
                results.synced_to_git[#results.synced_to_git + 1] = skill
                log("  ✓ " .. skill .. " synchronisiert & Git initialisiert")
            else
                results.errors[#results.errors + 1] = skill .. " (sync failed)"
            end
        else
            results.errors[#results.errors + 1] = skill .. " (invalid)"
        end
    end)

    if not ok then
        log("  ✗ ERROR: " .. skill .. " - " .. tostring(err), "ERROR")
        results.errors[#results.errors + 1] = skill .. " (exception)"
    end
end

-- 2. In beiden - prüfe Änderungen
log("\n[PHASE 2] Prüfe existierende Skills auf Änderungen")
log(string.rep("-", 40))

local in_both = sorted_intersection(clawhub_skills, git_skills)
for _, skill in ipairs(in_both) do
    local ok, err = pcall(function()
        local c_mtime = file_mtime(path_join(CLAWHUB_DIR, skill))
        local g_mtime = file_mtime(path_join(GIT_DIR, skill))
        local diff = c_mtime - g_mtime

        if math.abs(diff) > 60 then
            if diff > 0 then
                log(string.format("→ %s: ClawHub neuer (+%.0fs) → sync zu Git", skill, diff))
                if sync_to_git(skill, false) then
                    local git_path = path_join(GIT_DIR, skill)
                    os.execute("git -C " .. shell_quote(git_path) .. " add . -f 2>/dev/null")
                    local commit_time = now_commit_time()
                    os.execute(
                        "git -C " .. shell_quote(git_path)
                            .. " commit -m "
                            .. shell_quote("Sync from ClawHub: " .. commit_time)
                            .. " -q 2>/dev/null"
                    )
                    results.synced_to_git[#results.synced_to_git + 1] = skill
                else
                    results.errors[#results.errors + 1] = skill .. " (update failed)"
                end
            else
                log(string.format("→ %s: Git neuer (+%.0fs) → sync zu ClawHub", skill, math.abs(diff)))
                if sync_to_clawhub(skill, false) then
                    results.synced_to_clawhub[#results.synced_to_clawhub + 1] = skill
                else
                    results.errors[#results.errors + 1] = skill .. " (update failed)"
                end
            end
        else
            results.up_to_date[#results.up_to_date + 1] = skill
        end
    end)

    if not ok then
        log("  ✗ ERROR: " .. skill .. " - " .. tostring(err), "ERROR")
        results.errors[#results.errors + 1] = skill .. " (exception)"
    end
end

-- ZUSAMMENFASSUNG
log("\n" .. string.rep("=", 70))
log("SYNCHRONISATION ABGESCHLOSSEN")
log(string.rep("=", 70))
log(string.format("Zu Git synchronisiert:     %d", #results.synced_to_git))
if #results.synced_to_git > 0 then
    log("  " .. table.concat(results.synced_to_git, ", "))
end
log(string.format("Zu ClawHub synchronisiert: %d", #results.synced_to_clawhub))
if #results.synced_to_clawhub > 0 then
    log("  " .. table.concat(results.synced_to_clawhub, ", "))
end
log(string.format("Bereits aktuell:           %d", #results.up_to_date))
log(string.format("Fehler:                    %d", #results.errors))
if #results.errors > 0 then
    log("  " .. table.concat(results.errors, ", "))
end
log(string.rep("=", 70))

-- Speichere State
local state_file = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
os.execute("mkdir -p " .. shell_quote("/home/openclaw/.openclaw/workspace/db"))
local state = object({ "last_run", "results" })
state.last_run = now_iso()
state.results = results

local file = assert(io.open(state_file, "w"))
file:write(json_encode(state, 0), "\n")
file:close()
log("State gespeichert: " .. state_file)
