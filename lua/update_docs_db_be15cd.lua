#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "898eb2e1efb5b6b8d733410a56deebd735bef1edd37471f0ea254165714395d0", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "lua"}
-- update_docs_db.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

-- Scan documentation files and refresh docs.db for the mounted workspace.

local lfs = require("lfs")
local md5 = require("md5")
local luasql = require("luasql.sqlite3")

local WORKSPACE = "/workspace"
local DB_PATH = WORKSPACE .. "/db/docs.db"

local function get_time()
    local ok, socket = pcall(require, "socket")
    if ok and socket.gettime then
        return socket.gettime()
    end
    return os.time()
end

local function join_path(parent, child)
    return parent .. "/" .. child
end

local function is_excluded(relative_path)
    for part in relative_path:gmatch("[^/]+") do
        if part == "node_modules" or part == ".git" or part == "backups" then
            return true
        end
    end
    return false
end

local function iter_docs()
    local docs = {}

    local function walk(directory, relative_directory)
        local ok, iterator, state = pcall(lfs.dir, directory)
        if not ok then
            return
        end

        for name in iterator, state do
            if name ~= "." and name ~= ".." then
                local full_path = join_path(directory, name)
                local relative_path = relative_directory == ""
                    and name
                    or (relative_directory .. "/" .. name)
                local attributes = lfs.symlinkattributes(full_path)

                if attributes and attributes.mode ~= "link" then
                    if attributes.mode == "directory" then
                        walk(full_path, relative_path)
                    elseif attributes.mode == "file"
                        and name:sub(-3) == ".md"
                        and not is_excluded(relative_path)
                    then
                        docs[#docs + 1] = {
                            full_path = full_path,
                            relative_path = relative_path,
                        }
                    end
                end
            end
        end
    end

    local attributes = lfs.symlinkattributes(WORKSPACE)
    if attributes and attributes.mode == "directory" then
        walk(WORKSPACE, "")
    end

    return docs
end

local function file_hash(path)
    local file, err = io.open(path, "rb")
    if not file then
        error(err)
    end

    local contents = file:read("*a")
    file:close()

    return md5.sumhexa(contents)
end

local function is_unicode_whitespace(codepoint)
    return (codepoint >= 0x09 and codepoint <= 0x0D)
        or (codepoint >= 0x1C and codepoint <= 0x20)
        or codepoint == 0x85
        or codepoint == 0xA0
        or codepoint == 0x1680
        or (codepoint >= 0x2000 and codepoint <= 0x200A)
        or codepoint == 0x2028
        or codepoint == 0x2029
        or codepoint == 0x202F
        or codepoint == 0x205F
        or codepoint == 0x3000
end

local function utf8_codepoint_at(text, position)
    local first = text:byte(position)
    if not first then
        return nil, 0
    end

    if first < 0x80 then
        return first, 1
    end

    local count, codepoint
    if first >= 0xC2 and first <= 0xDF then
        count, codepoint = 2, first - 0xC0
    elseif first >= 0xE0 and first <= 0xEF then
        count, codepoint = 3, first - 0xE0
    elseif first >= 0xF0 and first <= 0xF4 then
        count, codepoint = 4, first - 0xF0
    else
        return nil, 1
    end

    if position + count - 1 > #text then
        return nil, 1
    end

    for offset = 1, count - 1 do
        local byte = text:byte(position + offset)
        if byte < 0x80 or byte > 0xBF then
            return nil, 1
        end
        codepoint = codepoint * 64 + (byte - 0x80)
    end

    if (count == 3 and codepoint < 0x800)
        or (count == 4 and codepoint < 0x10000)
        or (codepoint >= 0xD800 and codepoint <= 0xDFFF)
        or codepoint > 0x10FFFF
    then
        return nil, 1
    end

    return codepoint, count
end

local function word_count(path)
    local file = io.open(path, "rb")
    if not file then
        return 0
    end

    local text = file:read("*a")
    file:close()

    local count = 0
    local in_word = false
    local position = 1

    while position <= #text do
        local codepoint, length = utf8_codepoint_at(text, position)
        position = position + length

        -- Invalid UTF-8 bytes are ignored, as when reading with errors="ignore".
        if codepoint and is_unicode_whitespace(codepoint) then
            in_word = false
        elseif codepoint and not in_word then
            count = count + 1
            in_word = true
        end
    end

    return count
end

local function build_rows()
    local indexed = get_time()
    local rows = {}

    for _, doc in ipairs(iter_docs()) do
        rows[#rows + 1] = {
            path = doc.relative_path,
            content_hash = file_hash(doc.full_path),
            last_indexed = indexed,
            word_count = word_count(doc.full_path),
        }
    end

    return rows
end

local function sql_quote(value)
    return "'" .. tostring(value):gsub("'", "''") .. "'"
end

local function execute(conn, statement)
    local result, err = conn:execute(statement)
    if result == nil then
        error(err or ("SQL execution failed: " .. statement))
    end
    return result
end

local function ensure_schema(conn)
    execute(conn, [[
        CREATE TABLE IF NOT EXISTS documents (
            path TEXT PRIMARY KEY,
            content_hash TEXT,
            last_indexed REAL,
            word_count INTEGER
        )
    ]])
    execute(conn, [[
        CREATE TABLE IF NOT EXISTS tags (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            path TEXT,
            tag TEXT
        )
    ]])
end

local function update_database(rows)
    local environment = luasql.sqlite3()
    local conn, err = environment:connect(DB_PATH)
    if not conn then
        environment:close()
        error(err)
    end

    local ok, failure = xpcall(function()
        ensure_schema(conn)
        execute(conn, "BEGIN")
        execute(conn, "DELETE FROM documents")

        for _, row in ipairs(rows) do
            local statement = "INSERT INTO documents "
                .. "(path, content_hash, last_indexed, word_count) VALUES ("
                .. sql_quote(row.path) .. ", "
                .. sql_quote(row.content_hash) .. ", "
                .. tostring(row.last_indexed) .. ", "
                .. tostring(row.word_count) .. ")"
            execute(conn, statement)
        end

        local committed, commit_error = conn:commit()
        if not committed then
            error(commit_error or "Database commit failed")
        end
    end, debug.traceback)

    if not ok then
        pcall(function()
            conn:rollback()
        end)
    end
    conn:close()
    environment:close()

    if not ok then
        error(failure)
    end
end

local JSON_NULL = {}

local function utf8_to_codepoint(text, position)
    return utf8_codepoint_at(text, position)
end

local function json_string(value)
    local result = {'"'}
    local position = 1

    while position <= #value do
        local byte = value:byte(position)

        if byte == 0x22 then
            result[#result + 1] = '\\"'
            position = position + 1
        elseif byte == 0x5C then
            result[#result + 1] = "\\\\"
            position = position + 1
        elseif byte == 0x08 then
            result[#result + 1] = "\\b"
            position = position + 1
        elseif byte == 0x0C then
            result[#result + 1] = "\\f"
            position = position + 1
        elseif byte == 0x0A then
            result[#result + 1] = "\\n"
            position = position + 1
        elseif byte == 0x0D then
            result[#result + 1] = "\\r"
            position = position + 1
        elseif byte == 0x09 then
            result[#result + 1] = "\\t"
            position = position + 1
        elseif byte < 0x20 then
            result[#result + 1] = string.format("\\u%04x", byte)
            position = position + 1
        elseif byte < 0x80 then
            result[#result + 1] = string.char(byte)
            position = position + 1
        else
            local codepoint, length = utf8_to_codepoint(value, position)
            if not codepoint then
                result[#result + 1] = string.format("\\u%04x", byte)
                position = position + 1
            else
                if codepoint <= 0xFFFF then
                    result[#result + 1] = string.format("\\u%04x", codepoint)
                else
                    local adjusted = codepoint - 0x10000
                    local high = 0xD800 + math.floor(adjusted / 0x400)
                    local low = 0xDC00 + (adjusted % 0x400)
                    result[#result + 1] = string.format("\\u%04x\\u%04x", high, low)
                end
                position = position + length
            end
        end
    end

    result[#result + 1] = '"'
    return table.concat(result)
end

local function json_value(value)
    if value == JSON_NULL or value == nil then
        return "null"
    elseif type(value) == "string" then
        return json_string(value)
    elseif type(value) == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return "null"
        end
        return string.format("%.17g", value)
    elseif type(value) == "boolean" then
        return value and "true" or "false"
    end
    return json_string(tostring(value))
end

local function encode_rows(rows, columns)
    if #rows == 0 then
        return "[]"
    end

    local output = {"[\n"}
    for row_index, row in ipairs(rows) do
        output[#output + 1] = "  {\n"
        for column_index, column in ipairs(columns) do
            local value = row[column]
            output[#output + 1] = "    "
                .. json_string(column) .. ": " .. json_value(value)
            if column_index < #columns then
                output[#output + 1] = ","
            end
            output[#output + 1] = "\n"
        end
        output[#output + 1] = "  }"
        if row_index < #rows then
            output[#output + 1] = ","
        end
        output[#output + 1] = "\n"
    end
    output[#output + 1] = "]"

    return table.concat(output)
end

local function csv_field(value)
    if value == nil or value == JSON_NULL then
        value = ""
    else
        value = tostring(value)
    end

    if value:find('[,"\r\n]') then
        return '"' .. value:gsub('"', '""') .. '"'
    end
    return value
end

local function export_table(table_name)
    local environment = luasql.sqlite3()
    local conn, err = environment:connect(DB_PATH)
    if not conn then
        environment:close()
        error(err)
    end

    local ok, failure = xpcall(function()
        local cursor = execute(conn, "SELECT * FROM " .. table_name)
        local columns = cursor:getcolnames()
        local rows = {}

        while true do
            local fetched = cursor:fetch({}, "a")
            if not fetched then
                break
            end

            local row = {}
            for _, column in ipairs(columns) do
                local value = fetched[column]
                if value == nil then
                    value = JSON_NULL
                elseif (column == "id" or column == "word_count") then
                    value = tonumber(value) or value
                elseif column == "last_indexed" then
                    value = tonumber(value) or value
                end
                row[column] = value
            end
            rows[#rows + 1] = row
        end
        cursor:close()

        local json_file, json_error = io.open(
            join_path(WORKSPACE, "db_" .. table_name .. ".json"),
            "w"
        )
        if not json_file then
            error(json_error)
        end
        json_file:write(encode_rows(rows, columns))
        json_file:close()

        local csv_file, csv_error = io.open(
            join_path(WORKSPACE, "db_" .. table_name .. ".csv"),
            "w"
        )
        if not csv_file then
            error(csv_error)
        end

        if #rows > 0 then
            local header = {}
            for _, column in ipairs(columns) do
                header[#header + 1] = csv_field(column)
            end
            csv_file:write(table.concat(header, ","), "\n")

            for _, row in ipairs(rows) do
                local values = {}
                for _, column in ipairs(columns) do
                    values[#values + 1] = csv_field(row[column])
                end
                csv_file:write(table.concat(values, ","), "\n")
            end
        else
            csv_file:write("\n")
        end
        csv_file:close()
    end, debug.traceback)

    conn:close()
    environment:close()

    if not ok then
        error(failure)
    end
end

local function main()
    print(string.rep("=", 60))
    print("DOCS.DB UPDATER")
    print(string.rep("=", 60))

    local rows = build_rows()
    print("Gefunden: " .. #rows .. " Dokumente")
    update_database(rows)
    print("✅ " .. #rows .. " Dokumente in docs.db aktualisiert")
    export_table("documents")
    export_table("tags")
    print("✅ Exporte aktualisiert")
    print("")
    print(string.rep("=", 60))
    print("DOCS.DB AKTUALISIERT")
    print(string.rep("=", 60))
end

main()
