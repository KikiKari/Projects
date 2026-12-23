#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "72379a83e52f66338d6a8adf38d5a05d113653ca40100f8760f60e71c70bd0a9", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "lua"}
-- tavily_search.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
-- auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

-- Tavily AI Search - Optimized search for LLMs and AI applications

local M = {}

local JSON_NULL = {}
local ARRAY_MT = {}

local function utf8_char(codepoint)
    if codepoint < 0x80 then
        return string.char(codepoint)
    elseif codepoint < 0x800 then
        return string.char(
            0xC0 + math.floor(codepoint / 0x40),
            0x80 + (codepoint % 0x40)
        )
    elseif codepoint < 0x10000 then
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

local function json_decode(source)
    local position = 1
    local length = #source

    local function skip_whitespace()
        while position <= length do
            local byte = source:byte(position)
            if byte == 32 or byte == 9 or byte == 10 or byte == 13 then
                position = position + 1
            else
                break
            end
        end
    end

    local function parse_string()
        position = position + 1
        local pieces = {}
        local start = position

        while position <= length do
            local byte = source:byte(position)

            if byte == 34 then
                pieces[#pieces + 1] = source:sub(start, position - 1)
                position = position + 1
                return table.concat(pieces)
            elseif byte == 92 then
                pieces[#pieces + 1] = source:sub(start, position - 1)
                position = position + 1

                local escape = source:sub(position, position)
                local escapes = {
                    ['"'] = '"',
                    ["\\"] = "\\",
                    ["/"] = "/",
                    ["b"] = "\b",
                    ["f"] = "\f",
                    ["n"] = "\n",
                    ["r"] = "\r",
                    ["t"] = "\t",
                }

                if escapes[escape] then
                    pieces[#pieces + 1] = escapes[escape]
                    position = position + 1
                elseif escape == "u" then
                    local hex = source:sub(position + 1, position + 4)
                    if #hex ~= 4 or not hex:match("^%x%x%x%x$") then
                        error("Invalid Unicode escape in JSON")
                    end

                    local codepoint = tonumber(hex, 16)
                    position = position + 5

                    if codepoint >= 0xD800 and codepoint <= 0xDBFF
                        and source:sub(position, position + 1) == "\\u" then
                        local low_hex = source:sub(position + 2, position + 5)
                        local low = tonumber(low_hex, 16)
                        if low and low >= 0xDC00 and low <= 0xDFFF then
                            codepoint = 0x10000
                                + (codepoint - 0xD800) * 0x400
                                + (low - 0xDC00)
                            position = position + 6
                        end
                    end

                    pieces[#pieces + 1] = utf8_char(codepoint)
                else
                    error("Invalid escape in JSON")
                end

                start = position
            elseif byte < 32 then
                error("Unescaped control character in JSON string")
            else
                position = position + 1
            end
        end

        error("Unterminated string in JSON")
    end

    local parse_value

    local function parse_array()
        position = position + 1
        skip_whitespace()

        local result = setmetatable({}, ARRAY_MT)
        if source:sub(position, position) == "]" then
            position = position + 1
            return result
        end

        while true do
            result[#result + 1] = parse_value()
            skip_whitespace()

            local delimiter = source:sub(position, position)
            if delimiter == "]" then
                position = position + 1
                return result
            elseif delimiter == "," then
                position = position + 1
                skip_whitespace()
            else
                error("Expected ',' or ']' in JSON array")
            end
        end
    end

    local function parse_object()
        position = position + 1
        skip_whitespace()

        local result = {}
        if source:sub(position, position) == "}" then
            position = position + 1
            return result
        end

        while true do
            if source:sub(position, position) ~= '"' then
                error("Expected a string key in JSON object")
            end

            local key = parse_string()
            skip_whitespace()
            if source:sub(position, position) ~= ":" then
                error("Expected ':' after JSON object key")
            end

            position = position + 1
            skip_whitespace()
            result[key] = parse_value()
            skip_whitespace()

            local delimiter = source:sub(position, position)
            if delimiter == "}" then
                position = position + 1
                return result
            elseif delimiter == "," then
                position = position + 1
                skip_whitespace()
            else
                error("Expected ',' or '}' in JSON object")
            end
        end
    end

    parse_value = function()
        skip_whitespace()
        local character = source:sub(position, position)

        if character == '"' then
            return parse_string()
        elseif character == "[" then
            return parse_array()
        elseif character == "{" then
            return parse_object()
        elseif source:sub(position, position + 3) == "true" then
            position = position + 4
            return true
        elseif source:sub(position, position + 4) == "false" then
            position = position + 5
            return false
        elseif source:sub(position, position + 3) == "null" then
            position = position + 4
            return JSON_NULL
        end

        local number = source:sub(position):match(
            "^-?%d+%.?%d*[eE]?[+-]?%d*"
        )
        if not number or number == "" or number:match("[eE][+-]?$")
            or number:match("%.$") then
            error("Invalid JSON value at position " .. position)
        end

        local value = tonumber(number)
        if value == nil then
            error("Invalid JSON number")
        end
        position = position + #number
        return value
    end

    local value = parse_value()
    skip_whitespace()
    if position <= length then
        error("Unexpected data after JSON value")
    end
    return value
end

local function json_quote(value)
    return '"' .. value:gsub('[%z\1-\31\\"]', function(character)
        local replacements = {
            ['"'] = '\\"',
            ["\\"] = "\\\\",
            ["\b"] = "\\b",
            ["\f"] = "\\f",
            ["\n"] = "\\n",
            ["\r"] = "\\r",
            ["\t"] = "\\t",
        }
        return replacements[character]
            or string.format("\\u%04x", character:byte())
    end) .. '"'
end

local function is_array(value)
    if getmetatable(value) == ARRAY_MT then
        return true, #value
    end

    local count = 0
    local maximum = 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false
        end
        count = count + 1
        if key > maximum then
            maximum = key
        end
    end

    return count > 0 and count == maximum, maximum
end

local function json_encode(value, indentation)
    indentation = indentation or 0

    local function encode(item, level)
        if item == JSON_NULL or item == nil then
            return "null"
        elseif type(item) == "boolean" then
            return item and "true" or "false"
        elseif type(item) == "number" then
            if item ~= item or item == math.huge or item == -math.huge then
                return "null"
            end
            return tostring(item)
        elseif type(item) == "string" then
            return json_quote(item)
        elseif type(item) ~= "table" then
            error("Cannot encode value of type " .. type(item) .. " as JSON")
        end

        local array, count = is_array(item)
        local child_indent = string.rep(" ", (level + 1) * indentation)
        local current_indent = string.rep(" ", level * indentation)
        local parts = {}

        if array then
            for index = 1, count do
                parts[#parts + 1] = child_indent .. encode(item[index], level + 1)
            end

            if #parts == 0 then
                return "[]"
            end
            return "[\n" .. table.concat(parts, ",\n") .. "\n"
                .. current_indent .. "]"
        end

        for key, entry in pairs(item) do
            if type(key) ~= "string" then
                error("JSON object keys must be strings")
            end
            parts[#parts + 1] = child_indent .. json_quote(key)
                .. (indentation > 0 and ": " or ":")
                .. encode(entry, level + 1)
        end

        if #parts == 0 then
            return "{}"
        end
        return "{\n" .. table.concat(parts, ",\n") .. "\n"
            .. current_indent .. "}"
    end

    return encode(value, 0)
end

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function read_all(file)
    local contents = file:read("*a")
    file:close()
    return contents
end

local function request_tavily(payload)
    local temporary_path = os.tmpname()
    local file, open_error = io.open(temporary_path, "wb")
    if not file then
        error("Could not create temporary request file: " .. tostring(open_error))
    end

    file:write(json_encode(payload))
    file:close()

    local command = "curl -sS --max-time 60 -X POST"
        .. " -H 'Content-Type: application/json'"
        .. " --data-binary @" .. shell_quote(temporary_path)
        .. " -w '\\nTAVILY_HTTP_STATUS:%{http_code}'"
        .. " https://api.tavily.com/search 2>/dev/null"

    local pipe = io.popen(command, "r")
    if not pipe then
        os.remove(temporary_path)
        error("Could not start curl")
    end

    local output = read_all(pipe)
    os.remove(temporary_path)

    local response_body, status = output:match(
        "^(.*)\nTAVILY_HTTP_STATUS:(%d%d%d)$"
    )
    if not response_body then
        error("Tavily request failed")
    end

    local decoded = json_decode(response_body)
    local status_number = tonumber(status)
    if status_number < 200 or status_number >= 300 then
        local message = type(decoded) == "table"
            and (decoded.error or decoded.message)
            or nil
        if message and message ~= JSON_NULL then
            error(tostring(message))
        end
        error("Tavily API returned HTTP " .. status)
    end

    return decoded
end

local function get_value(value, key, default)
    if type(value) == "table" and value[key] ~= nil then
        return value[key]
    end
    return default
end

local function search(
    query,
    api_key,
    search_depth,
    topic,
    max_results,
    include_answer,
    include_raw_content,
    include_images,
    include_domains,
    exclude_domains
)
    search_depth = search_depth or "basic"
    topic = topic or "general"
    max_results = max_results or 5
    if include_answer == nil then include_answer = true end
    if include_raw_content == nil then include_raw_content = false end
    if include_images == nil then include_images = false end

    if not api_key or api_key == "" then
        return {
            error = "Tavily API key required. Get one at https://tavily.com",
            setup_instructions = "Set TAVILY_API_KEY environment variable or pass --api-key",
        }
    end

    local ok, result = pcall(function()
        local search_params = {
            api_key = api_key,
            query = query,
            search_depth = search_depth,
            topic = topic,
            max_results = max_results,
            include_answer = include_answer,
            include_raw_content = include_raw_content,
            include_images = include_images,
        }

        if include_domains and #include_domains > 0 then
            search_params.include_domains = include_domains
        end
        if exclude_domains and #exclude_domains > 0 then
            search_params.exclude_domains = exclude_domains
        end

        local response = request_tavily(search_params)
        return {
            success = true,
            query = query,
            answer = get_value(response, "answer", JSON_NULL),
            results = get_value(response, "results", setmetatable({}, ARRAY_MT)),
            images = get_value(response, "images", setmetatable({}, ARRAY_MT)),
            response_time = get_value(response, "response_time", JSON_NULL),
            usage = get_value(response, "usage", {}),
        }
    end)

    if ok then
        return result
    end

    return {
        error = tostring(result),
        query = query,
    }
end

M.search = search

local function print_usage(program)
    io.stdout:write(
        "usage: " .. program
        .. " [--api-key API_KEY] [--depth {basic,advanced}]"
        .. " [--topic {general,news}] [--max-results MAX_RESULTS]"
        .. " [--no-answer] [--raw-content] [--images]"
        .. " [--include-domains DOMAIN [DOMAIN ...]]"
        .. " [--exclude-domains DOMAIN [DOMAIN ...]] [--json] [-h]"
        .. " query\n\n"
        .. "Tavily AI Search - Optimized search for LLMs\n\n"
        .. "positional arguments:\n"
        .. "  query                 Search query\n\n"
        .. "options:\n"
        .. "  --api-key API_KEY     Tavily API key (or set TAVILY_API_KEY env var)\n"
        .. "  --depth {basic,advanced}\n"
        .. "                        Search depth: 'basic' (fast) or 'advanced' (comprehensive)\n"
        .. "  --topic {general,news}\n"
        .. "                        Search topic: 'general' or 'news' (current events)\n"
        .. "  --max-results MAX_RESULTS\n"
        .. "                        Maximum number of results (1-10)\n"
        .. "  --no-answer           Exclude AI-generated answer summary\n"
        .. "  --raw-content         Include raw HTML content of sources\n"
        .. "  --images              Include relevant images in results\n"
        .. "  --include-domains DOMAIN [DOMAIN ...]\n"
        .. "                        List of domains to specifically include\n"
        .. "  --exclude-domains DOMAIN [DOMAIN ...]\n"
        .. "                        List of domains to exclude\n"
        .. "  --json                Output raw JSON response\n"
        .. "  -h, --help            Show this help message and exit\n\n"
        .. "Examples:\n"
        .. '  ' .. program .. ' "What is quantum computing?"\n'
        .. '  ' .. program .. ' "Climate change solutions" --depth advanced --max-results 10\n'
        .. '  ' .. program .. ' "AI developments" --topic news\n'
        .. '  ' .. program .. ' "Python tutorials" --include-domains python.org --exclude-domains w3schools.com\n'
        .. '  ' .. program .. ' "Eiffel Tower" --images\n\n'
        .. "Environment Variables:\n"
        .. "  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)\n"
    )
end

local function argument_error(message, program)
    io.stderr:write(program .. ": error: " .. message .. "\n")
    io.stderr:write("Try '" .. program .. " --help' for more information.\n")
    os.exit(2)
end

local function parse_arguments(arguments, program)
    local options = {
        depth = "basic",
        topic = "general",
        max_results = 5,
        no_answer = false,
        raw_content = false,
        images = false,
        json = false,
    }
    local positionals = {}
    local index = 1

    local function option_value(option)
        index = index + 1
        if not arguments[index] then
            argument_error("argument " .. option .. ": expected one argument", program)
        end
        return arguments[index]
    end

    while index <= #arguments do
        local argument = arguments[index]

        if argument == "--help" or argument == "-h" then
            print_usage(program)
            os.exit(0)
        elseif argument == "--api-key" then
            options.api_key = option_value(argument)
        elseif argument == "--depth" then
            options.depth = option_value(argument)
            if options.depth ~= "basic" and options.depth ~= "advanced" then
                argument_error("invalid choice: '" .. options.depth
                    .. "' (choose from 'basic', 'advanced')", program)
            end
        elseif argument == "--topic" then
            options.topic = option_value(argument)
            if options.topic ~= "general" and options.topic ~= "news" then
                argument_error("invalid choice: '" .. options.topic
                    .. "' (choose from 'general', 'news')", program)
            end
        elseif argument == "--max-results" then
            local raw_value = option_value(argument)
            options.max_results = tonumber(raw_value)
            if not options.max_results or options.max_results % 1 ~= 0 then
                argument_error("argument --max-results: invalid int value: '"
                    .. raw_value .. "'", program)
            end
        elseif argument == "--no-answer" then
            options.no_answer = true
        elseif argument == "--raw-content" then
            options.raw_content = true
        elseif argument == "--images" then
            options.images = true
        elseif argument == "--json" then
            options.json = true
        elseif argument == "--include-domains"
            or argument == "--exclude-domains" then
            local domains = {}
            index = index + 1
            while index <= #arguments and not arguments[index]:match("^%-") do
                domains[#domains + 1] = arguments[index]
                index = index + 1
            end
            if #domains == 0 then
                argument_error("argument " .. argument .. ": expected at least one argument", program)
            end
            if argument == "--include-domains" then
                options.include_domains = domains
            else
                options.exclude_domains = domains
            end
            index = index - 1
        elseif argument:match("^%-") then
            argument_error("unrecognized arguments: " .. argument, program)
        else
            positionals[#positionals + 1] = argument
        end

        index = index + 1
    end

    if #positionals == 0 then
        argument_error("the following arguments are required: query", program)
    elseif #positionals > 1 then
        local extras = {}
        for i = 2, #positionals do
            extras[#extras + 1] = positionals[i]
        end
        argument_error("unrecognized arguments: " .. table.concat(extras, " "), program)
    end

    options.query = positionals[1]
    return options
end

local function python_string(value)
    if value == JSON_NULL or value == nil then
        return "None"
    end
    if type(value) == "boolean" then
        return value and "True" or "False"
    end
    return tostring(value)
end

local function is_truthy(value)
    if value == nil or value == JSON_NULL or value == false then
        return false
    elseif type(value) == "string" then
        return #value > 0
    elseif type(value) == "table" then
        return next(value) ~= nil
    end
    return true
end

local function utf8_character_count(value)
    local count = 0
    for byte in value:gmatch("[^\128-\191]") do
        count = count + 1
    end
    return count
end

local function utf8_prefix(value, characters)
    local count = 0
    local index = 1
    while index <= #value do
        local byte = value:byte(index)
        local width = 1
        if byte >= 0xF0 then
            width = 4
        elseif byte >= 0xE0 then
            width = 3
        elseif byte >= 0xC0 then
            width = 2
        end
        count = count + 1
        if count > characters then
            return value:sub(1, index - 1)
        end
        index = index + width
    end
    return value
end

local function display_result(result)
    if result.json then
        print(json_encode(result.data, 2))
        return
    end

    local data = result.data
    if data.error ~= nil then
        io.stderr:write("Error: " .. python_string(data.error) .. "\n")
        if data.install_command ~= nil then
            io.stderr:write("\nTo install: "
                .. python_string(data.install_command) .. "\n")
        end
        if data.setup_instructions ~= nil then
            io.stderr:write("\nSetup: "
                .. python_string(data.setup_instructions) .. "\n")
        end
        os.exit(1)
    end

    print("Query: " .. python_string(data.query))
    print("Response time: "
        .. python_string(get_value(data, "response_time", "N/A")) .. "s")

    local usage = get_value(data, "usage", {})
    local credits = get_value(usage, "credits", "N/A")
    print("Credits used: " .. python_string(credits) .. "\n")

    if is_truthy(data.answer) then
        print("=== AI ANSWER ===")
        print(python_string(data.answer))
        print()
    end

    if is_truthy(data.results) then
        print("=== RESULTS ===")
        for index, item in ipairs(data.results) do
            print("\n" .. index .. ". "
                .. python_string(get_value(item, "title", "No title")))
            print("   URL: "
                .. python_string(get_value(item, "url", "N/A")))

            local score = get_value(item, "score", "N/A")
            if type(score) == "number" then
                print(string.format("   Score: %.3f", score))
            else
                print("   Score: " .. python_string(score))
            end

            if is_truthy(item.content) then
                local content = item.content
                if type(content) == "string"
                    and utf8_character_count(content) > 200 then
                    content = utf8_prefix(content, 200) .. "..."
                end
                print("   " .. python_string(content))
            end
        end
    end

    if is_truthy(data.images) then
        print("\n=== IMAGES (" .. #data.images .. ") ===")
        for index = 1, math.min(5, #data.images) do
            print("   " .. python_string(data.images[index]))
        end
    end
end

local function main(arguments)
    local program = (arg and arg[0]) or "tavily_search.lua"
    local options = parse_arguments(arguments, program)
    local api_key = options.api_key or os.getenv("TAVILY_API_KEY")

    local result = search(
        options.query,
        api_key,
        options.depth,
        options.topic,
        options.max_results,
        not options.no_answer,
        options.raw_content,
        options.images,
        options.include_domains,
        options.exclude_domains
    )

    display_result({
        data = result,
        json = options.json,
    })
end

if ... ~= "tavily_search" then
    main(arg or {})
end

return M
