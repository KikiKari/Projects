#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4ef5df99976cd53cec6c96040a8250e08c9b81e6d34025fa6648affb00993868", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "lua"}
-- update_docs_db.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
-- Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

--[[
Scannt alle vorhandenen Dokumentationen und aktualisiert docs.db
]]

local WORKSPACE = "/home/openclaw/.openclaw/workspace"
local DB_PATH = WORKSPACE .. "/db/docs.db"

-- ---------------------------------------------------------------------------
-- Hilfsfunktionen für Shell-Aufrufe (Bordmittel: io.popen / os.execute)
-- ---------------------------------------------------------------------------

-- Maskiert einen String für die Benutzung in der Shell
local function shell_quote(s)
    return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

-- Führt einen Befehl aus und liefert dessen Ausgabe als String
local function capture(cmd)
    local pipe = io.popen(cmd, "r")
    if not pipe then return nil end
    local out = pipe:read("*a")
    pipe:close()
    return out
end

-- Führt einen Befehl aus, liefert true bei Erfolg
local function execute(cmd)
    local ok = os.execute(cmd)
    return ok == true or (ok and ok ~= 0)
end

-- Prüft, ob ein Pfad existiert (Datei, Verzeichnis oder Symlink)
local function path_exists(p)
    return execute(("test -e %s || test -L %s"):format(
        shell_quote(p), shell_quote(p)))
end

local function is_dir(p)
    return execute(("test -d %s"):format(shell_quote(p)))
end

local function is_file(p)
    return execute(("test -f %s"):format(shell_quote(p)))
end

local function is_symlink(p)
    return execute(("test -L %s"):format(shell_quote(p)))
end

-- Ziel eines Symlinks
local function readlink(p)
    local out = capture(("readlink %s 2>/dev/null"):format(shell_quote(p)))
    if not out or out == "" then return nil end
    return out:gsub("\n$", "")
end

-- Listet die Einträge eines Verzeichnisses auf (Namen ohne Pfad)
local function list_dir(path)
    local entries = {}
    local out = capture(("ls -1A %s 2>/dev/null"):format(shell_quote(path)))
    if not out then return entries end
    for name in out:gmatch("[^\r\n]+") do
        table.insert(entries, name)
    end
    return entries
end

-- Liefert die mtime einer Datei als Unix-Zeitstempel (GNU- und BSD-stat)
local function file_mtime(p)
    local out = capture(("stat -c %%Y %s 2>/dev/null"):format(shell_quote(p)))
    local t = out and tonumber(out:match("^%s*(%d+)"))
    if not t then
        out = capture(("stat -f %%m %s 2>/dev/null"):format(shell_quote(p)))
        t = out and tonumber(out:match("^%s*(%d+)"))
    end
    return t
end

-- ---------------------------------------------------------------------------
-- Dokumentations-Scan
-- ---------------------------------------------------------------------------

-- Extrahiert erste Zeile als Beschreibung
local function get_description(md_file)
    local f = io.open(md_file, "r")
    if not f then return "Dokumentation" end
    local first_line = f:read("*l")
    f:close()
    first_line = first_line or ""
    first_line = first_line:gsub("^%s+", ""):gsub("%s+$", "")
    if first_line:sub(1, 1) == "#" then
        return first_line:gsub("^%s*#+%s*", ""):gsub("%s+$", "")
    end
    if #first_line > 50 then
        return first_line:sub(1, 50) .. "..."
    end
    return first_line
end

-- Gibt letzte Änderung zurück
local function get_mtime(md_file)
    local t = file_mtime(md_file)
    if t then return os.date("%Y-%m-%d", t) end
    return "2026-04-18"
end

-- Scannt alle .md Dateien in einem Verzeichnis (nur Dateien, keine Symlinks)
local function scan_md_dir(dir)
    local files = {}
    if not is_dir(dir) then return files end
    for _, name in ipairs(list_dir(dir)) do
        if name:match("%.md$") then
            local full = dir .. "/" .. name
            if is_file(full) and not is_symlink(full) then
                table.insert(files, { name = name, full = full })
            end
        end
    end
    return files
end

-- Scannt alle .md Dateien im Workspace
