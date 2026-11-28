#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "87ee0407359e7d3596f0012597ea180c25c3a59e0fcd2ced88f0cf711606d184", "source_sha256": "9e1571035b3437fe4d1a830b7a20217de22a01508d7fc92bfed5fd58b7738b33", "target_language": "lua"}
-- pplx-inject.mjs — portiert nach lua
-- Quelle: javascript, OpenClaw@main:scripts/pplx-tools/pplx-inject.mjs
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Inject a perplexity.ai web session (the __Secure-next-auth.session-token
-- cookie exported from a local browser) into the codespace vault, so the
-- extension daemon authenticates as Pro without a browser/Cloudflare login.
--
-- Usage: PERPLEXITY_VAULT_PASSPHRASE=... PPLX_DIST=<dist> lua pplx-inject.lua <cookies-file>
-- (normally invoked by pplx-refresh.sh, which resolves passphrase + dist)
--
-- Input file may be: a bare JWT token, a raw "Cookie:" header string, or a
-- JSON array (Cookie-Editor / Playwright export).

local json = require("cjson")
local fs = require("lfs")

local function read_file(path)
  local file = io.open(path, "rb")
  if not file then return nil end
  local content = file:read("*a")
  file:close()
  return content
end

local function write_file(path, data)
  local file = io.open(path, "wb")
  if file then
    file:write(data)
    file:close()
  end
end

local function exec(cmd)
  local handle = io.popen(cmd)
  local result = handle:read("*a")
  handle:close()
  return result
end

local function exists(path)
  local attr = lfs.attributes(path)
  return attr and attr.mode == "directory" or attr and attr.mode == "file"
end

local function mkdir_p(path)
  local dirs = {}
  for dir in string.gmatch(path, "[^/]+") do
    table.insert(dirs, dir)
    local current_path = table.concat(dirs, "/")
    if not exists(current_path) then
      lfs.mkdir(current_path)
    end
  end
end

local PROFILE = os.getenv("PERPLEXITY_PROFILE") or "codespace"
local EMAIL = os.getenv("PPLX_EMAIL") or "KarimKiki@gmx.de"

local args = {...}
if #args < 1 then
  print("usage: lua pplx-inject.lua <cookies-file>")
  os.exit(1)
end

local file = args[1]

-- --- locate the perplexity-user-mcp dist and its Vault / profile chunks ---
local DIST = os.getenv("PPLX_DIST")
if not DIST or not exists(DIST) then
  local find_cmd = 'find "$HOME/.npm/_npx" -type d -path "*perplexity-user-mcp/dist" 2>/dev/null | head -1'
  local result = exec(find_cmd)
  DIST = result:match("^%s*(.-)%s*$")
end

if not DIST or not exists(DIST) then
  print("cannot locate perplexity-user-mcp/dist (set PPLX_DIST)")
  os.exit(1)
end

-- Resolve chunks by following the package's own imports in a stable entry file.
-- esbuild minifies class/function names, so we trust the runner's import map.
local function chunk_for(symbol, entries)
  entries = entries or {"manual-login-runner.mjs", "login-runner.mjs", "cli.mjs"}
  for _, entry in ipairs(entries) do
    local src = read_file(DIST .. "/" .. entry)
    if src then
      for line in src:gmatch("[^\r\n]+") do
        local names_part, chunk_path = line:match('import%s*{([^}]*)}%s*from%s*"(%./chunk-[^"]+%.mjs)"')
        if names_part and chunk_path then
          local names = {}
          for name in names_part:gmatch("[^,%s]+") do
            local trimmed_name = name:match("^%s*(.-)%s*$"):gsub("%s+as%s+.+", "")
            table.insert(names, trimmed_name)
          end
          for _, name in ipairs(names) do
            if name == symbol then
              return DIST .. "/" .. chunk_path:sub(3)
            end
          end
        end
      end
    end
  end
  return nil
end

local vault_chunk = chunk_for("Vault")
local prof_chunk = chunk_for("getProfilePaths")

if not vault_chunk or not prof_chunk then
  print("could not locate Vault/profile chunks in dist")
  os.exit(1)
end

package.path = package.path .. ";" .. vault_chunk .. ";" .. prof_chunk

local Vault = require(vault_chunk:match("([^/]-)%.lua$"))
local profile_module = require(prof_chunk:match("([^/]-)%.lua$"))

local getProfilePaths = profile_module.getProfilePaths
local recordLoginSuccess = profile_module.recordLoginSuccess

-- --- parse the cookie input (token / header / JSON) ---
local text = read_file(file):gsub("^%s*(.-)%s*$", "%1")
local raw

if text:sub(1,1) == "[" or text:sub(1,1) == "{" then
  raw = json.decode(text)
  if type(raw) ~= "table" or (not raw[1] and not raw.cookies) then
    print("expected a JSON array of cookies")
    os.exit(1)
  end
  if not raw[1] and raw.cookies then
    raw = raw.cookies
  end
elseif text:sub(1,3) == "eyJ" and not text:find("=") and not text:find(";") then
  raw = {{name = "__Secure-next-auth.session-token", value = text}}
else
  raw = {}
  for part in text:gmatch("[^;]+") do
    local eq_pos = part:find("=")
    if eq_pos then
      local key = part:sub(1, eq_pos-1):gsub("^%s*(.-)%s*$", "%1")
      local val = part:sub(eq_pos+1):gsub("^%s*(.-)%s*$", "%1")
      table.insert(raw, {name = key, value = val})
    end
  end
end

local function norm_same_site(s)
  local v = tostring(s or ""):lower()
  if v == "no_restriction" or v == "none" then return "None" end
  if v == "strict" then return "Strict" end
  return "Lax"
end

local cookies = {}
for _, c in ipairs(raw) do
  if c.name and c.value then
    local domain = c.domain and tostring(c.domain):find("perplexity") and c.domain or ".perplexity.ai"
    local expires = c.expires or c.expirationDate or -1
    if type(expires) ~= "number" then expires = -1 end
    table.insert(cookies, {
      name = c.name,
      value = c.value,
      domain = domain,
      path = c.path or "/",
      expires = math.floor(expires),
      httpOnly = not not c.httpOnly,
      secure = c.secure ~= false,
      sameSite = norm_same_site(c.sameSite)
    })
  end
end

local names = {}
for _, c in ipairs(cookies) do
  table.insert(names, c.name)
end

print(string.format("Parsed %d perplexity.ai cookies: %s", #cookies, table.concat(names, ", ")))

local has_session_token = false
for _, name in ipairs(names) do
  if name:find("__Secure%-next%-auth%.session%-token") then
    has_session_token = true
    break
  end
end

if not has_session_token then
  print("WARNING: no '__Secure-next-auth.session-token' — session likely won't authenticate.")
end

local paths = getProfilePaths(PROFILE)
if not exists(paths.dir) then
  mkdir_p(paths.dir)
end

local vault = Vault.new()
vault:set(PROFILE, "cookies", json.encode(cookies))
vault:set(PROFILE, "email", EMAIL)

if not exists(paths.modelsCache) then
  write_file(paths.modelsCache, json.encode({models = {}}, nil, 2))
end

recordLoginSuccess(PROFILE, {tier = "pro", loginMode = "manual", lastLogin = os.date("!%Y-%m-%dT%H:%M:%SZ")})

write_file(paths.reinit, tostring(os.time()))

print(string.format("OK: injected %d cookie(s) into vault profile '%s'.", #cookies, PROFILE))
