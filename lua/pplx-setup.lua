#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4756e9adc05c5d273f3c118462252ba8775eb3ddd92889da3a3a480e873c8503", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "lua"}
-- pplx-setup.sh — portiert nach lua
-- Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- One-time (idempotent): make sure the Perplexity VS Code extension daemon can
-- find a Chromium. The daemon uses its OWN bundled patchright, which pins a
-- specific chromium revision; install exactly that revision.

local function shell_exec(cmd)
  local handle = io.popen(cmd .. " 2>/dev/null")
  if not handle then return nil end
  local result = handle:read("*a")
  handle:close()
  return result and result:gsub("%s+$", "")
end

local function file_exists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  else
    return false
  end
end

local function find_latest_patchright()
  local home = os.getenv("HOME")
  local pattern = home .. "/.vscode-remote/extensions/nskha.perplexity-vscode-*/dist/node_modules/patchright"
  
  -- Use find command to locate all patchright directories
  local cmd = "find " .. home .. "/.vscode-remote/extensions -type d -path '*/nskha.perplexity-vscode-*/dist/node_modules/patchright' 2>/dev/null | sort -V"
  local result = shell_exec(cmd)
  
  if not result or result == "" then
    return nil
  end
  
  -- Get the last (highest version) entry
  local paths = {}
  for path in result:gmatch("[^\n]+") do
    table.insert(paths, path)
  end
  
  return #paths > 0 and paths[#paths] or nil
end

local extpr = find_latest_patchright()

if not extpr then
  print("[setup] extension patchright not found — is the Perplexity extension installed?")
  os.exit(0)
end

-- Try to get the expected chromium path
local get_exec_path_cmd = string.format('node -e "const {chromium}=require(\'%s\');console.log(chromium.executablePath())"', extpr)
local exp = shell_exec(get_exec_path_cmd)

if exp and exp ~= "" and file_exists(exp) then
  print("[setup] daemon browser already present: " .. exp)
  os.exit(0)
end

print("[setup] installing matching chromium for the extension daemon (expected: " .. (exp or "unknown") .. ")...")
local install_cmd = string.format('node "%s/cli.js" install chromium', extpr)
os.execute(install_cmd)
print("[setup] done.")
