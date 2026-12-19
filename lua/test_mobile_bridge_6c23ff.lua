#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "7a45e1bd20559e5fc4c924a276b07c6c7ffa39fa22649418ebb5107a17087384", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "lua"}
-- test_mobile_bridge.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
-- Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

local function dirname(p)
  p = p:gsub("\\", "/")
  local dir = p:match("^(.*)/[^/]*$")
  if dir == nil then return "." end
  if dir == "" then return "/" end
  return dir
end

local function normalize(p)
  p = p:gsub("\\", "/")
  local isAbs = p:sub(1, 1) == "/"
  local parts = {}
  for part in p:gmatch("[^/]+") do
    if part == ".." then
      if #parts > 0 and parts[#parts] ~= ".." then
        table.remove(parts)
      elseif not isAbs then
        table.insert(parts, "..")
      end
    elseif part ~= "." then
      table.insert(parts, part)
    end
  end
  local res = table.concat(parts, "/")
  if isAbs then res = "/" .. res end
  if res == "" then res = "." end
  return res
end

local function join(...)
  local args = {...}
  local parts = {}
  for i = 1, #args do
    if args[i] and args[i] ~= "" then
      table.insert(parts, args[i])
    end
  end
  return normalize(table.concat(parts, "/"))
end

local function resolve(...)
  local args = {...}
  local parts = {}
  for i = 1, #args do
    if args[i] and args[i] ~= "" then
      table.insert(parts, args[i])
    end
  end
  local p = table.concat(parts, "/")
  if p:sub(1, 1) ~= "/" then
    local cwd = os.getenv("PWD") or "."
    p = cwd .. "/" .. p
  end
  return normalize(p)
end

local function getScriptDir()
  local info = debug.getinfo(1, "S")
  local source = info.source
  if source:sub(1, 1) == "@" then source = source:sub(2) end
  if source == "" or source:sub(1, 1) == "=" then return "." end
  return dirname(source)
end

local function readFile(p)
  local f, err = io.open(p, "r")
  if not f then error("cannot open " .. p .. ": " .. tostring(err), 2) end
  local content = f:read("*a")
  f:close()
  return content
end

local function includes(s, sub)
  return s:find(sub, 1, true) ~= nil
end

local function assert_includes(s, sub)
  assert(includes(s, sub), "expected source to include: " .. sub)
end

local function assert_not_includes(s, sub)
  assert(not includes(s, sub), "expected source not to include: " .. sub)
end

local scriptDir = getScriptDir()
local root = resolve(scriptDir, "..")
local bridgePath = join(root, "mobile-shared", "webview-bridge.js")
local source = readFile(bridgePath)

assert(type(source) == "string" and #source > 0, "bridge source is empty")

assert_includes(source, 'location.hostname !== "www.tiktok.com"')
assert_includes(source, "root.top === root")
assert_includes(source, "if (!isTop) return")
assert_includes(source, "MAX_MESSAGE_BYTES = 64 * 1024")
assert_includes(source, "MAX_AUDIO_SECONDS = 12")
assert_includes(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")
assert_includes(source, "ALLOWED_COMMANDS")
assert_includes(source, '"set-auto-reconnect"')
assert_includes(source, '"set-limiter"')
assert_includes(source, '"scan-recommendations"')
assert_includes(source, '"cancel-recommendation-scan"')
assert_includes(source, "MAX_MEDIA_URLS = 12")
assert_includes(source, "const mediaUrls = new Map()")
assert_includes(source, 'emit("media-url"')
assert_includes(source, 'addEventListener("message"')
assert_not_includes(source, ".send =")
assert_not_includes(source, "document.cookie")
assert_not_includes(source, "localStorage")
assert_includes(source, 'FORCE_RETURN_KEY = "tlc-force-return"')
assert_includes(source, "sessionStorage.getItem(FORCE_RETURN_KEY)")
assert_not_includes(source, "sessionStorage.clear")
assert_not_includes(source, "innerHTML")

local copies = {
  join(root, "..", "mobile", "ios", "Resources", "webview-bridge.js")
}
local androidRoot = os.getenv("TLC_ANDROID_ROOT")
if androidRoot and androidRoot ~= "" then
  table.insert(copies, join(androidRoot, "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js"))
end

for _, copy in ipairs(copies) do
  local copySource = readFile(copy)
  assert(copySource == source, string.format("Bridge copy drifted: %s", copy))
end

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
