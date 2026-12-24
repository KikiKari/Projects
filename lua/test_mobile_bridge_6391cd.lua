#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "51230c3cf3e0ad468a698ae6e8d3492fc674133bf1f3a5adf2aacd8f23aca15c", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "lua"}
-- test_mobile_bridge.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local function normalize(path)
  local parts = {}
  local absolute = path:sub(1, 1) == "/"

  for part in path:gmatch("[^/]+") do
    if part == ".." then
      if #parts > 0 and parts[#parts] ~= ".." then
        parts[#parts] = nil
      elseif not absolute then
        parts[#parts + 1] = part
      end
    elseif part ~= "." and part ~= "" then
      parts[#parts + 1] = part
    end
  end

  local result = table.concat(parts, "/")
  if absolute then
    return "/" .. result
  end
  return result ~= "" and result or "."
end

local function join(...)
  local parts = { ... }
  local result = parts[1] or ""
  for i = 2, #parts do
    local part = parts[i]
    if part:sub(1, 1) == "/" then
      result = part
    elseif result == "" or result:sub(-1) == "/" then
      result = result .. part
    else
      result = result .. "/" .. part
    end
  end
  return normalize(result)
end

local function dirname(path)
  local trimmed = path:gsub("/+$", "")
  local parent = trimmed:match("^(.*)/[^/]*$")
  if parent == nil or parent == "" then
    return path:sub(1, 1) == "/" and "/" or "."
  end
  return parent
end

local function readFile(path)
  local file, err = io.open(path, "rb")
  assert(file, err or ("Unable to read file: " .. path))
  local contents = file:read("*a")
  file:close()
  return contents
end

local function contains(source, text)
  return source:find(text, 1, true) ~= nil
end

local cwdPipe = io.popen("pwd")
assert(cwdPipe, "Unable to determine current directory")
local cwd = cwdPipe:read("*l")
cwdPipe:close()

local scriptPath = arg[0] or "."
if scriptPath:sub(1, 1) ~= "/" then
  scriptPath = join(cwd, scriptPath)
else
  scriptPath = normalize(scriptPath)
end

local root = join(dirname(scriptPath), "..")
local bridgePath = join(root, "mobile-shared", "webview-bridge.js")
local source = readFile(bridgePath)

assert(contains(source, 'location.hostname !== "www.tiktok.com"'))
assert(contains(source, "root.top === root"))
assert(contains(source, "if (!isTop) return"))
assert(contains(source, "MAX_MESSAGE_BYTES = 64 * 1024"))
assert(contains(source, "MAX_AUDIO_SECONDS = 12"))
assert(contains(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"))
assert(contains(source, "ALLOWED_COMMANDS"))
assert(contains(source, '"set-auto-reconnect"'))
assert(contains(source, '"set-limiter"'))
assert(contains(source, '"scan-recommendations"'))
assert(contains(source, '"cancel-recommendation-scan"'))
assert(contains(source, "MAX_MEDIA_URLS = 12"))
assert(contains(source, "const mediaUrls = new Map()"))
assert(contains(source, 'emit("media-url"'))
assert(contains(source, 'addEventListener("message"'))
assert(not contains(source, ".send ="))
assert(not contains(source, "document.cookie"))
assert(not contains(source, "localStorage"))
assert(contains(source, 'FORCE_RETURN_KEY = "tlc-force-return"'))
assert(contains(source, "sessionStorage.getItem(FORCE_RETURN_KEY)"))
assert(not contains(source, "sessionStorage.clear"))
assert(not contains(source, "innerHTML"))

local copies = {}
local iosRoot = os.getenv("TLC_IOS_ROOT")
if iosRoot and iosRoot ~= "" then
  copies[#copies + 1] = join(iosRoot, "mobile", "ios", "Resources", "webview-bridge.js")
end
copies[#copies + 1] = join(root, "..", "mobile", "android", "app", "src", "main", "res", "raw", "webview_bridge.js")

for _, copy in ipairs(copies) do
  assert(readFile(copy) == source, "Bridge copy drifted: " .. copy)
end

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
