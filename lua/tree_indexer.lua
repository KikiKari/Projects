#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "60c5ccc20598538331a778d1b99bf48c401436d334baa0037684d0ecc0ea2308", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "lua"}
-- tree_indexer.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
-- auch in: OpenClaw@gateway2:scripts/tree_indexer.py
-- Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

-- Tree Indexer - Scannt Verzeichnisbäume und speichert in tree.db

local lfs = require("lfs")
local sqlite3 = require("lsqlite3")
local io = io
local os = os
local string = string
local table = table
local math = math
local assert = assert
local pairs = pairs
local ipairs = ipairs

local WORKSPACE = "/home/openclaw/.openclaw/workspace"
local DB_DIR = WORKSPACE .. "/db"

local TreeIndexer = {}
TreeIndexer.__index = TreeIndexer

function TreeIndexer:new()
    local obj = {
        db_path = DB_DIR .. "/tree.db",
        conn = nil
    }
    setmetatable(obj, self)
    return obj
end

function TreeIndexer:connect()
    self.conn = sqlite3.open(self.db_path)
    return self.conn
end

function TreeIndexer:run_tree(root_path, max_depth)
    -- Führt tree -a -L {depth} aus und parst Ausgabe
    local cmd = string.format("tree -a -L %d '%s'", max_depth, root_path)
    local handle = io.popen(cmd)
    if not handle then
        print("❌ Fehler: Konnte 'tree' nicht ausführen.")
        return nil
    end
    local output = handle:read("*a")
    handle:close()
    return output
end

function TreeIndexer:parse_tree_output(tree_output, root_path)
    -- Parst tree-Ausgabe und extrahiert Einträge
    local entries = {}
    local lines = {}
    for line in tree_output:gmatch("[^\r\n]+") do
        table.insert(lines, line)
    end

    -- Regex für tree-Zeilen
    -- Beispiel: "├── .bash_history" oder "│   ├── bin"
    local pattern = "^[%z\1-\127]*[├└][──] (.+)$"

    for _, line in ipairs(lines) do
        local match = line:match(pattern)
        if match then
            local name = match:match("^%s*(.-)%s*$") -- trim
            -- Tiefe bestimmen durch Anzahl der │ und Leerzeichen
            local depth = 0
            for _ in line:gmatch("│") do depth = depth + 1 end
            for _ in line:gmatch("    ") do depth = depth + 1 end

            -- Typ bestimmen
            local entry_type = "file"
            if name:sub(-1) == "/" then
                entry_type = "directory"
                name = name:sub(1, -2)
            elseif name:find(" -> ") then
                entry_type = "symlink"
                name = name:match("^(.-) -> ")
            end

            table.insert(entries, {
                name = name,
                type = entry_type,
                depth = depth,
                line = line
            })
        end
    end

    return entries
end

function TreeIndexer:save_to_db(root_path, max_depth, entries)
    -- Speichert Einträge in tree.db
    local conn = self:connect()
    local cursor = assert(conn:exec("BEGIN IMMEDIATE"))

    -- Tabellen erstellen, falls nicht vorhanden
    cursor:exec([[
        CREATE TABLE IF NOT EXISTS tree_scans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            root_path TEXT,
            max_depth INTEGER,
            total_files INTEGER,
            total_dirs INTEGER,
            total_symlinks INTEGER,
            scan_time TEXT
        );
    ]])
    cursor:exec([[
        CREATE TABLE IF NOT EXISTS tree_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            root_path TEXT,
            relative_path TEXT,
            name TEXT,
            type TEXT,
            depth INTEGER,
            parent_path TEXT,
            size INTEGER
        );
    ]])

    -- Scan-Metadaten
    local total_files = 0
    local total_dirs = 0
    local total_symlinks = 0
    for _, entry in ipairs(entries) do
        if entry.type == "file" then total_files = total_files + 1 end
        if entry.type == "directory" then total_dirs = total_dirs + 1 end
        if entry.type == "symlink" then total_symlinks = total_symlinks + 1 end
    end

    local scan_time = os.date("%Y-%m-%d %H:%M:%S")
    cursor:exec(string.format(
        "INSERT INTO tree_scans (root_path, max_depth, total_files, total_dirs, total_symlinks, scan_time) VALUES ('%s', %d, %d, %d, %d, '%s');",
        root_path:gsub("'", "''"), max_depth, total_files, total_dirs, total_symlinks, scan_time
    ))

    local scan_id = conn:exec("SELECT last_insert_rowid();")
    scan_id = tonumber(scan_id)

    -- Einträge speichern
    for _, entry in ipairs(entries) do
        local rel_path = entry.name
        local parent_path = root_path
        cursor:exec(string.format(
            "INSERT INTO tree_entries (root_path, relative_path, name, type, depth, parent_path, size) VALUES ('%s', '%s', '%s', '%s', %d, '%s', 0);",
            root_path:gsub("'", "''"),
            rel_path:gsub("'", "''"),
            entry.name:gsub("'", "''"),
            entry.type,
            entry.depth,
            parent_path:gsub("'", "''")
        ))
    end

    conn:exec("COMMIT;")
    print(string.format("✅ %d Einträge gespeichert für %s", #entries, root_path))
    return scan_id
end

function TreeIndexer:index_directory(root_path, max_depth)
    -- Komplette Indexierung eines Verzeichnisses
    print(string.format("\n--- Indexiere: %s (Depth: %d) ---", root_path, max_depth))
    local tree_output = self:run_tree(root_path, max_depth)

    if tree_output then
        local entries = self:parse_tree_output(tree_output, root_path)
        if #entries > 0 then
            return self:save_to_db(root_path, max_depth, entries)
        end
    end
    return nil
end

function TreeIndexer:export_csv()
    -- Exportiert alle Tree-Einträge als CSV
    local conn = self:connect()
    local cursor = assert(conn:exec("SELECT * FROM tree_entries ORDER BY root_path, depth, name;"))

    local rows = {}
    local col_names = {}
    local col_count = 0

    -- Spaltennamen holen
    for col in cursor:nrows() do
        for k, v in pairs(col) do
            if type(k) == "string" then
                col_names[k] = true
            end
        end
        break
    end

    for k, _ in pairs(col_names) do
        col_count = col_count + 1
    end

    -- Spaltennamen sortieren
    local sorted_cols = {}
    for k, _ in pairs(col_names) do
        table.insert(sorted_cols, k)
    end
    table.sort(sorted_cols)

    -- Daten sammeln
    for row in cursor:nrows() do
        local data = {}
        for _, col in ipairs(sorted_cols) do
            local val = row[col]
            if val == nil then val = "" end
            data[col] = val
        end
        table.insert(rows, data)
    end

    if #rows == 0 then
        print("⚠️ Keine Tree-Daten vorhanden")
        return nil
    end

    local csv_path = WORKSPACE .. "/export_tree_all.csv"
    local file = io.open(csv_path, "w")
    if not file then
        print("❌ Konnte CSV-Datei nicht schreiben: " .. csv_path)
        return nil
    end

    -- Header schreiben
    file:write(table.concat(sorted_cols, ",") .. "\n")

    -- Daten schreiben
    for _, row in ipairs(rows) do
        local line = {}
        for _, col in ipairs(sorted_cols) do
            local val = row[col]
            if val == nil then val = "" end
            -- CSV-Konformität: Anführungszeichen escapen und Wert ggf. in Anführungszeichen setzen
            val = tostring(val)
            if val:find("[\",]") or val:find("\n") then
                val = '"' .. val:gsub('"', '""') .. '"'
            end
            table.insert(line, val)
        end
        file:write(table.concat(line, ",") .. "\n")
    end

    file:close()
    print(string.format("✅ Tree CSV exportiert: %s (%d Einträge)", csv_path, #rows))
    return csv_path
end

function TreeIndexer:export_by_root()
    -- Exportiert getrennt nach root_path
    local conn = self:connect()
    local roots = {}
    local cursor = assert(conn:exec("SELECT DISTINCT root_path FROM tree_entries;"))

    for row in cursor:nrows() do
        table.insert(roots, row.root_path)
    end

    local exports = {}

    for _, root_path in ipairs(roots) do
        local safe_name = root_path:gsub("/", "_"):gsub("%.", "")
        local csv_path = WORKSPACE .. "/export_tree" .. safe_name .. ".csv"

        local file = io.open(csv_path, "w")
        if not file then
            print("❌ Konnte CSV-Datei nicht schreiben: " .. csv_path)
            goto continue
        end

        -- Spaltennamen holen
        cursor = assert(conn:exec(string.format("SELECT * FROM tree_entries WHERE root_path = '%s' ORDER BY depth, name;", root_path:gsub("'", "''"))))
        local col_names = {}
        local col_count = 0

        for col in cursor:nrows() do
            for k, v in pairs(col) do
                if type(k) == "string" then
                    col_names[k] = true
                end
            end
            break
        end

        for k, _ in pairs(col_names) do
            col_count = col_count + 1
        end

        local sorted_cols = {}
        for k, _ in pairs(col_names) do
            table.insert(sorted_cols, k)
        end
        table.sort(sorted_cols)

        -- Header schreiben
        file:write(table.concat(sorted_cols, ",") .. "\n")

        -- Daten schreiben
        local count = 0
        for row in cursor:nrows() do
            local line = {}
            for _, col in ipairs(sorted_cols) do
                local val = row[col]
                if val == nil then val = "" end
                val = tostring(val)
                if val:find("[\",]") or val:find("\n") then
                    val = '"' .. val:gsub('"', '""') .. '"'
                end
                table.insert(line, val)
            end
            file:write(table.concat(line, ",") .. "\n")
            count = count + 1
        end

        file:close()
        table.insert(exports, {root_path, csv_path, count})
        print(string.format("✅ Export %s: %s (%d Einträge)", root_path, csv_path, count))

        ::continue::
    end

    return exports
end

function main()
    print("============================================================")
    print("TREE INDEXER")
    print("============================================================")

    local indexer = TreeIndexer:new()

    -- 1. /home/openclaw/ mit depth 3
    indexer:index_directory("/home/openclaw/", 3)

    -- 2. Workspace mit depth 6
    indexer:index_directory("/home/openclaw/.openclaw/workspace/", 6)

    -- Exporte erstellen
    print("\n--- Exporte ---")
    indexer:export_csv()
    indexer:export_by_root()

    print("\n============================================================")
    print("TREE INDEXIERUNG ABGESCHLOSSEN")
    print("============================================================")
end

main()
