#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "ed3d96325e7fa8408ed86865409475f2038081413be57374c5bd757ac9fe7693", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "lua"}
-- validate_tool_output.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
-- auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

-- Validiert Tool-Outputs gegen ein JSON-Schema.
-- Für OpenClaw Tool-Call-Validierung.

local function load_json_library()
    local ok, library = pcall(require, "dkjson")
    if ok then
        return "dkjson", library
    end

    ok, library = pcall(require, "cjson")
    if ok then
        return "cjson", library
    end

    ok, library = pcall(require, "cjson.safe")
    if ok then
        return "cjson.safe", library
    end

    io.stderr:write("Error: a JSON library (dkjson or cjson) is required\n")
    os.exit(1)
end

local json_name, json = load_json_library()

local function decode(text)
    if json_name == "dkjson" then
        local value, _, err = json.decode(text, 1, nil)
        if err then
            error(err, 0)
        end
        return value
    end

    if json_name == "cjson.safe" then
        local value, err = json.decode(text)
        if err then
            error(err, 0)
        end
        return value
    end

    return json.decode(text)
end

local function is_null(value)
    return value == nil
        or (json.null ~= nil and value == json.null)
        or (json.null == nil and json_name ~= "dkjson" and value == json.null)
end

local function read_file(path)
    local file, err = io.open(path, "rb")
    if not file then
        error(err, 0)
    end
    local contents, read_err = file:read("*a")
    file:close()
    if not contents then
        error(read_err or "Unable to read file", 0)
    end
    return contents
end

local function trim(text)
    return text:match("^%s*(.-)%s*$")
end

local function extract_json(text)
    local start_pos
    for i = 1, #text do
        local ch = text:sub(i, i)
        if ch == "{" or ch == "[" then
            start_pos = i
            break
        end
    end

    if not start_pos then
        return text
    end

    local stack = {}
    local in_string = false
    local escaped = false

    for i = start_pos, #text do
        local ch = text:sub(i, i)

        if in_string then
            if escaped then
                escaped = false
            elseif ch == "\\" then
                escaped = true
            elseif ch == '"' then
                in_string = false
            end
        elseif ch == '"' then
            in_string = true
        elseif ch == "{" or ch == "[" then
            stack[#stack + 1] = ch
        elseif ch == "}" or ch == "]" then
            local open = stack[#stack]
            if (open == "{" and ch == "}") or (open == "[" and ch == "]") then
                stack[#stack] = nil
                if #stack == 0 then
                    return text:sub(start_pos, i)
                end
            end
        end
    end

    return text:sub(start_pos)
end

local function repair_json(text)
    text = trim(text)
    text = text:gsub("^```[%w_-]*%s*", "")
    text = text:gsub("%s*```$", "")
    text = extract_json(text)
    text = text:gsub(",%s*([}%]])", "%1")
    return text
end

local function is_array(value)
    if type(value) ~= "table" then
        return false
    end

    local mt = getmetatable(value)
    if mt and mt.__jsontype then
        return mt.__jsontype == "array"
    end

    local count = 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false
        end
        count = count + 1
    end
    return count > 0
end

local function coerce(value, expected, field_name, strict)
    local actual = type(value)

    if expected == "object" then
        if actual ~= "table" or is_array(value) then
            error("Field '" .. field_name .. "' must be an object", 0)
        end
        return value
    elseif expected == "array" then
        if actual ~= "table" or (not is_array(value) and next(value) ~= nil) then
            error("Field '" .. field_name .. "' must be an array", 0)
        end
        return value
    elseif expected == "string" then
        if actual == "string" then
            return value
        end
        if not strict and (actual == "number" or actual == "boolean") then
            return tostring(value)
        end
    elseif expected == "boolean" then
        if actual == "boolean" then
            return value
        end
        if not strict and value == 1 then
            return true
        elseif not strict and value == 0 then
            return false
        elseif not strict and value == "true" then
            return true
        elseif not strict and value == "false" then
            return false
        end
    elseif expected == "integer" then
        if actual == "number" and value % 1 == 0 then
            return value
        end
        if not strict then
            local number = tonumber(value)
            if number and number % 1 == 0 then
                return number
            end
        end
    elseif expected == "number" then
        if actual == "number" then
            return value
        end
        if not strict then
            local number = tonumber(value)
            if number then
                return number
            end
        end
    end

    error("Field '" .. field_name .. "' has an invalid type; expected " .. expected, 0)
end

local function validate(data, schema, strict)
    if type(data) ~= "table" or is_array(data) then
        error("Tool output must be a JSON object", 0)
    end

    local properties = schema.properties or {}
    local required = {}
    for _, name in ipairs(schema.required or {}) do
        required[name] = true
    end

    local result = {}

    for name, field_info in pairs(properties) do
        local value = data[name]
        local present = value ~= nil and not is_null(value)

        if not present then
            if required[name] then
                error("Field '" .. name .. "' is required", 0)
            end
            if field_info.default ~= nil then
                result[name] = field_info.default
            else
                result[name] = json.null
            end
        else
            local expected = field_info.type or "string"
            result[name] = coerce(value, expected, name, strict)
        end
    end

    return result
end

local function quote_string(value)
    if json_name ~= "dkjson" then
        return json.encode(value)
    end
    return json.encode(value)
end

local function pretty_encode(value, depth)
    depth = depth or 0
    local value_type = type(value)
    local indent = string.rep("  ", depth)
    local child_indent = string.rep("  ", depth + 1)

    if is_null(value) then
        return "null"
    elseif value_type == "string" then
        return quote_string(value)
    elseif value_type == "number" or value_type == "boolean" then
        return tostring(value)
    elseif value_type ~= "table" then
        return "null"
    end

    local array = is_array(value)
    local parts = {}

    if array then
        for i = 1, #value do
            parts[#parts + 1] = child_indent .. pretty_encode(value[i], depth + 1)
        end
        if #parts == 0 then
            return "[]"
        end
        return "[\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "]"
    end

    for key, item in pairs(value) do
        parts[#parts + 1] = child_indent .. quote_string(tostring(key))
            .. ": " .. pretty_encode(item, depth + 1)
    end
    table.sort(parts)

    if #parts == 0 then
        return "{}"
    end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
end

local function parse_args(argv)
    local args = {
        repair = true,
        strict = false,
        file = false,
    }
    local positional = {}
    local i = 1

    while i <= #argv do
        local arg = argv[i]
        if arg == "--schema" or arg == "-s" then
            i = i + 1
            args.schema = argv[i]
            if not args.schema then
                error("option '" .. arg .. "' requires an argument", 0)
            end
        elseif arg == "--file" or arg == "-f" then
            args.file = true
        elseif arg == "--repair" or arg == "-r" then
            args.repair = true
        elseif arg == "--strict" then
            args.strict = true
        elseif arg == "--help" or arg == "-h" then
            print("Usage: validate_tool_output.lua JSON_INPUT --schema SCHEMA_FILE [--file] [--repair] [--strict]")
            os.exit(0)
        elseif arg:sub(1, 1) == "-" then
            error("unrecognized argument: " .. arg, 0)
        else
            positional[#positional + 1] = arg
        end
        i = i + 1
    end

    if #positional ~= 1 then
        error("the following arguments are required: json_input", 0)
    end
    if not args.schema then
        error("the following arguments are required: --schema", 0)
    end

    args.json_input = positional[1]
    return args
end

local ok_args, args = pcall(parse_args, arg)
if not ok_args then
    io.stderr:write("Error: " .. tostring(args) .. "\n")
    os.exit(2)
end

local ok_schema, schema_or_error = pcall(function()
    return decode(read_file(args.schema))
end)
if not ok_schema then
    io.stderr:write("Error loading schema: " .. tostring(schema_or_error) .. "\n")
    os.exit(1)
end
local schema = schema_or_error

local ok_input, raw_or_error = pcall(function()
    if args.file then
        return read_file(args.json_input)
    end
    return args.json_input
end)
if not ok_input then
    io.stderr:write("Error loading input: " .. tostring(raw_or_error) .. "\n")
    os.exit(1)
end
local raw_input = raw_or_error

local ok_result, result_or_error = pcall(function()
    local ok_decode, data = pcall(decode, raw_input)
    if not ok_decode and args.repair then
        data = decode(repair_json(raw_input))
    elseif not ok_decode then
        error(data, 0)
    end
    return validate(data, schema, args.strict)
end)

if not ok_result then
    io.stderr:write("Validation error: " .. tostring(result_or_error) .. "\n")
    os.exit(1)
end

print(pretty_encode(result_or_error))
