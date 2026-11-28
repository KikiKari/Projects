#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "7f9a14fa5ece3d07e3173fc9c9298acbbd9911968b1f347e94c619397d5dedd5", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "lua"}
-- serve_compare_transfer.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare"
local TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
local HOST_IP = "89.58.15.220"
local PORT = "80"
local SELF_PATH = arg[0]

-- Function to find files recursively
local function find_files(directory)
    local files = {}
    local handle = io.popen('find "' .. directory .. '" -maxdepth 1 -type f -not -path "' .. SELF_PATH .. '" -print0 | sort -z')
    if handle then
        local result = handle:read("*a")
        handle:close()
        
        -- Split by null character
        for file in string.gmatch(result, "[^%z]+") do
            table.insert(files, file)
        end
    end
    return files
end

local files = find_files(COMPARE_DIR)

if #files == 0 then
    print("Keine Dateien in " .. COMPARE_DIR .. " gefunden.")
    os.exit(1)
end

print()
print("Bereitgestellte Dateien aus " .. COMPARE_DIR .. ":")
for _, src in ipairs(files) do
    print("- " .. src:match("([^/]+)$"))
end

print()
print("Copy/Paste auf anderem Gateway (Download nach " .. TRANSFER_DIR .. "):")
for _, src in ipairs(files) do
    local file = src:match("([^/]+)$")
    print("curl -fL --retry 3 --connect-timeout 10 -o " .. TRANSFER_DIR .. "/" .. file .. " http://" .. HOST_IP .. ":" .. PORT .. "/" .. file)
end

print()
print("Server auf Port " .. PORT .. " aktiv. Beenden mit STRG+C.")
print()

-- Change directory and start HTTP server
os.execute("cd " .. COMPARE_DIR .. " && python3 -m http.server " .. PORT .. " --bind 0.0.0.0")
