#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "d7765792e8a0e14e0cf1529c687fb99b5c6c632e2e8867243daaf9f6dba9e292", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "lua"}
-- tree_indexer_v2.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

-- Tree Indexer v2 - Erweitertes Tracking mit Metadaten

local TreeIndexerV2 = {}
TreeIndexerV2.__index = TreeIndexerV2

local WORKSPACE = "/workspace"

local COLUMNS = {
    "id", "file_id", "root_path", "relative_path", "name", "type", "depth",
    "parent_path", "size_bytes", "previous_size_bytes", "size_change_bytes",
    "mtime_timestamp", "mtime_iso", "first_seen_timestamp", "last_seen_timestamp",
    "change_type", "original_name", "original_path", "previous_path",
    "content_hash", "created_at", "updated_at"
}

local NUMERIC_COLUMNS = {
    id = true,
    depth = true,
    size_bytes = true,
    previous_size_bytes = true,
    size_change_bytes = true,
    mtime_timestamp = true,
    first_seen_timestamp = true,
    last_seen_timestamp = true
}

local INTEGER_COLUMNS = {
    id = true,
    depth = true,
    size_bytes = true,
    previous_size_bytes = true,
    size_change_bytes = true
}

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function sql_quote(value)
    if value == nil then
        return "NULL"
    end
    return "'" .. tostring(value):gsub("'", "''") .. "'"
end

local function read_all(file)
    return file:read("*a") or ""
end

local function decode_hex(value)
    if value == nil or value == "" then
        return ""
    end
    return (value:gsub("%x%x", function(byte)
        return string.char(tonumber(byte, 16))
    end))
end

local function encoded_select(columns)
    local expressions = {}
    for _, column in ipairs(columns) do
        expressions[#expressions + 1] =
            "CASE WHEN " .. column .. " IS NULL THEN 'N' " ..
            "ELSE 'V' || hex(CAST(" .. column .. " AS BLOB)) END"
    end
    return table.concat(expressions, ", ")
end

local function parse_encoded_rows(output, columns)
    local rows = {}
    for line in output:gmatch("[^\n]+") do
        line = line:gsub("\r$", "")
        local values = {}
        local start = 1
        for i = 1, #columns do
            local stop = line:find("|", start, true)
            local token
            if i == #columns then
                token = line:sub(start)
            elseif stop then
                token = line:sub(start, stop - 1)
                start = stop + 1
            else
                token = line:sub(start)
                start = #line + 1
            end

            if token == "N" then
                values[columns[i]] = nil
            elseif token:sub(1, 1) == "V" then
                values[columns[i]] = decode_hex(token:sub(2))
            else
                values[columns[i]] = ""
            end
        end
        rows[#rows + 1] = values
    end
    return rows
end

function TreeIndexerV2.new()
    return setmetatable({
        db_path = WORKSPACE .. "/db/tree.db",
        conn = nil
    }, TreeIndexerV2)
end

function TreeIndexerV2:connect()
    self.conn = self.db_path
    return self.conn
end

function TreeIndexerV2:run_sql(sql, query_columns)
    local tmp_path = os.tmpname()
    local file = assert(io.open(tmp_path, "w"))
    if query_columns then
        file:write(".separator |\n")
        file:write(".nullvalue NULL\n")
        file:write("SELECT ", encoded_select(query_columns), " ", sql, ";\n")
    else
        file:write(sql, "\n")
    end
    file:close()

    local command = "sqlite3 -batch " .. shell_quote(self.db_path) ..
        " < " .. shell_quote(tmp_path)
    local pipe = io.popen(command, "r")
    local output = pipe and read_all(pipe) or ""
    if pipe then
        pipe:close()
    end
    os.remove(tmp_path)

    if query_columns then
        return parse_encoded_rows(output, query_columns)
    end
    return output
end

function TreeIndexerV2:init_schema_v2()
    self:connect()

    self:run_sql([[
CREATE TABLE IF NOT EXISTS tree_entries_v2 (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    file_id TEXT UNIQUE,
    root_path TEXT NOT NULL,
    relative_path TEXT NOT NULL,
    name TEXT NOT NULL,
    type TEXT CHECK(type IN ('file', 'directory', 'symlink')),
    depth INTEGER,
    parent_path TEXT,
    size_bytes INTEGER,
    previous_size_bytes INTEGER,
    size_change_bytes INTEGER,
    mtime_timestamp REAL,
    mtime_iso TEXT,
    first_seen_timestamp REAL,
    last_seen_timestamp REAL,
    change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),
    original_name TEXT,
    original_path TEXT,
    previous_path TEXT,
    content_hash TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS file_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    file_id TEXT NOT NULL,
    timestamp REAL NOT NULL,
    change_type TEXT NOT NULL,
    old_path TEXT,
    new_path TEXT,
    old_size INTEGER,
    new_size INTEGER,
    FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)
);
CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id);
CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path);
CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp);
CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type);
]])
    print("✅ tree.db Schema v2 erstellt/aktualisiert")
    return self
end

local function metadata_for_path(path)
    local command = "stat -c '%s|%y' -- " .. shell_quote(path) .. " 2>/dev/null"
    local pipe = io.popen(command, "r")
    if not pipe then
        return { size = 0, mtime = 0, mtime_iso = nil }
    end
    local result = pipe:read("*l")
    pipe:close()

    if not result then
        return { size = 0, mtime = 0, mtime_iso = nil }
    end

    local size_text, date_text = result:match("^(%d+)|(.+)$")
    if not size_text or not date_text then
        return { size = 0, mtime = 0, mtime_iso = nil }
    end

    local year, month, day, hour, minute, second, fraction =
        date_text:match("^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d):(%d%d)%.(%d+)")
    if not year then
        year, month, day, hour, minute, second =
            date_text:match("^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d):(%d%d)")
    end

    if not year then
        return { size = tonumber(size_text) or 0, mtime = 0, mtime_iso = nil }
    end

    local timestamp = os.time({
        year = tonumber(year),
        month = tonumber(month),
        day = tonumber(day),
        hour = tonumber(hour),
        min = tonumber(minute),
        sec = tonumber(second)
    }) or 0

    local iso = string.format(
        "%04d-%02d-%02dT%02d:%02d:%02d",
        tonumber(year), tonumber(month), tonumber(day),
        tonumber(hour), tonumber(minute), tonumber(second)
    )

    if fraction then
        local microseconds = fraction:sub(1, 6)
        microseconds = microseconds:gsub("0+$", "")
        if microseconds ~= "" then
            iso = iso .. "." .. microseconds
            timestamp = timestamp + (tonumber("0." .. fraction) or 0)
        end
    end

    return {
        size = tonumber(size_text) or 0,
        mtime = timestamp,
        mtime_iso = iso
    }
end

function TreeIndexerV2:get_file_metadata(full_path)
    return metadata_for_path(full_path)
end

function TreeIndexerV2:generate_file_id(relative_path)
    local command = "printf '%s' " .. shell_quote(relative_path) ..
        " | md5sum 2>/dev/null"
    local pipe = io.popen(command, "r")
    if not pipe then
        return string.rep("0", 16)
    end
    local output = pipe:read("*l") or ""
    pipe:close()
    local hash = output:match("^(%x+)")
    return hash and hash:sub(1, 16) or string.rep("0", 16)
end

local function relative_parts(path)
    local count = 0
    for _ in path:gmatch("[^/]+") do
        count = count + 1
    end
    return count
end

local function basename(path)
    return path:match("([^/]+)$") or path
end

local function parent_path(path)
    local parent = path:match("^(.*)/[^/]+$")
    if not parent or parent == "" then
        return ""
    end
    return parent
end

local function path_type(path)
    local command = "if [ -d " .. shell_quote(path) ..
        " ]; then printf directory; elif [ -L " .. shell_quote(path) ..
        " ]; then printf symlink; else printf file; fi"
    local pipe = io.popen(command, "r")
    if not pipe then
        return "file"
    end
    local result = pipe:read("*a") or "file"
    pipe:close()
    return result
end

function TreeIndexerV2:scan_directory_detailed(root_path, max_depth)
    max_depth = max_depth or 8
    local entries = {}
    local command = "find " .. shell_quote(root_path) ..
        " -mindepth 1 -maxdepth " .. tostring(math.floor(max_depth)) ..
        " -print0 2>/dev/null"
    local pipe = io.popen(command, "r")
    if not pipe then
        return entries
    end

    local output = read_all(pipe)
    pipe:close()

    local prefix = root_path
    if prefix:sub(-1) ~= "/" then
        prefix = prefix .. "/"
    end

    for item in output:gmatch("([^\0]+)\0") do
        local relative_path = item
        if item:sub(1, #prefix) == prefix then
            relative_path = item:sub(#prefix + 1)
        end
        local depth = relative_parts(relative_path)
        if depth <= max_depth then
            local metadata = self:get_file_metadata(item)
            entries[#entries + 1] = {
                file_id = self:generate_file_id(relative_path),
                root_path = tostring(root_path),
                relative_path = relative_path,
                name = basename(relative_path),
                type = path_type(item),
                depth = depth,
                parent_path = parent_path(relative_path),
                size_bytes = metadata.size,
                mtime_timestamp = metadata.mtime,
                mtime_iso = metadata.mtime_iso
            }
        end
    end

    return entries
end

local function numeric_or_zero(value)
    return tonumber(value) or 0
end

function TreeIndexerV2:update_database(entries)
    self:connect()

    local now_timestamp = os.time()
    self:run_sql("UPDATE tree_entries_v2 SET change_type = NULL")

    local stats = {
        new = 0,
        modified = 0,
        unchanged = 0,
        moved = 0
    }

    for _, entry in ipairs(entries) do
        local existing_rows = self:run_sql(
            "FROM tree_entries_v2 WHERE file_id = " .. sql_quote(entry.file_id),
            { "mtime_timestamp", "size_bytes", "relative_path" }
        )
        local existing = existing_rows[1]

        if existing then
            local old_mtime = numeric_or_zero(existing.mtime_timestamp)
            local old_size = numeric_or_zero(existing.size_bytes)
            local old_path = existing.relative_path or ""
            local size_change = entry.size_bytes - old_size
            local change_type

            if old_path ~= entry.relative_path then
                change_type = "MOVED"
                stats.moved = stats.moved + 1
            elseif old_mtime ~= entry.mtime_timestamp or old_size ~= entry.size_bytes then
                change_type = "MODIFIED"
                stats.modified = stats.modified + 1
            else
                change_type = "UNCHANGED"
                stats.unchanged = stats.unchanged + 1
            end

            self:run_sql(string.format([[
UPDATE tree_entries_v2 SET
    size_bytes = %s,
    previous_size_bytes = %s,
    size_change_bytes = %s,
    mtime_timestamp = %s,
    mtime_iso = %s,
    last_seen_timestamp = %s,
    change_type = %s,
    previous_path = %s,
    original_path = COALESCE(original_path, %s),
    updated_at = CURRENT_TIMESTAMP
WHERE file_id = %s;
]],
                tostring(entry.size_bytes),
                tostring(old_size),
                tostring(size_change),
                tostring(entry.mtime_timestamp),
                sql_quote(entry.mtime_iso),
                tostring(now_timestamp),
                sql_quote(change_type),
                sql_quote(change_type == "MOVED" and old_path or nil),
                sql_quote(change_type == "MOVED" and old_path or nil),
                sql_quote(entry.file_id)
            ))

            if change_type == "MODIFIED" or change_type == "MOVED" then
                self:run_sql(string.format([[
INSERT INTO file_history
(file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
VALUES (%s, %s, %s, %s, %s, %s, %s);
]],
                    sql_quote(entry.file_id),
                    tostring(now_timestamp),
                    sql_quote(change_type),
                    sql_quote(old_path),
                    sql_quote(entry.relative_path),
                    tostring(old_size),
                    tostring(entry.size_bytes)
                ))
            end
        else
            stats.new = stats.new + 1
            self:run_sql(string.format([[
INSERT INTO tree_entries_v2
(file_id, root_path, relative_path, name, type, depth, parent_path,
 size_bytes, previous_size_bytes, size_change_bytes,
 mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
 change_type, content_hash)
VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, 0, %s, %s, %s, %s, 'NEW', NULL);
]],
                sql_quote(entry.file_id),
                sql_quote(entry.root_path),
                sql_quote(entry.relative_path),
                sql_quote(entry.name),
                sql_quote(entry.type),
                tostring(entry.depth),
                sql_quote(entry.parent_path),
                tostring(entry.size_bytes),
                tostring(entry.size_bytes),
                tostring(entry.mtime_timestamp),
                sql_quote(entry.mtime_iso),
                tostring(now_timestamp),
                tostring(now_timestamp)
            ))
        end
    end

    local deleted = self:run_sql(
        "FROM tree_entries_v2 WHERE change_type IS NULL OR last_seen_timestamp < " ..
        tostring(now_timestamp - 3600),
        { "file_id" }
    )

    for _, item in ipairs(deleted) do
        self:run_sql(
            "UPDATE tree_entries_v2 SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP " ..
            "WHERE file_id = " .. sql_quote(item.file_id)
        )
    end

    stats.deleted = #deleted
    return stats
end

local function json_escape(value)
    local replacements = {
        ['"'] = '\\"',
        ["\\"] = "\\\\",
        ["\b"] = "\\b",
        ["\f"] = "\\f",
        ["\n"] = "\\n",
        ["\r"] = "\\r",
        ["\t"] = "\\t"
    }
    return '"' .. tostring(value):gsub('[%z\1-\31\\"]', function(character)
        return replacements[character] or string.format("\\u%04x", character:byte())
    end) .. '"'
end

local function json_value(column, value)
    if value == nil then
        return "null"
    end
    if NUMERIC_COLUMNS[column] then
        local number = tonumber(value)
        if not number then
            return "null"
        end
        if INTEGER_COLUMNS[column] then
            return string.format("%.0f", number)
        end
        local formatted = string.format("%.6f", number):gsub("0+$", ""):gsub("%.$", ".0")
        return formatted
    end
    return json_escape(value)
end

function TreeIndexerV2:export_changes(since_hours)
    since_hours = since_hours or 24
    self:connect()

    local since = os.time() - (since_hours * 3600)
    local rows = self:run_sql(
        "FROM tree_entries_v2 WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED') " ..
        "AND last_seen_timestamp > " .. tostring(since) ..
        " ORDER BY last_seen_timestamp DESC",
        COLUMNS
    )

    local export_file = WORKSPACE .. "/tree_changes_last_" ..
        tostring(since_hours) .. "h.json"
    local file = assert(io.open(export_file, "w"))
    file:write("[")
    if #rows > 0 then
        file:write("\n")
    end
    for index, row in ipairs(rows) do
        file:write("  {\n")
        for column_index, column in ipairs(COLUMNS) do
            file:write("    ", json_escape(column), ": ", json_value(column, row[column]))
            if column_index < #COLUMNS then
                file:write(",")
            end
            file:write("\n")
        end
        file:write("  }")
        if index < #rows then
            file:write(",")
        end
        file:write("\n")
    end
    file:write("]\n")
    file:close()

    print(string.format("✅ Änderungen exportiert: %s (%d Einträge)", export_file, #rows))
    return export_file
end

local function main()
    print(string.rep("=", 60))
    print("TREE INDEXER v2 - Erweitertes Tracking")
    print(string.rep("=", 60))

    local indexer = TreeIndexerV2.new()
    indexer:init_schema_v2()

    print("\n--- Scanning Workspace ---")
    local entries = indexer:scan_directory_detailed(WORKSPACE, 8)
    print(string.format("Gefunden: %d Einträge", #entries))

    print("\n--- Aktualisiere Datenbank ---")
    local stats = indexer:update_database(entries)
    print("Statistiken:")
    print(string.format("  NEU:        %d", stats.new or 0))
    print(string.format("  MODIFIED:   %d", stats.modified or 0))
    print(string.format("  MOVED:      %d", stats.moved or 0))
    print(string.format("  UNCHANGED:  %d", stats.unchanged or 0))
    print(string.format("  DELETED:    %d", stats.deleted or 0))

    print("\n--- Exportiere Änderungen (24h) ---")
    indexer:export_changes(24)

    print("\n" .. string.rep("=", 60))
    print("TREE INDEXING ABGESCHLOSSEN")
    print(string.rep("=", 60))
end

if ... == nil then
    main()
end

return TreeIndexerV2
