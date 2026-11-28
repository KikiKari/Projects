#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "c25d7df5624867732d34e80757853bf99408238113aedff6d7ae40b25dad3e62", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "lua"}
-- serve_compare_transfer.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare"
local TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
local HOST_IP = "152.53.145.65"
local PORT = "80"
local SELF_PATH = arg[0]

-- Function to execute shell command and return output
local function exec(cmd)
  local handle = io.popen(cmd)
  local result = handle:read("*a")
  handle:close()
  return result
end

-- Get list of files in directory
local function get_files(dir)
  local files = {}
  local cmd = 'find "' .. dir .. '" -maxdepth 1 -type f -not -path "' .. SELF_PATH .. '" -print0 | sort -z'
  local handle = io.popen(cmd)
  
  for filename in handle:lines() do
    if filename ~= "" and filename ~= dir .. "/" .. SELF_PATH then
      table.insert(files, filename)
    end
  end
  
  handle:close()
  return files
end

-- Get basename of file path
local function basename(filepath)
  local parts = {}
  for part in string.gmatch(filepath, "[^/]+") do
    table.insert(parts, part)
  end
  return parts[#parts]
end

local files = get_files(COMPARE_DIR)

if #files == 0 then
  print("Keine Dateien in " .. COMPARE_DIR .. " gefunden.")
  os.exit(1)
end

print()
print("Bereitgestellte Dateien aus " .. COMPARE_DIR .. ":")
for _, src in ipairs(files) do
  print("- " .. basename(src))
end

print()
print("Copy/Paste auf anderem Gateway (Download nach " .. TRANSFER_DIR .. "):")
for _, src in ipairs(files) do
  local file = basename(src)
  print("curl -fL --retry 3 --connect-timeout 10 -o " .. TRANSFER_DIR .. "/" .. file .. " http://" .. HOST_IP .. ":" .. PORT .. "/" .. file)
end

print()
print("Server auf Port " .. PORT .. " aktiv. Beenden mit STRG+C.")
print()

-- Change directory and start HTTP server
os.execute("cd " .. COMPARE_DIR .. " && python3 -m http.server " .. PORT .. " --bind 0.0.0.0")
