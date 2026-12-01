#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "6beef1da1c0f6f6d53dcbfd17096d062e16ac4cc62a5ac190410db3554097e5b", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "lua"}
-- test_mobile_bridge.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local function readFileSync(filePath)
    local file = io.open(filePath, "r")
    if not file then
        error("Could not open file: " .. filePath)
    end
    local content = file:read("*a")
    file:close()
    return content
end

local function includes(str, substring)
    return string.find(str, substring, 1, true) ~= nil
end

local function assertIncludes(str, substring)
    if not includes(str, substring) then
        error("Assertion failed: '" .. substring .. "' not found in source")
    end
end

local function assertNotIncludes(str, substring)
    if includes(str, substring) then
        error("Assertion failed: '" .. substring .. "' should not be included")
    end
end

local function assertEqual(a, b, message)
    if a ~= b then
        error(message or "Assertion failed: values are not equal")
    end
end

-- Get current directory and resolve paths
local root = "." -- In Lua we assume script is run from project root
local bridgePath = root .. "/mobile-shared/webview-bridge.js"

-- Read the main bridge file
local source = readFileSync(bridgePath)

-- Run checks on source content
assertIncludes(source, 'location.hostname !== "www.tiktok.com"')
assertIncludes(source, "root.top === root")
assertIncludes(source, "if (!isTop) return")
assertIncludes(source, "MAX_MESSAGE_BYTES = 64 * 1024")
assertIncludes(source, "MAX_AUDIO_SECONDS = 12")
assertIncludes(source, "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400")
assertIncludes(source, "ALLOWED_COMMANDS")
assertIncludes(source, '"set-auto-reconnect"')
assertIncludes(source, '"set-limiter"')
assertIncludes(source, '"scan-recommendations"')
assertIncludes(source, '"cancel-recommendation-scan"')
assertIncludes(source, "MAX_MEDIA_URLS = 12")
assertIncludes(source, "const mediaUrls = new Map()")
assertIncludes(source, 'emit("media-url"')
assertIncludes(source, 'addEventListener("message"')
assertNotIncludes(source, ".send =")
assertNotIncludes(source, "document.cookie")
assertNotIncludes(source, "localStorage")
assertIncludes(source, 'FORCE_RETURN_KEY = "tlc-force-return"')
assertIncludes(source, "sessionStorage.getItem(FORCE_RETURN_KEY)")
assertNotIncludes(source, "sessionStorage.clear")
assertNotIncludes(source, "innerHTML")

-- Check copies in other locations
local copies = {
    "../mobile/ios/Resources/webview-bridge.js",
    "../mobile/android/app/src/main/res/raw/webview_bridge.js"
}

for _, copyPath in ipairs(copies) do
    local copyContent = readFileSync(copyPath)
    assertEqual(copyContent, source, "Bridge copy drifted: " .. copyPath)
end

print("PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards")
