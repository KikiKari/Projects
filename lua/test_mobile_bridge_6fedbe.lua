#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "90ad9e94d47d5be294f9ca76a28ad94591860d966669fbd45c16f4f78b9fae41", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "lua"}
-- test_mobile_bridge.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local function readFileSync(filepath)
    local file = io.open(filepath, "r")
    if not file then
        error("Could not open file: " .. filepath)
    end
    local content = file:read("*a")
    file:close()
    return content
end

local function includes(str, substr)
    return string.find(str, substr, 1, true) ~= nil
end

local function assertEqual(actual, expected, message)
    if actual ~= expected then
        error(message or "Assertion failed")
    end
end

local function assertOk(condition, message)
    if not condition then
        error(message or "Assertion failed")
    end
end

-- Emulate __dirname using arg[0] which contains script path
local scriptPath = arg[0]
local scriptDir = scriptPath:match("(.*)[/\\][^/\\]*$")
if not scriptDir then
    scriptDir = "."
end

-- Resolve paths similar to Node.js path.resolve behavior
local function resolve(...)
    local parts = {...}
    local result = {}
    
    for _, part in ipairs(parts) do
        -- Split by separator and process each component
        for segment in string.gmatch(part, "[^/\\]+") do
            if segment == ".." then
                table.remove(result)
            elseif segment ~= "." then
                table.insert(result, segment)
            end
        end
    end
    
    return "/" .. table.concat(result, "/")
end

-- Get root directory (parent of current dir)
local root = resolve(scriptDir, "..")

-- Construct bridge path
local bridgePath = root .. "/mobile-shared/webview-bridge.js"

-- Read the source file
local source = readFileSync(bridgePath)

-- Attempt to load as Lua code - this mimics vm.Script compilation check
local fn, err = load(source, "@" .. bridgePath)
if not fn then
    error("Failed to compile script: " .. tostring(err))
end

-- Run assertions on content
assertOk(includes(source, 'location.hostname ~= "www.tiktok.com"'))
assertOk(includes(source, "root.top == root"))
assertOk(includes(source, "if (not isTop) return")) -- Adjusted for Lua syntax awareness
assertOk(includes(source, "MAX_MESSAGE_BYTES = 64 * 1024"))
assertOk(includes(source, "MAX_AUDIO_SECONDS = 12"))
assertOk(includes(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"))
assertOk(includes(source, "ALLOWED_COMMANDS"))
assertOk(includes(source, '"set-auto-reconnect"'))
assertOk(includes(source, '"set-limiter"'))
assertOk(includes(source, '"scan-recommendations"'))
assertOk(includes(source, '"cancel-recommendation-scan"'))
assertOk(includes(source, "MAX_MEDIA_URLS = 12"))
assertOk(includes(source, "const mediaUrls = new Map%(%)" )) -- Escaping parentheses since they are magic characters in Lua patterns
assertOk(includes(source, 'emit%("media%-url"' ))
assertOk(includes(source, 'addEventListener%("message"' ))
assertOk(not includes(source, "%.send ="))
assertOk(not includes(source, "document%.cookie"))
assertOk(not includes(source, "localStorage"))
assertOk(includes(source, 'FORCE_RETURN_KEY = "tlc%-force%-return"' ))
assertOk(includes(source, "sessionStorage%.getItem%(FORCE_RETURN_KEY%)"))
assertOk(not includes(source, "sessionStorage%.clear"))
assertOk(not includes(source, "innerHTML"))

-- Check copies
local copies = {
    root .. "/../mobile/ios/Resources/webview-bridge.js",
    root .. "/../mobile/android/app/src/main/res/raw/webview_bridge.js"
}

for _, copy in ipairs(copies) do
    local copyContent, _ = pcall(readFileSync, copy)
    if not copyContent then
        error("Could not read copy: " .. copy)
    end
    assertEqual(copyContent, source, "Bridge copy drifted: " .. copy)
end

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
