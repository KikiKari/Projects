#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4d9b845b95dd72c8149722bb9611ddc76b610f1b29f28800e8e36d3faebe3350", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "lua"}
-- websearch-crawl.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
-- auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

-- Web Search Script: Website Crawling mit Firecrawl
-- Verwendung: ./websearch-crawl.lua <URL> [OUTPUT_DIR]

local website_url = arg[1]
local output_dir = arg[2] or "./crawled"

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function read_api_key_from_file()
    local home = os.getenv("HOME") or ""
    local file = io.open(home .. "/.openclaw/openclaw.env", "r")
    if not file then
        return ""
    end

    local key = ""
    for line in file:lines() do
        if line:find("OPENROUTER", 1, true) then
            key = line:match('"([^"]*)"') or ""
            break
        end
    end

    file:close()
    return key
end

local api_key = os.getenv("FIRECRAWL_API_KEY")
if not api_key or api_key == "" then
    api_key = read_api_key_from_file()
end

local function utf8_char(codepoint)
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

local function json_quote(value)
    local escapes = {
        ['"'] = '\\"',
        ['\\'] = '\\\\',
        ['\b'] = '\\b',
        ['\f'] = '\\f',
        ['\n'] = '\\n',
        ['\r'] = '\\r',
        ['\t'] = '\\t',
    }

    return '"' .. tostring(value):gsub('[%z\1-\31\\"]', function(char)
        return escapes[char] or string.format("\\u%04x", char:byte())
    end) .. '"'
end

local function json_encode(value)
    return '{"url":' .. json_quote(value)
        .. ',"limit":100,"scrapeOptions":{"formats":["markdown"]}}'
end

local json_null = {}

local function decode_json(text)
    local position = 1
    local length = #text

    local function skip_whitespace()
        while position <= length and text:sub(position, position):match("%s") do
            position = position + 1
        end
    end

    local function parse_string()
        position = position + 1
        local parts = {}

        while position <= length do
            local char = text:sub(position, position)
            if char == '"' then
                position = position + 1
                return table.concat(parts)
            elseif char == "\\" then
                position = position + 1
                local escape = text:sub(position, position)
                local simple = {
                    ['"'] = '"',
                    ["\\"] = "\\",
                    ["/"] = "/",
                    b = "\b",
                    f = "\f",
                    n = "\n",
                    r = "\r",
                    t = "\t",
                }

                if simple[escape] then
                    parts[#parts + 1] = simple[escape]
                    position = position + 1
                elseif escape == "u" then
                    local hex = text:sub(position + 1, position + 4)
                    if not hex:match("^%x%x%x%x$") then
                        error("Ungültige JSON-Zeichenfolge")
                    end

                    local codepoint = tonumber(hex, 16)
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

                    parts[#parts + 1] = utf8_char(codepoint)
                else
                    error("Ungültige JSON-Zeichenfolge")
                end
            else
                if char:byte() < 0x20 then
                    error("Ungültiges Steuerzeichen in JSON-Zeichenfolge")
                end
                parts[#parts + 1] = char
                position = position + 1
            end
        end

        error("Nicht abgeschlossene JSON-Zeichenfolge")
    end

    local parse_value

    local function parse_array()
        position = position + 1
        skip_whitespace()
        local result = setmetatable({}, { __json_array = true })

        if text:sub(position, position) == "]" then
            position = position + 1
            return result
        end

        while true do
            result[#result + 1] = parse_value()
            skip_whitespace()
            local char = text:sub(position, position)
            if char == "]" then
                position = position + 1
                return result
            elseif char ~= "," then
                error("Ungültiges JSON-Array")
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

        if text:sub(position, position) == "}" then
            position = position + 1
            return setmetatable(result, { __json_order = order })
        end

        while true do
            if text:sub(position, position) ~= '"' then
                error("Ungültiges JSON-Objekt")
            end

            local key = parse_string()
            skip_whitespace()
            if text:sub(position, position) ~= ":" then
                error("Ungültiges JSON-Objekt")
            end
            position = position + 1
            skip_whitespace()

            if result[key] == nil then
                order[#order + 1] = key
            end
            result[key] = parse_value()

            skip_whitespace()
            local char = text:sub(position, position)
            if char == "}" then
                position = position + 1
                return setmetatable(result, { __json_order = order })
            elseif char ~= "," then
                error("Ungültiges JSON-Objekt")
            end
            position = position + 1
            skip_whitespace()
        end
    end

    parse_value = function()
        skip_whitespace()
        local char = text:sub(position, position)

        if char == '"' then
            return parse_string()
        elseif char == "{" then
            return parse_object()
        elseif char == "[" then
            return parse_array()
        elseif text:sub(position, position + 3) == "null" then
            position = position + 4
            return json_null
        elseif text:sub(position, position + 3) == "true" then
            position = position + 4
            return true
        elseif text:sub(position, position + 4) == "false" then
            position = position + 5
            return false
        else
            local number = text:sub(position):match(
                "^-?%d+%.?%d*[eE]?[+-]?%d*"
            )
            if number and number ~= "" then
                position = position + #number
                return tonumber(number)
            end
            error("Ungültiger JSON-Wert")
        end
    end

    local value = parse_value()
    skip_whitespace()
    if position <= length then
        error("Zusätzliche Daten nach JSON-Wert")
    end
    return value
end

local function pretty_json(value, depth)
    depth = depth or 0
    local indentation = string.rep("  ", depth)
    local child_indentation = string.rep("  ", depth + 1)

    if value == json_null then
        return "null"
    elseif type(value) == "string" then
        return json_quote(value)
    elseif type(value) == "number" or type(value) == "boolean" then
        return tostring(value)
    elseif type(value) ~= "table" then
        return "null"
    end

    local items = {}
    local metadata = getmetatable(value)

    if metadata and metadata.__json_array then
        for _, item in ipairs(value) do
            items[#items + 1] = child_indentation .. pretty_json(item, depth + 1)
        end
        if #items == 0 then
            return "[]"
        end
        return "[\n" .. table.concat(items, ",\n") .. "\n" .. indentation .. "]"
    end

    local order = metadata and metadata.__json_order or {}
    local seen = {}
    for _, key in ipairs(order) do
        if value[key] ~= nil then
            items[#items + 1] = child_indentation .. json_quote(key)
                .. ": " .. pretty_json(value[key], depth + 1)
            seen[key] = true
        end
    end
    for key, item in pairs(value) do
        if not seen[key] then
            items[#items + 1] = child_indentation .. json_quote(key)
                .. ": " .. pretty_json(item, depth + 1)
        end
    end

    if #items == 0 then
        return "{}"
    end
    return "{\n" .. table.concat(items, ",\n") .. "\n" .. indentation .. "}"
end

local function run_command(command)
    local pipe = io.popen(command .. " 2>/dev/null", "r")
    if not pipe then
        return ""
    end
    local output = pipe:read("*a") or ""
    pipe:close()
    return output
end

local function curl_get(url)
    return run_command(
        "curl -s " .. shell_quote(url)
        .. " -H " .. shell_quote("Authorization: Bearer " .. api_key)
    )
end

if not website_url or website_url == "" then
    print("Verwendung: " .. (arg[0] or "websearch-crawl.lua") .. " <URL> [OUTPUT_DIR]")
    os.exit(1)
end

os.execute("mkdir -p " .. shell_quote(output_dir))
print("Crawling " .. website_url .. "...")

-- Crawl starten
local crawl_payload = json_encode(website_url)
local crawl_response = run_command(
    "curl -s -X POST " .. shell_quote("https://api.firecrawl.dev/v1/crawl")
    .. " -H " .. shell_quote("Authorization: Bearer " .. api_key)
    .. " -H " .. shell_quote("Content-Type: application/json")
    .. " -d " .. shell_quote(crawl_payload)
)

local crawl_data
pcall(function()
    crawl_data = decode_json(crawl_response)
end)

local crawl_id
if type(crawl_data) == "table" and crawl_data.id ~= nil
    and crawl_data.id ~= json_null then
    if type(crawl_data.id) == "string" then
        crawl_id = crawl_data.id
    elseif type(crawl_data.id) == "table" then
        crawl_id = pretty_json(crawl_data.id)
    else
        crawl_id = tostring(crawl_data.id)
    end
end

if not crawl_id or crawl_id == "" then
    print("Fehler: Crawl konnte nicht gestartet werden")
    local ok, parsed = pcall(decode_json, crawl_response)
    if ok then
        print(pretty_json(parsed))
    elseif crawl_response ~= "" then
        io.write(crawl_response)
        if crawl_response:sub(-1) ~= "\n" then
            io.write("\n")
        end
    end
    os.exit(1)
end

print("Crawl ID: " .. crawl_id)

-- Status prüfen
while true do
    local status_response = curl_get(
        "https://api.firecrawl.dev/v1/crawl/" .. crawl_id
    )

    local status_data
    pcall(function()
        status_data = decode_json(status_response)
    end)

    local status = "unknown"
    if type(status_data) == "table"
        and status_data.status ~= nil
        and status_data.status ~= json_null then
        if type(status_data.status) == "string" then
            status = status_data.status
        elseif type(status_data.status) == "table" then
            status = pretty_json(status_data.status)
        else
            status = tostring(status_data.status)
        end
    end

    print("Status: " .. status)

    if status == "completed" then
        local filename = output_dir .. "/" .. os.date("%Y%m%d") .. "_crawl.json"
        local file = io.open(filename, "w")
        if file then
            file:write(status_response)
            file:close()
        end
        print("Gespeichert in " .. output_dir)
        break
    elseif status == "failed" then
        print("Crawl fehlgeschlagen")
        os.exit(1)
    end

    os.execute("sleep 5")
end
