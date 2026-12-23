#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "631be7d5933217d723883696c95b00bbe311ee78352911b05449591a69b595b8", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "lua"}
-- sync_status.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
-- auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

local lfs = require("lfs")

local CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
local GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills"
local STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json"

local function join_path(parent, child)
    return parent .. "/" .. child
end

local function exists(path)
    return lfs.attributes(path) ~= nil
end

local function is_directory(path)
    local attributes = lfs.attributes(path)
    return attributes ~= nil and attributes.mode == "directory"
end

local function list_directories(path)
    local directories = {}
    for entry in lfs.dir(path) do
        if entry ~= "." and entry ~= ".." and not entry:match("^%.") then
            local full_path = join_path(path, entry)
            if is_directory(full_path) then
                directories[#directories + 1] = entry
            end
        end
    end
    return directories
end

local function max_file_mtime(root, exclude_git_paths)
    local maximum = nil

    local function visit(path)
        for entry in lfs.dir(path) do
            if entry ~= "." and entry ~= ".." then
                local full_path = join_path(path, entry)
                local attributes = lfs.attributes(full_path)

                if attributes then
                    if attributes.mode == "directory" then
                        visit(full_path)
                    elseif attributes.mode == "file"
                        and (not exclude_git_paths or not full_path:find(".git", 1, true)) then
                        if maximum == nil or attributes.modification > maximum then
                            maximum = attributes.modification
                        end
                    end
                end
            end
        end
    end

    visit(root)
    if maximum == nil then
        error("no files found")
    end
    return maximum
end

local function check_skill_status(skill_name)
    local clawhub_path = join_path(CLAWHUB_DIR, skill_name)
    local git_path = join_path(GIT_DIR, skill_name)

    local status = {
        name = skill_name,
        in_clawhub = exists(clawhub_path),
        in_git = exists(git_path),
        has_git_repo = exists(join_path(git_path, ".git")) and exists(git_path) or false,
        status = "unknown",
        last_modified = {}
    }

    if status.in_clawhub and not status.in_git then
        status.status = "only_clawhub"
    elseif status.in_git and not status.in_clawhub then
        status.status = "only_git"
    elseif status.in_clawhub and status.in_git then
        local ok = pcall(function()
            local clawhub_mtime = max_file_mtime(clawhub_path, false)
            local git_mtime = max_file_mtime(git_path, true)

            status.last_modified.clawhub = os.date("%Y-%m-%d %H:%M:%S", clawhub_mtime)
            status.last_modified.git = os.date("%Y-%m-%d %H:%M:%S", git_mtime)

            if math.abs(clawhub_mtime - git_mtime) < 60 then
                status.status = "synced"
            elseif clawhub_mtime > git_mtime then
                status.status = "clawhub_newer"
            else
                status.status = "git_newer"
            end
        end)

        if not ok then
            status.status = "error"
        end
    end

    return status
end

local function utf8_character(codepoint)
    if codepoint <= 0x7F then
        return string.char(codepoint)
    elseif codepoint <= 0x7FF then
        return string.char(
            0xC0 + math.floor(codepoint / 0x40),
            0x80 + (codepoint % 0x40)
        )
    elseif codepoint <= 0xFFFF then
        return string.char(
            0xE0 + math.floor(codepoint / 0x1000),
            0x80 + (math.floor(codepoint / 0x40) % 0x40),
            0x80 + (codepoint % 0x40)
        )
    end

    return string.char(
        0xF0 + math.floor(codepoint / 0x40000),
        0x80 + (math.floor(codepoint / 0x1000) % 0x40),
        0x80 + (math.floor(codepoint / 0x40) % 0x40),
        0x80 + (codepoint % 0x40)
    )
end

local JSON_NULL = {}

local function decode_json(text)
    local position = 1
    local length = #text

    local function skip_whitespace()
        while position <= length and text:sub(position, position):match("%s") do
            position = position + 1
        end
    end

    local function parse_string()
        if text:sub(position, position) ~= '"' then
            error("expected JSON string")
        end
        position = position + 1

        local pieces = {}
        local start = position

        while position <= length do
            local character = text:sub(position, position)
            if character == '"' then
                pieces[#pieces + 1] = text:sub(start, position - 1)
                position = position + 1
                return table.concat(pieces)
            elseif character == "\\" then
                pieces[#pieces + 1] = text:sub(start, position - 1)
                position = position + 1
                local escape = text:sub(position, position)

                local replacements = {
                    ['"'] = '"',
                    ["\\"] = "\\",
                    ["/"] = "/",
                    ["b"] = "\b",
                    ["f"] = "\f",
                    ["n"] = "\n",
                    ["r"] = "\r",
                    ["t"] = "\t"
                }

                if replacements[escape] then
                    pieces[#pieces + 1] = replacements[escape]
                    position = position + 1
                elseif escape == "u" then
                    local hex = text:sub(position + 1, position + 4)
                    local codepoint = tonumber(hex, 16)
                    if not codepoint then
                        error("invalid JSON Unicode escape")
                    end
                    position = position + 5

                    if codepoint >= 0xD800 and codepoint <= 0xDBFF
                        and text:sub(position, position + 1) == "\\u" then
                        local low_hex = text:sub(position + 2, position + 5)
                        local low = tonumber(low_hex, 16)
                        if low and low >= 0xDC00 and low <= 0xDFFF then
                            codepoint = 0x10000
                                + (codepoint - 0xD800) * 0x400
                                + (low - 0xDC00)
                            position = position + 6
                        end
                    end

                    pieces[#pieces + 1] = utf8_character(codepoint)
                else
                    error("invalid JSON escape")
                end
                start = position
            else
                position = position + 1
            end
        end

        error("unterminated JSON string")
    end

    local parse_value

    local function parse_array()
        position = position + 1
        skip_whitespace()

        local result = {}
        if text:sub(position, position) == "]" then
            position = position + 1
            return result
        end

        while true do
            result[#result + 1] = parse_value()
            skip_whitespace()

            local character = text:sub(position, position)
            if character == "]" then
                position = position + 1
                return result
            elseif character ~= "," then
                error("expected ',' or ']' in JSON array")
            end

            position = position + 1
            skip_whitespace()
        end
    end

    local function parse_object()
        position = position + 1
        skip_whitespace()

        local result = {}
        local order = {}
        setmetatable(result, { __order = order })

        if text:sub(position, position) == "}" then
            position = position + 1
            return result
        end

        while true do
            local key = parse_string()
            skip_whitespace()
            if text:sub(position, position) ~= ":" then
                error("expected ':' in JSON object")
            end
            position = position + 1
            skip_whitespace()

            if result[key] == nil then
                order[#order + 1] = key
            end
            result[key] = parse_value()
            skip_whitespace()

            local character = text:sub(position, position)
            if character == "}" then
                position = position + 1
                return result
            elseif character ~= "," then
                error("expected ',' or '}' in JSON object")
            end

            position = position + 1
            skip_whitespace()
        end
    end

    parse_value = function()
        skip_whitespace()
        local character = text:sub(position, position)

        if character == '"' then
            return parse_string()
        elseif character == "{" then
            return parse_object()
        elseif character == "[" then
            return parse_array()
        elseif text:sub(position, position + 3) == "true" then
            position = position + 4
            return true
        elseif text:sub(position, position + 4) == "false" then
            position = position + 5
            return false
        elseif text:sub(position, position + 3) == "null" then
            position = position + 4
            return JSON_NULL
        else
            local number = text:sub(position):match(
                "^-?%d+%.?%d*[eE]?[+-]?%d*"
            )
            if not number or number == "" then
                error("invalid JSON value")
            end
            local value = tonumber(number)
            if value == nil then
                error("invalid JSON number")
            end
            position = position + #number
            return value
        end
    end

    local result = parse_value()
    skip_whitespace()
    if position <= length then
        error("unexpected data after JSON value")
    end
    return result
end

local function main()
    print(string.rep("=", 80))
    print("ClawHub ↔ Git Sync Status")
    print(string.rep("=", 80))
    print("Zeitpunkt: " .. os.date("%Y-%m-%d %H:%M:%S"))
    print()

    local all_skills = {}
    local skill_set = {}

    local function add_skills(path)
        if exists(path) then
            for _, name in ipairs(list_directories(path)) do
                if not skill_set[name] then
                    skill_set[name] = true
                    all_skills[#all_skills + 1] = name
                end
            end
        end
    end

    add_skills(CLAWHUB_DIR)
    add_skills(GIT_DIR)
    table.sort(all_skills)

    local categories = {
        synced = {},
        clawhub_newer = {},
        git_newer = {},
        only_clawhub = {},
        only_git = {},
        error = {}
    }

    for _, skill in ipairs(all_skills) do
        local status = check_skill_status(skill)
        categories[status.status][#categories[status.status] + 1] = status
    end

    print("📊 Gesamt: " .. #all_skills .. " Skills\n")

    if #categories.synced > 0 then
        print("✅ Synchronisiert (" .. #categories.synced .. ")")
        for _, status in ipairs(categories.synced) do
            print("   - " .. status.name)
        end
        print()
    end

    if #categories.clawhub_newer > 0 then
        print("🔄 ClawHub neuer (" .. #categories.clawhub_newer .. ")")
        for _, status in ipairs(categories.clawhub_newer) do
            print("   - " .. status.name .. " (ClawHub: "
                .. status.last_modified.clawhub .. ")")
        end
        print()
    end

    if #categories.git_newer > 0 then
        print("🔄 Git neuer (" .. #categories.git_newer .. ")")
        for _, status in ipairs(categories.git_newer) do
            print("   - " .. status.name .. " (Git: "
                .. status.last_modified.git .. ")")
        end
        print()
    end

    if #categories.only_clawhub > 0 then
        print("📦 Nur in ClawHub (" .. #categories.only_clawhub .. ")")
        for _, status in ipairs(categories.only_clawhub) do
            print("   - " .. status.name)
        end
        print()
    end

    if #categories.only_git > 0 then
        print("📁 Nur in Git (" .. #categories.only_git .. ")")
        for _, status in ipairs(categories.only_git) do
            print("   - " .. status.name)
        end
        print()
    end

    if #categories.error > 0 then
        print("❌ Fehler (" .. #categories.error .. ")")
        for _, status in ipairs(categories.error) do
            print("   - " .. status.name)
        end
        print()
    end

    if exists(STATE_FILE) then
        local file = assert(io.open(STATE_FILE, "r"))
        local contents = file:read("*a")
        file:close()

        local state = decode_json(contents)
        local last_sync = state.last_sync or {}
        local order = getmetatable(last_sync) and getmetatable(last_sync).__order or {}
        if #order > 0 then
            print("📅 Letzter automatischer Sync: " .. order[#order])
        end
    end

    print(string.rep("=", 80))
end

main()
