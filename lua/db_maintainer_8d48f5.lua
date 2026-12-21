#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "ed76365244360865fec013686996dd480b580c7e81fae1e655dfed8b3eda282f", "source_sha256": "8d48f51942bb1c171bbd41e0696beb0722cb4b94d6596233f54b32928b645086", "target_language": "lua"}
-- db_maintainer.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:scripts/db_maintainer.py
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

local lfs = require("lfs")

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function read_file(path, mode)
    local file, err = io.open(path, mode or "r")
    if not file then
        return nil, err
    end
    local contents = file:read("*a")
    file:close()
    return contents
end

local function write_file(path, contents, mode)
    local file, err = io.open(path, mode or "w")
    if not file then
        return nil, err
    end
    local ok, write_err = file:write(contents)
    file:close()
    if not ok then
        return nil, write_err
    end
    return true
end

local function path_join(...)
    local parts = {...}
    local result = table.concat(parts, "/")
    result = result:gsub("/+", "/")
    return result
end

local function dirname(path)
    path = path:gsub("/+$", "")
    local dir = path:match("^(.*)/[^/]*$")
    if not dir or dir == "" then
        return "."
    end
    return dir
end

local function basename(path)
    return path:gsub("/+$", ""):match("([^/]*)$")
end

local function normalize_path(path)
    if path:sub(1, 1) ~= "/" then
        local current = lfs.currentdir()
        path = path_join(current, path)
    end

    local parts = {}
    for part in path:gmatch("[^/]+") do
        if part == ".." then
            if #parts > 0 then
                table.remove(parts)
            end
        elseif part ~= "." then
            parts[#parts + 1] = part
        end
    end
    return "/" .. table.concat(parts, "/")
end

local function mkdir_p(path)
    path = normalize_path(path)
    local current = ""
    for part in path:gmatch("[^/]+") do
        current = current .. "/" .. part
        local attr = lfs.attributes(current)
        if not attr then
            local ok, err = lfs.mkdir(current)
            if not ok then
                error("Konnte Verzeichnis nicht erstellen: " .. current .. ": " .. tostring(err))
            end
        elseif attr.mode ~= "directory" then
            error("Pfad ist kein Verzeichnis: " .. current)
        end
    end
end

local function script_workspace()
    local script = arg and arg[0] or "."
    local absolute = script
    if absolute:sub(1, 1) ~= "/" then
        absolute = path_join(lfs.currentdir(), absolute)
    end

    local command = "realpath " .. shell_quote(absolute) .. " 2>/dev/null"
    local pipe = io.popen(command, "r")
    if pipe then
        local resolved = pipe:read("*l")
        pipe:close()
        if resolved and resolved ~= "" then
            absolute = resolved
        end
    end

    return normalize_path(path_join(dirname(dirname(absolute))))
end

local WORKSPACE = os.getenv("OPENCLAW_WORKSPACE")
if not WORKSPACE or WORKSPACE == "" then
    WORKSPACE = script_workspace()
else
    WORKSPACE = normalize_path(WORKSPACE)
end

local DB_DIR = WORKSPACE
local BACKUP_DIR = path_join(WORKSPACE, "db", "backups")
local LOG_DIR = path_join(WORKSPACE, "logs", "db-maintainer")
local IMPORTANT_DIR = path_join(WORKSPACE, "important")

mkdir_p(BACKUP_DIR)
mkdir_p(LOG_DIR)
mkdir_p(IMPORTANT_DIR)

local function json_escape(value)
    return '"' .. value:gsub('[%z\1-\31\\"]', function(char)
        local escapes = {
            ['"'] = '\\"',
            ['\\'] = '\\\\',
            ['\b'] = '\\b',
            ['\f'] = '\\f',
            ['\n'] = '\\n',
            ['\r'] = '\\r',
            ['\t'] = '\\t'
        }
        return escapes[char] or string.format("\\u%04x", char:byte())
    end) .. '"'
end

local function is_array(table_value)
    local count, max = 0, 0
    for key in pairs(table_value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false
        end
        count = count + 1
        if key > max then
            max = key
        end
    end
    return count == max
end

local function json_encode(value, indent, level)
    indent = indent or 0
    level = level or 0
    local kind = type(value)

    if value == nil then
        return "null"
    elseif kind == "boolean" then
        return value and "true" or "false"
    elseif kind == "number" then
        return tostring(value)
    elseif kind == "string" then
        return json_escape(value)
    elseif kind ~= "table" then
        error("Nicht unterstützter JSON-Wert: " .. kind)
    end

    local pad = string.rep(" ", indent * level)
    local child_pad = string.rep(" ", indent * (level + 1))
    local pieces = {}

    if is_array(value) then
        for i = 1, #value do
            pieces[#pieces + 1] = child_pad .. json_encode(value[i], indent, level + 1)
        end
        if #pieces == 0 then
            return "[]"
        end
        return "[\n" .. table.concat(pieces, ",\n") .. "\n" .. pad .. "]"
    end

    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)

    for _, key in ipairs(keys) do
        pieces[#pieces + 1] = child_pad .. json_escape(tostring(key)) .. ": "
            .. json_encode(value[key], indent, level + 1)
    end
    if #pieces == 0 then
        return "{}"
    end
    return "{\n" .. table.concat(pieces, ",\n") .. "\n" .. pad .. "}"
end

local function utf8_char(codepoint)
    if codepoint < 0x80 then
        return string.char(codepoint)
    elseif codepoint < 0x800 then
        return string.char(
            0xC0 + math.floor(codepoint / 0x40),
            0x80 + codepoint % 0x40
        )
    elseif codepoint < 0x10000 then
        return string.char(
            0xE0 + math.floor(codepoint / 0x1000),
            0x80 + math.floor(codepoint / 0x40) % 0x40,
            0x80 + codepoint % 0x40
        )
    end
    return string.char(
        0xF0 + math.floor(codepoint / 0x40000),
        0x80 + math.floor(codepoint / 0x1000) % 0x40,
        0x80 + math.floor(codepoint / 0x40) % 0x40,
        0x80 + codepoint % 0x40
    )
end

local function json_decode(text)
    local index = 1

    local function skip_whitespace()
        while text:sub(index, index):match("%s") do
            index = index + 1
        end
    end

    local function parse_string()
        index = index + 1
        local parts = {}
        while index <= #text do
            local char = text:sub(index, index)
            if char == '"' then
                index = index + 1
                return table.concat(parts)
            elseif char == "\\" then
                index = index + 1
                local escaped = text:sub(index, index)
                local map = {
                    ['"'] = '"',
                    ["\\"] = "\\",
                    ["/"] = "/",
                    ["b"] = "\b",
                    ["f"] = "\f",
                    ["n"] = "\n",
                    ["r"] = "\r",
                    ["t"] = "\t"
                }
                if escaped == "u" then
                    local hex = text:sub(index + 1, index + 4)
                    local codepoint = tonumber(hex, 16)
                    if not codepoint then
                        error("Ungültige Unicode-Escape-Sequenz in JSON")
                    end
                    index = index + 5
                    if codepoint >= 0xD800 and codepoint <= 0xDBFF
                        and text:sub(index, index + 1) == "\\u" then
                        local low = tonumber(text:sub(index + 2, index + 5), 16)
                        if low and low >= 0xDC00 and low <= 0xDFFF then
                            codepoint = 0x10000 + (codepoint - 0xD800) * 0x400
                                + (low - 0xDC00)
                            index = index + 6
                        end
                    end
                    parts[#parts + 1] = utf8_char(codepoint)
                else
                    parts[#parts + 1] = map[escaped] or error("Ungültige Escape-Sequenz in JSON")
                    index = index + 1
                end
            else
                parts[#parts + 1] = char
                index = index + 1
            end
        end
        error("Nicht abgeschlossene Zeichenkette in JSON")
    end

    local parse_value

    local function parse_array()
        index = index + 1
        skip_whitespace()
        local result = {}
        if text:sub(index, index) == "]" then
            index = index + 1
            return result
        end
        while true do
            result[#result + 1] = parse_value()
            skip_whitespace()
            local char = text:sub(index, index)
            if char == "]" then
                index = index + 1
                return result
            elseif char ~= "," then
                error("Ungültiges Array in JSON")
            end
            index = index + 1
            skip_whitespace()
        end
    end

    local function parse_object()
        index = index + 1
        skip_whitespace()
        local result = {}
        if text:sub(index, index) == "}" then
            index = index + 1
            return result
        end
        while true do
            if text:sub(index, index) ~= '"' then
                error("Ungültiger Schlüssel in JSON")
            end
            local key = parse_string()
            skip_whitespace()
            if text:sub(index, index) ~= ":" then
                error("Doppelpunkt im JSON-Objekt erwartet")
            end
            index = index + 1
            skip_whitespace()
            result[key] = parse_value()
            skip_whitespace()
            local char = text:sub(index, index)
            if char == "}" then
                index = index + 1
                return result
            elseif char ~= "," then
                error("Ungültiges Objekt in JSON")
            end
            index = index + 1
            skip_whitespace()
        end
    end

    parse_value = function()
        skip_whitespace()
        local char = text:sub(index, index)
        if char == '"' then
            return parse_string()
        elseif char == "{" then
            return parse_object()
        elseif char == "[" then
            return parse_array()
        end

        local remainder = text:sub(index)
        if remainder:sub(1, 4) == "true" then
            index = index + 4
            return true
        elseif remainder:sub(1, 5) == "false" then
            index = index + 5
            return false
        elseif remainder:sub(1, 4) == "null" then
            index = index + 4
            return nil
        end

        local number = remainder:match("^-?%d+%.?%d*[eE]?[+-]?%d*")
        if number and number ~= "" then
            local parsed = tonumber(number)
            if parsed then
                index = index + #number
                return parsed
            end
        end
        error("Ungültiger JSON-Wert bei Position " .. index)
    end

    local value = parse_value()
    skip_whitespace()
    if index <= #text then
        error("Unerwartete Daten am Ende des JSON")
    end
    return value
end

local function now_timestamp()
    return os.date("%Y-%m-%d %H:%M:%S")
end

local function now_iso()
    return os.date("%Y-%m-%dT%H:%M:%S")
end

local function parse_iso_time(value)
    if type(value) ~= "string" then
        error("Ungültiger Zeitstempel")
    end
    local year, month, day, hour, minute, second =
        value:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)[Tt ](%d%d):(%d%d):(%d%d)")
    if not year then
        error("Ungültiger Zeitstempel: " .. value)
    end
    return os.time({
        year = tonumber(year),
        month = tonumber(month),
        day = tonumber(day),
        hour = tonumber(hour),
        min = tonumber(minute),
        sec = tonumber(second)
    })
end

local function execute_command(command, timeout)
    local base = os.tmpname()
    local stdout_path = base .. ".out"
    local stderr_path = base .. ".err"
    local full_command = "timeout " .. tostring(timeout) .. " sh -c "
        .. shell_quote(command) .. " >" .. shell_quote(stdout_path)
        .. " 2>" .. shell_quote(stderr_path)

    local a, b, c = os.execute(full_command)
    local status
    if type(a) == "number" then
        status = a
    elseif a == true then
        status = c or 0
    else
        status = c or 1
    end

    local stdout = read_file(stdout_path) or ""
    local stderr = read_file(stderr_path) or ""
    os.remove(stdout_path)
    os.remove(stderr_path)
    return status == 0, stdout, stderr, status
end

local function md5_file(filepath)
    local ok, stdout = execute_command("md5sum " .. shell_quote(filepath), 30)
    if not ok then
        return nil
    end
    return stdout:match("^([0-9a-fA-F]+)")
end

local Logger = {}
Logger.__index = Logger

function Logger.new()
    return setmetatable({
        log_file = path_join(LOG_DIR, os.date("%Y-%m-%d") .. ".log")
    }, Logger)
end

function Logger:log(level, message)
    local line = string.format("[%s] [%s] %s", now_timestamp(), level, tostring(message))
    print(line)
    local file, err = io.open(self.log_file, "a")
    if not file then
        error("Logdatei konnte nicht geöffnet werden: " .. tostring(err))
    end
    file:write(line, "\n")
    file:close()
end

function Logger:info(message)
    self:log("INFO", message)
end

function Logger:warn(message)
    self:log("WARN", message)
end

function Logger:error(message)
    self:log("ERROR", message)
end

local DatabaseMaintainer = {}
DatabaseMaintainer.__index = DatabaseMaintainer

function DatabaseMaintainer.new()
    return setmetatable({
        logger = Logger.new(),
        state_file = path_join(DB_DIR, "maintainer_state.json"),
        retention_days = 3
    }, DatabaseMaintainer)
end

function DatabaseMaintainer:load_state()
    local attr = lfs.attributes(self.state_file)
    if attr then
        local content, err = read_file(self.state_file)
        if not content then
            error(err)
        end
        return json_decode(content)
    end
    return {
        last_check = nil,
        last_backup = nil,
        last_tree_update = nil,
        file_hashes = {}
    }
end

function DatabaseMaintainer:save_state(state)
    local ok, err = write_file(self.state_file, json_encode(state, 2) .. "\n")
    if not ok then
        error(err)
    end
end

function DatabaseMaintainer:get_file_hash(filepath)
    return md5_file(filepath)
end

function DatabaseMaintainer:python_tree_fallback(max_depth)
    max_depth = max_depth or 8
    local lines = {WORKSPACE}

    local function walk(dirpath, prefix, depth)
        if depth > max_depth then
            return
        end

        local entries = {}
        local ok, iterator, state, initial = pcall(lfs.dir, dirpath)
        if not ok then
            return
        end
        for name in iterator, state, initial do
            if name ~= "." and name ~= ".." then
                local full_path = path_join(dirpath, name)
                local attr = lfs.symlinkattributes(full_path)
                entries[#entries + 1] = {
                    name = name,
                    path = full_path,
                    is_dir = attr and attr.mode == "directory" or false,
                    is_symlink = attr and attr.mode == "link" or false
                }
            end
        end

        table.sort(entries, function(a, b)
            if a.is_dir ~= b.is_dir then
                return a.is_dir
            end
            return a.name < b.name
        end)

        for i, entry in ipairs(entries) do
            local connector = i == #entries and "└── " or "├── "
            lines[#lines + 1] = prefix .. connector .. entry.name
            if entry.is_dir and not entry.is_symlink then
                local extension = i == #entries and "    " or "│   "
                walk(entry.path, prefix .. extension, depth + 1)
            end
        end
    end

    walk(WORKSPACE, "", 1)
    return table.concat(lines, "\n") .. "\n"
end

function DatabaseMaintainer:run_tree_command()
    local available = execute_command("command -v tree >/dev/null 2>&1", 5)
    if not available then
        self.logger:warn("tree-Binary nicht installiert – nutze Lua-Fallback")
        return self:python_tree_fallback()
    end

    local ok, stdout, stderr = execute_command(
        "tree -a -L 8 " .. shell_quote(WORKSPACE),
        60
    )
    if ok then
        self.logger:info("tree -a -L 8 erfolgreich ausgeführt")
        return stdout
    end

    self.logger:warn("tree command fehlgeschlagen: " .. stderr:gsub("%s+$", "")
        .. " – nutze Lua-Fallback")
    return self:python_tree_fallback()
end

function DatabaseMaintainer:update_tree_file(tree_output)
    if not tree_output or tree_output == "" then
        return false
    end

    local tree_file = path_join(IMPORTANT_DIR, "openclaw-tree.txt")
    local header = "# OpenClaw Workspace Tree\n"
        .. "# Generiert: " .. now_iso() .. "\n"
        .. "# Befehl: tree -a -L 8 " .. WORKSPACE .. "\n"
        .. "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n"

    local ok, err = write_file(tree_file, header .. tree_output)
    if not ok then
        self.logger:error("Fehler beim Schreiben von openclaw-tree.txt: " .. tostring(err))
        return false
    end

    self.logger:info("openclaw-tree.txt aktualisiert: " .. tree_file)
    return true
end

function DatabaseMaintainer:scan_documentations()
    local docs = {}

    local function scan(dirpath, relative_dir)
        local ok, iterator, state, initial = pcall(lfs.dir, dirpath)
        if not ok then
            return
        end

        for name in iterator, state, initial do
            if name ~= "." and name ~= ".." then
                local full_path = path_join(dirpath, name)
                local relative_path = relative_dir == "" and name
                    or path_join(relative_dir, name)
                local link_attr = lfs.symlinkattributes(full_path)
                local attr = lfs.attributes(full_path)

                if link_attr and link_attr.mode ~= "link" and attr then
                    if attr.mode == "directory" then
                        scan(full_path, relative_path)
                    elseif attr.mode == "file" and name:match("%.md$") then
                        if not relative_path:find("db/backups", 1, true)
                            and not relative_path:find("node_modules", 1, true) then
                            docs[#docs + 1] = {
                                path = relative_path,
                                hash = self:get_file_hash(full_path),
                                mtime = attr.modification
                            }
                        end
                    end
                end
            end
        end
    end

    scan(WORKSPACE, "")
    table.sort(docs, function(a, b)
        return a.path < b.path
    end)
    return docs
end

function DatabaseMaintainer:check_for_changes()
    local state = self:load_state()
    state.file_hashes = state.file_hashes or {}
    local current_docs = self:scan_documentations()
    local changes = {}
    local current_hashes = {}

    for _, doc in ipairs(current_docs) do
        local path = doc.path
        current_hashes[path] = doc.hash
        if state.file_hashes[path] == nil then
            changes[#changes + 1] = "NEW: " .. path
        elseif state.file_hashes[path] ~= doc.hash then
            changes[#changes + 1] = "CHANGED: " .. path
        end
    end

    for old_path in pairs(state.file_hashes) do
        if current_hashes[old_path] == nil then
            changes[#changes + 1] = "DELETED: " .. old_path
        end
    end

    table.sort(changes)
    return changes, current_hashes
end

function DatabaseMaintainer:update_databases()
    local script = path_join(WORKSPACE, "scripts", "update_docs_db.py")
    local ok, _, stderr = execute_command(
        "python3 " .. shell_quote(script),
        60
    )
    if ok then
        self.logger:info("docs.db aktualisiert")
        return true
    end

    self.logger:error("DB-Update fehlgeschlagen: " .. stderr)
    return false
end

function DatabaseMaintainer:update_tree_db_v2()
    local script = path_join(WORKSPACE, "scripts", "tree_indexer_v2.py")
    local ok, _, stderr = execute_command(
        "python3 " .. shell_quote(script),
        120
    )
    if ok then
        self.logger:info("tree.db v2 aktualisiert")
        return true
    end

    self.logger:error("Tree-DB v2 fehlgeschlagen: " .. stderr)
    return false
end

function DatabaseMaintainer:create_backup()
    local timestamp = os.date("%Y-%m-%d_%H-%M")
    for _, db_name in ipairs({"docs.db", "tree.db"}) do
        local source = path_join(DB_DIR, db_name)
        if lfs.attributes(source) then
            local backup_name = timestamp .. "_" .. db_name .. ".bak"
            local backup_path = path_join(BACKUP_DIR, backup_name)
            local ok, _, stderr = execute_command(
                "cp -p " .. shell_quote(source) .. " " .. shell_quote(backup_path),
                30
            )
            if not ok then
                error("Backup konnte nicht erstellt werden: " .. stderr)
            end
            self.logger:info("Backup erstellt: " .. backup_name)
        end
    end
    return timestamp
end

function DatabaseMaintainer:cleanup_old_backups()
    local cutoff = os.time() - self.retention_days * 24 * 60 * 60
    local deleted = 0

    for _, db_name in ipairs({"docs.db", "tree.db"}) do
        local ok, iterator, state, initial = pcall(lfs.dir, BACKUP_DIR)
        if ok then
            local names = {}
            for name in iterator, state, initial do
                if name ~= "." and name ~= ".."
                    and name:match("_" .. db_name:gsub("%.", "%%.") .. "%.bak$") then
                    names[#names + 1] = name
                end
            end

            for _, name in ipairs(names) do
                local date_str, time_str = name:match("^(%d%d%d%d%-%d%d%-%d%d)_(%d%d%-%d%d)_")
                if date_str and time_str then
                    local year, month, day = date_str:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
                    local hour, minute = time_str:match("^(%d%d)%-(%d%d)$")
                    local backup_time = os.time({
                        year = tonumber(year),
                        month = tonumber(month),
                        day = tonumber(day),
                        hour = tonumber(hour),
                        min = tonumber(minute),
                        sec = 0
                    })
                    if backup_time < cutoff then
                        local backup_path = path_join(BACKUP_DIR, name)
                        local removed, err = os.remove(backup_path)
                        if removed then
                            deleted = deleted + 1
                            self.logger:info("Altes Backup gelöscht: " .. name)
                        else
                            self.logger:warn("Altes Backup konnte nicht gelöscht werden: "
                                .. name .. ": " .. tostring(err))
                        end
                    end
                else
                    self.logger:warn("Konnte Backup-Datum nicht parsen: " .. name)
                end
            end
        end
    end

    if deleted == 0 then
        self.logger:info("Keine alten Backups zum Löschen")
    else
        self.logger:info(tostring(deleted) .. " alte Backups gelöscht (< 3 Tage)")
    end
end

function DatabaseMaintainer:run_cycle()
    self.logger:info(string.rep("=", 60))
    self.logger:info("DB MAINTAINER CYCLE START")
    self.logger:info(string.rep("=", 60))

    local state = self:load_state()
    state.file_hashes = state.file_hashes or {}

    self.logger:info("Führe tree -a -L 8 aus...")
    local tree_output = self:run_tree_command()
    if tree_output and tree_output ~= "" then
        self:update_tree_file(tree_output)
        state.last_tree_update = now_iso()
    end

    self.logger:info("Aktualisiere tree.db v2...")
    self:update_tree_db_v2()

    self.logger:info("Prüfe auf Dokumentations-Änderungen...")
    local changes, current_hashes = self:check_for_changes()

    if #changes > 0 then
        self.logger:info(tostring(#changes) .. " Änderungen gefunden:")
        for i = 1, math.min(10, #changes) do
            self.logger:info("  - " .. changes[i])
        end
        if #changes > 10 then
            self.logger:info("  ... und " .. tostring(#changes - 10) .. " weitere")
        end

        self.logger:info("Aktualisiere docs.db...")
        if self:update_databases() then
            state.last_check = now_iso()
            state.file_hashes = current_hashes
        end
    else
        self.logger:info("Keine Dokumentations-Änderungen gefunden")
    end

    local last_backup = state.last_backup
    local do_backup
    if last_backup then
        do_backup = os.time() - parse_iso_time(last_backup) >= 60 * 60
    else
        do_backup = true
    end

    if do_backup then
        self.logger:info("Erstelle stündliches Backup...")
        self:create_backup()
        state.last_backup = now_iso()

        self.logger:info("Räume alte Backups auf (3 Tage Retention)...")
        self:cleanup_old_backups()
    else
        self.logger:info("Backup nicht nötig (letztes < 1h)")
    end

    self:save_state(state)

    self.logger:info(string.rep("=", 60))
    self.logger:info("DB MAINTAINER CYCLE END")
    self.logger:info(string.rep("=", 60))
end

local function main()
    local maintainer = DatabaseMaintainer.new()
    local ok, err = pcall(function()
        maintainer:run_cycle()
    end)

    if not ok then
        maintainer.logger:error("CRITICAL ERROR: " .. tostring(err))
        os.exit(1)
    end
end

main()
