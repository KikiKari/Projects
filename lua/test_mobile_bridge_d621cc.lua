#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "542dbc6ada26f44557f9e96fcec92e6f9e4d80734d1fc81e3baf3dff8cf75c21", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "lua"}
-- test_mobile_bridge.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
-- Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

local function normalize(p)
  p = p:gsub("\\", "/")
  p = p:gsub("//+", "/")
  return p
end

local function is_absolute(p)
  return p:sub(1, 1) == "/" or p:match("^%a:/") ~= nil
end

local function getcwd()
  local pwd = os.getenv("PWD")
  if pwd and pwd ~= "" then
    return normalize(pwd)
  end
  local f = io.popen("pwd")
  if f then
    local p = f:read("*l")
    f:close()
    if p and p ~= "" then
      return normalize(p)
    end
  end
  return "."
end

local function dirname(p)
  p = normalize(p)
  local d = p:match("^(.*)/[^/]*$")
  if d == nil then
    return "."
  end
  if d == "" then
    return "/"
  end
  return d
end

local function join(...)
  local parts = {...}
  local out = ""
  for _, part in ipairs(parts) do
    if part ~= nil and part ~= "" then
      if out == "" then
        out = part
      else
        if out:sub(-1) == "/" then
          out = out .. part
        else
          out = out .. "/" .. part
        end
      end
    end
  end
  return normalize(out)
end

local function resolve(base, rel)
  local p = join(base, rel)
  local drive = p:match("^(%a:)/")
  local absolute = is_absolute(p)
  local start = 1
  if drive then
    start = #drive + 2
  elseif absolute then
    start = 2
  end
  local rest = p:sub(start)
  local segs = {}
  for seg in rest:gmatch("[^/]+") do
    if seg == "." then
      -- überspringen
    elseif seg == ".." then
      if #segs > 0 and segs[#segs] ~= ".." then
        table.remove(segs)
      elseif not absolute then
        table.insert(segs, seg)
      end
    else
      table.insert(segs, seg)
    end
  end
  local res = table.concat(segs, "/")
  if drive then
    res = drive .. "/" .. res
  elseif absolute then
    res = "/" .. res
  end
  if res == "" then
    res = "."
  end
  return res
end

local function absolute(p)
  if is_absolute(p) then
    return normalize(p)
  end
  return resolve(getcwd(), p)
end

local function script_dir()
  local info = debug.getinfo(1, "S")
  local src = info.source
  if src:sub(1, 1) == "@" then
    src = src:sub(2)
  end
  return absolute(dirname(src))
end

local function read_file(path)
  local f, err = io.open(path, "rb")
  if not f then
    error("Cannot read file: " .. path .. " (" .. tostring(err) .. ")", 2)
  end
  local content = f:read("*a")
  f:close()
  return content
end

local function includes(s, needle)
  return string.find(s, needle, 1, true) ~= nil
end

local function assert_ok(cond, msg)
  if not cond then
    error(msg or "assertion failed", 2)
  end
end

local function assert_strict_equal(actual, expected, msg)
  if actual ~= expected then
    error((msg or "assertion failed") .. "\nExpected: " .. tostring(expected) .. "\nActual: " .. tostring(actual), 2)
  end
end

local function env_or(name, fallback)
  local v = os.getenv(name)
  if v == nil or v == "" then
    return fallback
  end
  return v
end

local root = resolve(script_dir(), "..")
local bridgePath = join(root, "mobile-shared", "webview-bridge.js")
local source = read_file(bridgePath)

assert_ok(includes(source, 'location.hostname !== "www.tiktok.com"'))
assert_ok(includes(source, "root.top === root"))
assert_ok(includes(source, "if (!isTop) return"))
assert_ok(includes(source, "MAX_MESSAGE_BYTES = 64 * 1024"))
assert_ok(includes(source, "MAX_AUDIO_SECONDS = 12"))
assert_ok(includes(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"))
assert_ok(includes(source, "ALLOWED_COMMANDS"))
assert_ok(includes(source, '"set-auto-reconnect"'))
assert_ok(includes(source, '"set-limiter"'))
assert_ok(includes(source, '"scan-recommendations"'))
assert_ok(includes(source, '"cancel-recommendation-scan"'))
assert_ok(includes(source, "MAX_MEDIA_URLS = 12"))
assert_ok(includes(source, "const mediaUrls = new Map()"))
assert_ok(includes(source, 'emit("media-url"'))
assert_ok(includes(source, 'addEventListener("message"'))
assert_ok(not includes(source, ".send ="))
assert_ok(not includes(source, "document.cookie"))
assert_ok(not includes(source, "localStorage"))
assert_ok(includes(source, 'FORCE_RETURN_KEY = "tlc-force-return"'))
assert_ok(includes(source, "sessionStorage.getItem(FORCE_RETURN_KEY)"))
assert_ok(not includes(source, "sessionStorage.clear"))
assert_ok(not includes(source, "innerHTML"))

local copies = {
  join(env_or("TLC_IOS_ROOT", join(root, "..")), "mobile", "ios", "Resources", "webview-bridge.js"),
  join(env_or("TLC_ANDROID_ROOT", join(root, "..")), "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")
}

for _, copy in ipairs(copies) do
  local copy_source = read_file(copy)
  assert_strict_equal(copy_source, source, "Bridge copy drifted: " .. copy)
end

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
