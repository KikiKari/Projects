#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "40e797cccae4e3e66cc631db236336457c9050a50adfe8d0533b2214cd648748", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "lua"}
-- tree_indexer_v2.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

-- Tree Indexer v2 - Erweitertes Tracking mit Metadaten

local lfs = require("lfs")
local luasql = require("luasql.sqlite3")

local WORKSPACE = "/home/openclaw/.openclaw/workspace"
local DB_DIR = WORKSPACE .. "/db"

local TreeIndexerV2 = {}
TreeIndexerV2.__index = TreeIndexerV2

local function sql_quote(value)
    if value == nil then
        return "NULL"
    end

    return "'" .. tostring(value):gsub("'", "''") .. "'"
end

local function sql_number(value)
    if value == nil then
        return "NULL"
    end

    local formatted = string.format("%.17g", value)
    formatted = formatted:gsub(",", ".")
    return formatted
end

local function path_join(parent, child)
    if parent == "/" then
        return "/" .. child
    end
    return parent .. "/" .. child
end

local function basename(path)
    local trimmed = path:gsub("/+$", "")
    if trimmed == "" then
        return "/"
    end
    return trimmed:match("([^/]+)$") or trimmed
end

local function iso_timestamp(timestamp)
    local whole_seconds = math.floor(timestamp)
    local fraction = math.floor((timestamp - whole_seconds) * 1000000 + 0.5)

    if fraction >= 1000000 then
        whole_seconds = whole_seconds + 1
        fraction = 0
    end

    local base = os.date("%Y-%m-%dT%H:%M:%S", whole_seconds)
    if fraction == 0 then
        return base
    end

    return base .. "." .. string.format("%06d", fraction)
end

local function json_escape(value)
    local escaped = value:gsub('[%z\1-\31\\"]', function(char)
        local replacements = {
            ['"'] = '\\"',
            ['\\'] = '\\\\',
            ['\b'] = '\\b',
            ['\f'] = '\\f',
            ['\n'] = '\\n',
            ['\r'] = '\\r',
            ['\t'] = '\\t',
        }

        return replacements[char] or string.format("\\u%04x", string.byte(char))
    end)

    return '"' .. escaped .. '"'
end

local function json_encode(value, indent, level)
    indent = indent or 2
    level = level or 0

    if value == nil then
        return "null"
    elseif type(value) == "string" then
        return json_escape(value)
    elseif type(value) == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return "null"
        end
        return tostring(value)
    elseif type(value) == "boolean" then
        return value and "true" or "false"
    elseif type(value) == "table" then
        local is_array = true
        local count = 0
        local max_index = 0

        for key in pairs(value) do
            if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
                is_array = false
                break
            end
            count = count + 1
            if key > max_index then
                max_index = key
            end
        end

        if is_array and count ~= max_index then
            is_array = false
        end

        local parts = {}
        local next_level = level + 1
        local padding = string.rep(" ", indent * next_level)
        local closing_padding = string.rep(" ", indent * level)

        if is_array then
            for index = 1, max_index do
                parts[#parts + 1] = padding .. json_encode(value[index], indent, next_level)
            end

            if #parts == 0 then
                return "[]"
            end

            return "[\n" .. table.concat(parts, ",\n") .. "\n" .. closing_padding .. "]"
        end

        local keys = {}
        for key in pairs(value) do
            keys[#keys + 1] = key
        end
        table.sort(keys, function(a, b)
            return tostring(a) < tostring(b)
        end)

        for _, key in ipairs(keys) do
            parts[#parts + 1] = padding
                .. json_escape(tostring(key))
                .. ": "
                .. json_encode(value[key], indent, next_level)
        end

        if #parts == 0 then
            return "{}"
        end

        return "{\n" .. table.concat(parts, ",\n") .. "\n" .. closing_padding .. "}"
    end

    return "null"
end

local numeric_columns = {
    id = true,
    depth = true,
    size_bytes = true,
    previous_size_bytes = true,
    size_change_bytes = true,
    mtime_timestamp = true,
    first_seen_timestamp = true,
    last_seen_timestamp = true,
}

local function copy_db_row(row)
    local result = {}

    for key, value in pairs(row) do
        if value == nil then
            result[key] = nil
        elseif numeric_columns[key] then
            result[key] = tonumber(value) or value
        else
            result[key] = value
        end
    end

    return result
end

function TreeIndexerV2.new()
    return setmetatable({
        db_path = DB_DIR .. "/tree.db",
        conn = nil,
        env = nil,
    }, TreeIndexerV2)
end

function TreeIndexerV2:connect()
    if self.conn then
        self.conn:close()
        self.conn = nil
    end
    if self.env then
        self.env:close()
        self.env = nil
    end

    self.env = luasql.sqlite3()
    self.conn = self.env:connect(self.db_path)
    if not self.conn then
        error("Die SQLite-Datenbank konnte nicht geöffnet werden: " .. self.db_path)
    end

    return self.conn
end

function TreeIndexerV2:init_schema_v2()
    local conn = self:connect()

    conn:execute([[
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
        )
    ]])

    conn:execute([[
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
        )
    ]])

    conn:execute("CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)")
    conn:execute("CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)")
    conn:execute("CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)")
    conn:execute("CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)")

    print("✅ tree.db Schema v2 erstellt/aktualisiert")
    return self
end

function TreeIndexerV2:get_file_metadata(full_path)
    local ok, stat = pcall(lfs.attributes, full_path)

    if not ok or not stat then
        return {
            size = 0,
            mtime = 0,
            mtime_iso = nil,
        }
    end

    local mtime = stat.modification or 0

    return {
        size = stat.size or 0,
        mtime = mtime,
        mtime_iso = iso_timestamp(mtime),
    }
end

function TreeIndexerV2:generate_file_id(relative_path)
    local command = "printf '%s' " .. "'" .. relative_path:gsub("'", "'\\''") .. "'"
        .. " | md5sum"
    local pipe = io.popen(command, "r")
    if not pipe then
        error("MD5 konnte nicht berechnet werden")
    end

    local output = pipe:read("*l") or ""
    pipe:close()

    local hash = output:match("^([0-9a-fA-F]+)")
    if not hash then
        error("MD5 konnte nicht berechnet werden")
    end

    return hash:sub(1, 16)
end

function TreeIndexerV2:scan_directory_detailed(root_path, max_depth)
    max_depth = max_depth or 8

    local entries = {}
    local root = root_path:gsub("/+$", "")
    if root == "" then
        root = "/"
    end

    local function visit(directory, relative_parent, depth)
        for item_name in lfs.dir(directory) do
            if item_name ~= "." and item_name ~= ".." then
                local full_path = path_join(directory, item_name)
                local relative_path
                if relative_parent == "" then
                    relative_path = item_name
                else
                    relative_path = relative_parent .. "/" .. item_name
                end

                local item_depth = depth + 1

                if item_depth <= max_depth then
                    local metadata = self:get_file_metadata(full_path)
                    local symlink_stat = lfs.symlinkattributes(full_path)
                    local followed_stat = lfs.attributes(full_path)

                    local item_type
                    if followed_stat and followed_stat.mode == "directory" then
                        item_type = "directory"
                    elseif symlink_stat and symlink_stat.mode == "link" then
                        item_type = "symlink"
                    else
                        item_type = "file"
                    end

                    local parent_path = relative_parent
                    local entry = {
                        file_id = self:generate_file_id(relative_path),
                        root_path = root_path,
                        relative_path = relative_path,
                        name = item_name,
                        type = item_type,
                        depth = item_depth,
                        parent_path = parent_path,
                        size_bytes = metadata.size,
                        mtime_timestamp = metadata.mtime,
                        mtime_iso = metadata.mtime_iso,
                    }

                    entries[#entries + 1] = entry

                    if item_type == "directory" and symlink_stat
                        and symlink_stat.mode ~= "link"
                        and item_depth < max_depth
                    then
                        visit(full_path, relative_path, item_depth)
                    end
                end
            end
        end
    end

    visit(root, "", 0)
    return entries
end

local function query_rows(conn, sql)
    local cursor, err = conn:execute(sql)
    if not cursor then
        error(err or "SQLite-Abfrage fehlgeschlagen")
    end

    local rows = {}
    while true do
        local row = cursor:fetch({}, "a")
        if not row then
            break
        end

        local copy = {}
        for key, value in pairs(row) do
            copy[key] = value
        end
        rows[#rows + 1] = copy
    end

    cursor:close()
    return rows
end

function TreeIndexerV2:update_database(entries)
    local conn = self:connect()
    local now_timestamp = os.time()

    conn:execute("BEGIN")
    conn:execute("UPDATE tree_entries_v2 SET change_type = NULL")

    local stats = {
        new = 0,
        modified = 0,
        unchanged = 0,
        moved = 0,
    }

    for _, entry in ipairs(entries) do
        local existing_rows = query_rows(conn,
            "SELECT * FROM tree_entries_v2 WHERE file_id = " .. sql_quote(entry.file_id))
        local existing = existing_rows[1]

        if existing then
            local old_mtime = tonumber(existing.mtime_timestamp) or 0
            local old_size = tonumber(existing.size_bytes) or 0
            local old_path = existing.relative_path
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

            local previous_path = change_type == "MOVED" and old_path or nil
            conn:execute([[
                UPDATE tree_entries_v2 SET
                    size_bytes = ]] .. sql_number(entry.size_bytes) .. [[,
                    previous_size_bytes = ]] .. sql_number(old_size) .. [[,
                    size_change_bytes = ]] .. sql_number(size_change) .. [[,
                    mtime_timestamp = ]] .. sql_number(entry.mtime_timestamp) .. [[,
                    mtime_iso = ]] .. sql_quote(entry.mtime_iso) .. [[,
                    last_seen_timestamp = ]] .. sql_number(now_timestamp) .. [[,
                    change_type = ]] .. sql_quote(change_type) .. [[,
                    previous_path = ]] .. sql_quote(previous_path) .. [[,
                    original_path = COALESCE(original_path, ]] .. sql_quote(previous_path) .. [[),
                    updated_at = CURRENT_TIMESTAMP
                WHERE file_id = ]] .. sql_quote(entry.file_id))

            if change_type == "MODIFIED" or change_type == "MOVED" then
                conn:execute([[
                    INSERT INTO file_history
                    (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
                    VALUES (]] ..
                    sql_quote(entry.file_id) .. ", " ..
                    sql_number(now_timestamp) .. ", " ..
                    sql_quote(change_type) .. ", " ..
                    sql_quote(old_path) .. ", " ..
                    sql_quote(entry.relative_path) .. ", " ..
                    sql_number(old_size) .. ", " ..
                    sql_number(entry.size_bytes) .. ")")
            end
        else
            stats.new = stats.new + 1

            conn:execute([[
                INSERT INTO tree_entries_v2
                (file_id, root_path, relative_path, name, type, depth, parent_path,
                 size_bytes, previous_size_bytes, size_change_bytes,
                 mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
                 change_type, content_hash)
                VALUES (]] ..
                sql_quote(entry.file_id) .. ", " ..
                sql_quote(entry.root_path) .. ", " ..
                sql_quote(entry.relative_path) .. ", " ..
                sql_quote(entry.name) .. ", " ..
                sql_quote(entry.type) .. ", " ..
                sql_number(entry.depth) .. ", " ..
                sql_quote(entry.parent_path) .. ", " ..
                sql_number(entry.size_bytes) .. ", " ..
                sql_number(entry.size_bytes) .. ", 0, " ..
                sql_number(entry.mtime_timestamp) .. ", " ..
                sql_quote(entry.mtime_iso) .. ", " ..
                sql_number(now_timestamp) .. ", " ..
                sql_number(now_timestamp) .. ", 'NEW', NULL)")
        end
    end

    local deleted = query_rows(conn, [[
        SELECT * FROM tree_entries_v2
        WHERE change_type IS NULL OR last_seen_timestamp < ]] .. sql_number(now_timestamp - 3600))

    for _, item in ipairs(deleted) do
        conn:execute("UPDATE tree_entries_v2 SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP "
            .. "WHERE file_id = " .. sql_quote(item.file_id))
    end

    stats.deleted = #deleted

    conn:execute("COMMIT")
    return stats
end

function TreeIndexerV2:export_changes(since_hours)
    since_hours = since_hours or 24

    local conn = self:connect()
    local since = os.time() - (since_hours * 3600)

    local changes = query_rows(conn, [[
        SELECT * FROM tree_entries_v2
        WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
        AND last_seen_timestamp > ]] .. sql_number(since) .. [[
        ORDER BY last_seen_timestamp DESC
    ]])

    local data = {}
    for index, row in ipairs(changes) do
        data[index] = copy_db_row(row)
    end

    local export_file = WORKSPACE .. "/tree_changes_last_" .. tostring(since_hours) .. "h.json"
    local file, err = io.open(export_file, "w")
    if not file then
        error(err or "Exportdatei konnte nicht geöffnet werden")
    end

    file:write(json_encode(data, 2, 0), "\n")
    file:close()

    print(string.format("✅ Änderungen exportiert: %s (%d Einträge)", export_file, #changes))
    return export_file
end

local function main()
    print(string.rep("=", 60))
    print("TREE INDEXER v2 - Erweitertes Tracking")
    print(string.rep("=", 60))

    local indexer = TreeIndexerV2.new()
    indexer:init_schema_v2()

    print("\n--- Scanning Workspace ---")
    local entries = indexer:scan_directory_detailed(
        "/home/openclaw/.openclaw/workspace/",
        8
    )
    print("Gefunden: " .. tostring(#entries) .. " Einträge")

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

main()
