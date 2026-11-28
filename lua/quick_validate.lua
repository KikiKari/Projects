#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4071d1136a14a023a72bc62b64e10d6c514fe6337918342e30695d58cea85464", "source_sha256": "3e3cdceba2daa893e260551c8c5f09937f94be1153307185c7fc7c24c0896750", "target_language": "lua"}
-- quick_validate.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/quick_validate.py
-- auch in: OpenClaw@gateway2:skills/skill-creator/scripts/quick_validate.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[
Quick validation script for skills - minimal version
]]

local MAX_SKILL_NAME_LENGTH = 64

local function split_lines(str)
    local lines = {}
    for line in str:gmatch("[^\r\n]*") do
        table.insert(lines, line)
    end
    return lines
end

local function starts_with(str, start)
    return str:sub(1, #start) == start
end

local function ends_with(str, ending)
    return ending == "" or str:sub(-#ending) == ending
end

local function trim(str)
    return str:match("^%s*(.-)%s*$")
end

local function _extract_frontmatter(content)
    local lines = split_lines(content)
    if #lines == 0 or trim(lines[1]) ~= "---" then
        return nil
    end
    for i = 2, #lines do
        if trim(lines[i]) == "---" then
            local result = {}
            for j = 2, i - 1 do
                table.insert(result, lines[j])
            end
            return table.concat(result, "\n")
        end
    end
    return nil
end

local function _parse_simple_frontmatter(frontmatter_text)
    --[[
    Minimal fallback parser used when PyYAML is unavailable.
    Supports simple `key: value` mappings used by SKILL.md frontmatter.
    ]]
    local parsed = {}
    local current_key = nil
    
    for _, raw_line in ipairs(split_lines(frontmatter_text)) do
        local stripped = trim(raw_line)
        if stripped ~= "" and not starts_with(stripped, "#") then
            local is_indented = raw_line:sub(1,1):match("%s") ~= nil
            if is_indented then
                if current_key == nil then
                    return nil
                end
                local current_value = parsed[current_key]
                if current_value and current_value ~= "" then
                    parsed[current_key] = current_value .. "\n" .. stripped
                else
                    parsed[current_key] = stripped
                end
            else
                if not stripped:find(":") then
                    return nil
                end
                local key, value = stripped:match("^([^:]+):(.*)$")
                if not key then
                    return nil
                end
                key = trim(key)
                value = trim(value)
                if key == "" then
                    return nil
                end
                if (starts_with(value, '"') and ends_with(value, '"') and #value >= 2) or
                   (starts_with(value, "'") and ends_with(value, "'") and #value >= 2) then
                    value = value:sub(2, -2)
                end
                parsed[key] = value
                current_key = key
            end
        end
    end
    return parsed
end

local function file_exists(path)
    local file = io.open(path, "r")
    if file then
        file:close()
        return true
    else
        return false
    end
end

local function read_file(path)
    local file, err = io.open(path, "r")
    if not file then
        return nil, err
    end
    local content = file:read("*all")
    file:close()
    return content
end

local function validate_skill(skill_path)
    --[[Basic validation of a skill]]
    
    local skill_md = skill_path .. "/SKILL.md"
    if not file_exists(skill_md) then
        return false, "SKILL.md not found"
    end
    
    local content, err = read_file(skill_md)
    if not content then
        return false, "Could not read SKILL.md: " .. tostring(err)
    end
    
    local frontmatter_text = _extract_frontmatter(content)
    if not frontmatter_text then
        return false, "Invalid frontmatter format"
    end
    
    local frontmatter = _parse_simple_frontmatter(frontmatter_text)
    if not frontmatter then
        return false, "Invalid YAML in frontmatter: unsupported syntax without PyYAML installed"
    end
    
    local allowed_properties = {
        name = true,
        description = true,
        license = true,
        ["allowed-tools"] = true,
        metadata = true
    }
    
    local unexpected_keys = {}
    for key, _ in pairs(frontmatter) do
        if not allowed_properties[key] then
            table.insert(unexpected_keys, key)
        end
    end
    
    if #unexpected_keys > 0 then
        local allowed_list = {}
        for k, _ in pairs(allowed_properties) do
            table.insert(allowed_list, k)
        end
        table.sort(allowed_list)
        table.sort(unexpected_keys)
        
        local allowed = table.concat(allowed_list, ", ")
        local unexpected = table.concat(unexpected_keys, ", ")
        return false, "Unexpected key(s) in SKILL.md frontmatter: " .. unexpected .. ". Allowed properties are: " .. allowed
    end
    
    if not frontmatter.name then
        return false, "Missing 'name' in frontmatter"
    end
    
    if not frontmatter.description then
        return false, "Missing 'description' in frontmatter"
    end
    
    local name = frontmatter.name
    if type(name) ~= "string" then
        return false, "Name must be a string, got " .. type(name)
    end
    name = trim(name)
    if name ~= "" then
        if not name:match("^[a-z0-9-]+$") then
            return false, "Name '" .. name .. "' should be hyphen-case (lowercase letters, digits, and hyphens only)"
        end
        if name:sub(1,1) == "-" or name:sub(-1) == "-" or name:find("--") then
            return false, "Name '" .. name .. "' cannot start/end with hyphen or contain consecutive hyphens"
        end
        if #name > MAX_SKILL_NAME_LENGTH then
            return false, "Name is too long (" .. #name .. " characters). Maximum is " .. MAX_SKILL_NAME_LENGTH .. " characters."
        end
    end
    
    local description = frontmatter.description or ""
    if type(description) ~= "string" then
        return false, "Description must be a string, got " .. type(description)
    end
    description = trim(description)
    if description ~= "" then
        if description:find("[<>]") then
            return false, "Description cannot contain angle brackets (< or >)"
        end
        if #description > 1024 then
            return false, "Description is too long (" .. #description .. " characters). Maximum is 1024 characters."
        end
    end
    
    return true, "Skill is valid!"
end

if #arg ~= 1 then
    print("Usage: lua quick_validate.lua <skill_directory>")
    os.exit(1)
end

local valid, message = validate_skill(arg[1])
print(message)
os.exit(valid and 0 or 1)
