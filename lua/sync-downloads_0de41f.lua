#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "0a50eca175d69084e6fe11b754555f3d5c9b287e5d1f4bf5147a9a0932c2c29f", "source_sha256": "0de41fb59da23f15310f07878119b066efde625f75df499c4b9f106a89e06976", "target_language": "lua"}
-- sync-downloads.py — portiert nach lua
-- Quelle: python, Projects@TikTok-Live-Companion:site/scripts/sync-downloads.py
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function command_succeeded(a, b, c)
    if type(a) == "number" then
        return a == 0
    end
    if a == true then
        return c == 0
    end
    return false
end

local function run_command(command)
    local ok = command_succeeded(os.execute(command))
    if not ok then
        error("Command failed: " .. command, 0)
    end
end

local function capture_command(command, error_message)
    local pipe, err = io.popen(command, "r")
    if not pipe then
        error(err or error_message, 0)
    end
    local output = pipe:read("*a")
    local a, b, c = pipe:close()
    if not command_succeeded(a, b, c) then
        error(error_message, 0)
    end
    return output
end

local function read_file(path)
    local file, err = io.open(path, "rb")
    if not file then
        error(err, 0)
    end
    local contents = file:read("*a")
    file:close()
    return contents
end

local function write_file(path, contents)
    local file, err = io.open(path, "wb")
    if not file then
        error(err, 0)
    end
    local ok, write_err = file:write(contents)
    file:close()
    if not ok then
        error(write_err, 0)
    end
end

local function dirname(path)
    path = path:gsub("/+$", "")
    local parent = path:match("^(.*)/[^/]*$")
    if not parent or parent == "" then
        if path:sub(1, 1) == "/" then
            return "/"
        end
        return "."
    end
    return parent
end

local function canonical_directory(path)
    return capture_command("cd " .. shell_quote(path) .. " && pwd -P", "Could not resolve directory: " .. path):gsub("%s+$", "")
end

local function utf8_char(codepoint)
    if codepoint <= 0x7f then
        return string.char(codepoint)
    elseif codepoint <= 0x7ff then
        return string.char(0xc0 + math.floor(codepoint / 0x40), 0x80 + codepoint % 0x40)
    elseif codepoint <= 0xffff then
        return string.char(
            0xe0 + math.floor(codepoint / 0x1000),
            0x80 + math.floor(codepoint / 0x40) % 0x40,
            0x80 + codepoint % 0x40
        )
    end
    return string.char(
        0xf0 + math.floor(codepoint / 0x40000),
        0x80 + math.floor(codepoint / 0x1000) % 0x40,
        0x80 + math.floor(codepoint / 0x40) % 0x40,
        0x80 + codepoint % 0x40
    )
end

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
            error("Invalid JSON string", 0)
        end
        position = position + 1
        local pieces = {}
        local start = position

        while position <= length do
            local ch = text:sub(position, position)
            if ch == '"' then
                pieces[#pieces + 1] = text:sub(start, position - 1)
                position = position + 1
                return table.concat(pieces)
            elseif ch == "\\" then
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
                    if not hex:match("^%x%x%x%x$") then
                        error("Invalid JSON Unicode escape", 0)
                    end
                    local codepoint = tonumber(hex, 16)
                    position = position + 5
                    if codepoint >= 0xd800 and codepoint <= 0xdbff
                        and text:sub(position, position + 1) == "\\u" then
                        local low_hex = text:sub(position + 2, position + 5)
                        local low = tonumber(low_hex, 16)
                        if low and low >= 0xdc00 and low <= 0xdfff then
                            codepoint = 0x10000 + (codepoint - 0xd800) * 0x400 + (low - 0xdc00)
                            position = position + 6
                        end
                    end
                    pieces[#pieces + 1] = utf8_char(codepoint)
                else
                    error("Invalid JSON escape", 0)
                end
                start = position
            elseif ch:byte() < 0x20 then
                error("Invalid control character in JSON string", 0)
            else
                position = position + 1
            end
        end
        error("Unterminated JSON string", 0)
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
            local ch = text:sub(position, position)
            if ch == "]" then
                position = position + 1
                return result
            elseif ch ~= "," then
                error("Invalid JSON array", 0)
            end
            position = position + 1
            skip_whitespace()
        end
    end

    local function parse_object()
        position = position + 1
        skip_whitespace()
        local result = {}
        if text:sub(position, position) == "}" then
            position = position + 1
            return result
        end
        while true do
            local key = parse_string()
            skip_whitespace()
            if text:sub(position, position) ~= ":" then
                error("Invalid JSON object", 0)
            end
            position = position + 1
            skip_whitespace()
            result[key] = parse_value()
            skip_whitespace()
            local ch = text:sub(position, position)
            if ch == "}" then
                position = position + 1
                return result
            elseif ch ~= "," then
                error("Invalid JSON object", 0)
            end
            position = position + 1
            skip_whitespace()
        end
    end

    parse_value = function()
        skip_whitespace()
        local ch = text:sub(position, position)
        if ch == '"' then
            return parse_string()
        elseif ch == "{" then
            return parse_object()
        elseif ch == "[" then
            return parse_array()
        elseif text:sub(position, position + 3) == "true" then
            position = position + 4
            return true
        elseif text:sub(position, position + 4) == "false" then
            position = position + 5
            return false
        elseif text:sub(position, position + 3) == "null" then
            position = position + 4
            return nil
        else
            local number = text:sub(position):match("^-?%d+%.?%d*[eE]?[+-]?%d*")
            if not number or number == "" then
                error("Invalid JSON value", 0)
            end
            local value = tonumber(number)
            if not value then
                error("Invalid JSON number", 0)
            end
            position = position + #number
            return value
        end
    end

    local result = parse_value()
    skip_whitespace()
    if position <= length then
        error("Extra data after JSON value", 0)
    end
    return result
end

local function json_encode_string(value)
    return '"' .. value:gsub('[%z\1-\31\\"]', function(ch)
        local replacements = {
            ['"'] = '\\"',
            ["\\"] = "\\\\",
            ["\b"] = "\\b",
            ["\f"] = "\\f",
            ["\n"] = "\\n",
            ["\r"] = "\\r",
            ["\t"] = "\\t"
        }
        return replacements[ch] or string.format("\\u%04x", ch:byte())
    end) .. '"'
end

local from_dir
local i = 1
while i <= #arg do
    if arg[i] == "--from-dir" then
        if not arg[i + 1] then
            error("argument --from-dir: expected a value", 0)
        end
        from_dir = arg[i + 1]
        i = i + 2
    elseif arg[i]:match("^%-%-from%-dir=") then
        from_dir = arg[i]:match("^%-%-from%-dir=(.*)$")
        i = i + 1
    else
        error("unrecognized argument: " .. arg[i], 0)
    end
end
if not from_dir then
    error("the following arguments are required: --from-dir", 0)
end

local script_source = debug.getinfo(1, "S").source
if script_source:sub(1, 1) == "@" then
    script_source = script_source:sub(2)
end
local script_dir = canonical_directory(dirname(script_source))
local site = canonical_directory(script_dir .. "/..")
local site_parent = dirname(site)

local manifest_path = site_parent .. "/plugin-source/browser-extension/manifest.json"
local manifest = decode_json(read_file(manifest_path))
local version = manifest.version
if version == nil then
    error("Missing manifest version", 0)
end
local version_string = tostring(version)

local names = {}
local artifact_kinds = {
    {"extension", ""},
    {"plugin", ""},
    {"service", ""},
    {"android", "-source"},
    {"ios", "-source"}
}
for _, item in ipairs(artifact_kinds) do
    names[#names + 1] = "tiktok-live-companion-" .. item[1] .. "-" .. version_string .. item[2] .. ".zip"
end

local apk_name = "tiktok-live-companion-android-" .. version_string .. ".apk"
local apk_path = from_dir .. "/" .. apk_name
local apk_file = io.open(apk_path, "rb")
if apk_file then
    apk_file:close()
    names[#names + 1] = apk_name
end

for _, name in ipairs(names) do
    local source = from_dir .. "/" .. name
    local archive = shell_quote(source)
    local pipe, err = io.popen("unzip -tqq " .. archive .. " >/dev/null 2>&1; printf '%s' \"$?\"", "r")
    if not pipe then
        error(err or ("Corrupt ZIP: " .. name), 0)
    end
    local status_text = pipe:read("*a")
    pipe:close()
    if tonumber(status_text) ~= 0 then
        error("Corrupt ZIP: " .. name, 0)
    end

    if name:find("extension", 1, true) then
        local zip_manifest = capture_command(
            "unzip -p " .. archive .. " manifest.json 2>/dev/null",
            "Could not read manifest.json from " .. name
        )
        local zip_data = decode_json(zip_manifest)
        if zip_data.version ~= version then
            error("Manifest version mismatch", 0)
        end
    end
end

local downloads_dir = site .. "/public/downloads"
for _, name in ipairs(names) do
    run_command("cp -p " .. shell_quote(from_dir .. "/" .. name) .. " " .. shell_quote(downloads_dir .. "/" .. name))
end

local hash_lines = {}
for _, name in ipairs(names) do
    local output = capture_command(
        "sha256sum " .. shell_quote(downloads_dir .. "/" .. name),
        "Could not calculate SHA-256 for " .. name
    )
    local hash = output:match("^([0-9a-fA-F]+)")
    if not hash then
        error("Could not calculate SHA-256 for " .. name, 0)
    end
    hash_lines[#hash_lines + 1] = hash:lower() .. "  " .. name .. "\n"
end

local hashes = table.concat(hash_lines)
write_file(downloads_dir .. "/tiktok-live-companion-" .. version_string .. "-SHA256.txt", hashes)
write_file(
    site .. "/src/download-checksums.ts",
    "// Generated by site/scripts/sync-downloads.py; do not edit by hand.\n"
        .. "export const downloadChecksums = " .. json_encode_string(hashes) .. ";\n"
)

io.write(hashes, "\n")
