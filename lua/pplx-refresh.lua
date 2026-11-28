#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "e66c6a3d9a125895afc1e417f7c252fd76f6a55877ac3ea0ac2c11410b0b37f9", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "lua"}
-- pplx-refresh.sh — portiert nach lua
-- Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Refresh the codespace Perplexity session from a locally-exported cookie.
--
-- Usage:
--   ./pplx-refresh.sh [cookie-file]
--
-- cookie-file defaults to ~/pplx-cookies.txt. Put your local browser's
-- __Secure-next-auth.session-token value (raw), or the whole Cookie header,
-- or a JSON cookie export, into that file first.
--
-- Steps: ensure daemon browser -> read daemon passphrase -> inject into vault
--        -> trigger reinit -> verify authenticated.

local function split(str, sep)
  local fields = {}
  local pattern = string.format("([^%s]+)", sep)
  str:gsub(pattern, function(c) fields[#fields+1] = c end)
  return fields
end

local function trim(s)
  return s:match("^%s*(.-)%s*$")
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

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local content = f:read("*a")
  f:close()
  return content
end

local function write_file(path, content)
  local f = io.open(path, "w")
  if not f then return false end
  f:write(content)
  f:close()
  return true
end

local function execute_command(cmd)
  local handle = io.popen(cmd .. " 2>/dev/null", "r")
  if not handle then return nil end
  local result = handle:read("*a")
  handle:close()
  return trim(result)
end

local function dir_exists(path)
  local f = io.open(path, "r")
  if f then
    local ok, _, code = f:read(1)
    f:close()
    return code == 21 or code == 13 -- EISDIR or EACCES means it's a directory
  end
  return false
end

local function find_directories(base_path, pattern)
  local results = {}
  local function scan(current_path)
    local handle = io.popen("ls -1 " .. current_path .. " 2>/dev/null")
    if not handle then return end
    for line in handle:lines() do
      local full_path = current_path .. "/" .. line
      local stat_cmd = "stat -c %F " .. full_path .. " 2>/dev/null"
      local stat_handle = io.popen(stat_cmd)
      if stat_handle then
        local stat_result = stat_handle:read("*l")
        stat_handle:close()
        if stat_result == "directory" then
          if full_path:match(pattern) then
            table.insert(results, full_path)
          end
          scan(full_path)
        end
      end
    end
    handle:close()
  end
  if dir_exists(base_path) then
    scan(base_path)
  end
  return results
end

-- Get script directory
local script_path = arg[0]:gsub("/[^/]*$", "") or "."
if script_path == "" then script_path = "." end

-- Configuration
local cfg = os.getenv("PERPLEXITY_CONFIG_DIR") or (os.getenv("HOME") .. "/.perplexity-mcp")
local profile = os.getenv("PERPLEXITY_PROFILE") or "codespace"
local cookie_file = arg[1] or (os.getenv("HOME") .. "/pplx-cookies.txt")

if not file_exists(cookie_file) or #read_file(cookie_file) == 0 then
  print("✗ Cookie file empty/missing: " .. cookie_file)
  print("  Export __Secure-next-auth.session-token from your local browser")
  print("  (DevTools → Application → Cookies → www.perplexity.ai) into that file.")
  os.exit(1)
end

-- 1. ensure the extension daemon has a usable browser (idempotent)
os.execute("bash '" .. script_path .. "/pplx-setup.sh'")

-- 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
local lock = cfg .. "/daemon.lock"
if not file_exists(lock) then
  print("✗ no daemon.lock at " .. lock .. " — is the extension running?")
  os.exit(1)
end

local lock_content = read_file(lock)
local pid = nil
if lock_content then
  local success, result = pcall(function()
    local json = load("return " .. lock_content)()
    return json.pid
  end)
  if success and result then
    pid = tostring(result)
  end
end

if not pid then
  print("✗ Could not parse PID from daemon.lock")
  os.exit(1)
end

-- Check process exists
local ps_result = execute_command("ps -p " .. pid .. " -o pid=")
if not ps_result or ps_result ~= pid then
  print("✗ daemon pid " .. pid .. " not running")
  os.exit(1)
end

-- Read passphrase from environment
local pass = ""
do
  local env_file = "/proc/" .. pid .. "/environ"
  local f = io.open(env_file, "rb")
  if f then
    local content = f:read("*all")
    f:close()
    for entry in content:gmatch("[^\0]+") do
      if entry:match("^PERPLEXITY_VAULT_PASSPHRASE=") then
        pass = entry:match("^PERPLEXITY_VAULT_PASSPHRASE=(.*)")
        break
      end
    end
  end
end

if pass == "" then
  print("✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env")
  os.exit(1)
end

-- 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
local home_dir = os.getenv("HOME")
local npx_base = home_dir .. "/.npm/_npx"
local dist_paths = find_directories(npx_base, "perplexity%-user%-mcp/dist$")
local dist = ""

if #dist_paths > 0 then
  dist = dist_paths[1]
else
  -- Try to populate npx cache
  os.execute("npx -y perplexity-user-mcp --version >/dev/null 2>&1 || true")
  dist_paths = find_directories(npx_base, "perplexity%-user%-mcp/dist$")
  if #dist_paths > 0 then
    dist = dist_paths[1]
  end
end

-- 4. inject
local env_vars = {
  PERPLEXITY_VAULT_PASSPHRASE = pass,
  PERPLEXITY_CONFIG_DIR = cfg,
  PERPLEXITY_PROFILE = profile,
  PPLX_DIST = dist
}

local cmd_parts = {}
for k, v in pairs(env_vars) do
  table.insert(cmd_parts, k .. "='" .. v:gsub("'", "'\"'\"'") .. "'")
end
table.insert(cmd_parts, "node '" .. script_path .. "/pplx-inject.mjs' '" .. cookie_file:gsub("'", "'\"'\"'") .. "'")

local inject_cmd = table.concat(cmd_parts, " ")
local success = os.execute(inject_cmd)
if not success then
  print("✗ Failed to inject cookies")
  os.exit(1)
end

-- 5. trigger daemon reinit
local reinit_file = cfg .. "/profiles/" .. profile .. "/.reinit"
local timestamp = os.time()
if not write_file(reinit_file, tostring(timestamp)) then
  print("✗ Failed to create reinit file")
  os.exit(1)
end
print("→ reinit triggered, waiting for daemon...")

-- 6. verify
local stat_file = cfg .. "/profiles/" .. profile .. "/daemon-status.json"
for i = 1, 20 do
  os.execute("sleep 1.5")
  
  if file_exists(stat_file) then
    local stat_content = read_file(stat_file)
    if stat_content then
      local success_parse, data = pcall(function()
        return load("return " .. stat_content:gsub(":null", ":nil"):gsub(":([%w_]+):", ':"%1":'))()
      end)
      
      if success_parse and type(data) == "table" then
        local auth = data.authenticated
        local tier = data.tier
        
        if auth == true or auth == "true" then
          print("✅ authenticated — tier: " .. (tier or "unknown"))
          os.exit(0)
        end
      end
    end
  end
end

print("⚠️  not authenticated yet. Check: tail -20 " .. cfg .. "/daemon.log")
os.exit(1)
