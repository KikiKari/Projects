#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "5e30de7feb5e814972277b3c1d1efc7001637f346654488f808284331120a263", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "lua"}
-- tree_fallback.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
-- Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

-- Fallback tree generator for when the `tree` binary is unavailable.
--
-- Produces output similar to `tree -a -L <depth>` and writes it to
-- important/openclaw-tree.txt with a timestamp header.

local WORKSPACE = "/workspace"
local DEPTH = 6
local SKIP = {
    [".git"] = true,
    ["node_modules"] = true,
    ["__pycache__"] = true,
    ["venv"] = true,
    [".cache"] = true,
    [".npm"] = true,
    [".local"] = true
}
local OUT_DIR = WORKSPACE .. "/important"
local OUT_FILE = OUT_DIR .. "/openclaw-tree.txt"

local function is_dir(path)
    local f = io.open(path, "r")
    if f then
        f:close()
        local attr = io.stat(path)
        return attr and attr.mode == "dir"
    end
    return false
end

local function walk(path, prefix, depth)
    local lines = {}
    if depth >= DEPTH then
        return lines
    end

    local entries = {}
    local handle = io.popen("ls -1A '" .. path .. "' 2>/dev/null")
    if handle then
        for line in handle:lines() do
            table.insert(entries, line)
        end
        handle:close()
    end

    -- Filter and sort entries
    local filtered = {}
    for _, name in ipairs(entries) do
        if not SKIP[name] then
            table.insert(filtered, name)
        end
    end

    table.sort(filtered, function(a, b)
        local pathA = path .. "/" .. a
        local pathB = path .. "/" .. b
        local isDirA = is_dir(pathA)
        local isDirB = is_dir(pathB)
        if isDirA == isDirB then
            return a < b
        end
        return isDirA and not isDirB
    end)

    for i, name in ipairs(filtered) do
        local fullPath = path .. "/" .. name
        local last = (i == #filtered)
        local connector = last and "└── " or "├── "
        local suffix = is_dir(fullPath) and "/" or ""
        table.insert(lines, prefix .. connector .. name .. suffix)

        if is_dir(fullPath) and not (io.popen("readlink -f '" .. fullPath .. "' 2>/dev/null"):read("*a"):gsub("^%s*(.-)%s*$", "%1") ~= fullPath) then
            local extension = last and "    " or "│   "
            local subLines = walk(fullPath, prefix .. extension, depth + 1)
            for _, l in ipairs(subLines) do
                table.insert(lines, l)
            end
        end
    end

    return lines
end

local function main()
    local lines = {WORKSPACE}
    local treeLines = walk(WORKSPACE, "", 0)
    for _, line in ipairs(treeLines) do
        table.insert(lines, line)
    end

    local body = table.concat(lines, "\n") .. "\n"

    local timestamp = os.date("%Y-%m-%dT%H:%M:%S")
    local header = string.format(
        "# OpenClaw Workspace Tree\n" ..
        "# Generiert: %s\n" ..
        "# Fallback (tree binary nicht verfuegbar), Tiefe %d\n" ..
        "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n",
        timestamp, DEPTH
    )

    -- Ensure output directory exists
    os.execute("mkdir -p '" .. OUT_DIR .. "'")

    -- Write file
    local file = io.open(OUT_FILE, "w")
    if file then
        file:write(header .. body)
        file:close()
    end

    print(string.format("openclaw-tree.txt aktualisiert (Fallback): %s (%d Eintraege)", OUT_FILE, #lines))
end

main()
