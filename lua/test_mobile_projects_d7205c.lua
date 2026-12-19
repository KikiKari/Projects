#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "6bdd37f2b71cfc791c6d3a599ff6b4f5ad2fde30042b31c56f09fe9a9c1ec685", "source_sha256": "d7205cd67bbc5d61a633ae0c6e82b69c67d9d380febf4ce47f8890daf93c15ba", "target_language": "lua"}
-- test_mobile_projects.py — portiert nach lua
-- Quelle: python, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_projects.py
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_projects.py
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_projects.py
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_projects.py
-- Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

local json = require("dkjson") -- Using dkjson as standard Lua JSON library
local lfs = require("lfs")     -- LuaFileSystem for directory/file operations
local io = io
local os = os
local string = string
local table = table
local assert = assert
local pairs = pairs
local ipairs = ipairs
local type = type
local error = error

-- Helper: resolve path relative to current script's directory
local function resolve_path(...)
    local parts = { ... }
    local path = table.concat(parts, "/")
    local script_dir = lfs.currentdir()
    local script_path = debug.getinfo(1, "S").source:sub(2):gsub("/[^/]*$", "")
    return script_path .. "/" .. path
end

-- Helper: read entire file as string
local function read_file(path)
    local file, err = io.open(path, "r")
    if not file then error("Cannot open file '" .. path .. "': " .. (err or "unknown error")) end
    local content = file:read("*a")
    file:close()
    return content
end

-- Helper: read entire file as binary (bytes)
local function read_file_binary(path)
    local file, err = io.open(path, "rb")
    if not file then error("Cannot open binary file '" .. path .. "': " .. (err or "unknown error")) end
    local content = file:read("*a")
    file:close()
    return content
end

-- Helper: check if path exists
local function path_exists(path)
    local attr = lfs.attributes(path)
    return attr ~= nil
end

-- Helper: glob pattern matching for *.aar (simple implementation)
local function glob_aar(dir)
    local result = {}
    local iter, dir_obj = lfs.dir(dir)
    if not iter then return result end
    for entry in iter, dir_obj do
        if entry ~= "." and entry ~= ".." then
            local full = dir .. "/" .. entry
            local attr = lfs.attributes(full)
            if attr and attr.mode == "file" and entry:match("%.aar$") then
                table.insert(result, full)
            end
        end
    end
    return result
end

-- Helper: check if string contains substring
local function contains(str, substr)
    return str:find(substr, 1, true) ~= nil
end

-- Helper: require condition
local function require(cond, msg)
    if not cond then
        error("Assertion failed: " .. (msg or "unknown"))
    end
end

-- Compute root: two levels up from script location
local script_path = debug.getinfo(1, "S").source:sub(2)
local script_dir = script_path:gsub("/[^/]*$", "")
local ROOT = script_dir:gsub("/[^/]*$", ""):gsub("/[^/]*$", "")
local IOS = ROOT .. "/mobile/ios"
local ANDROID = ROOT .. "/mobile/android"
local SHARED = ROOT .. "/plugin-source/mobile-shared/webview-bridge.js"

-- Check Android
if path_exists(ANDROID) then
    local manifest = read_file(ANDROID .. "/app/src/main/AndroidManifest.xml")
    local gradle = read_file(ANDROID .. "/app/build.gradle.kts")
    local android_webview = read_file(ANDROID .. "/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt")

    require(contains(gradle, 'minSdk = 21') and contains(gradle, 'versionName = "0.8.2"'), "Android version contract")
    require(contains(manifest, 'usesCleartextTraffic="false"'), "Android cleartext must be disabled")
    require(not contains(android_webview, "addJavascriptInterface"), "insecure Android JavaScript interface")
    require(contains(android_webview, "addWebMessageListener") and contains(android_webview, "ALLOWED_ORIGIN"), "origin-restricted Android bridge")
    require(#glob_aar(ANDROID .. "/app/libs") == 0, "ShazamKit AAR must not be committed")
    require(read_file_binary(SHARED) == read_file_binary(ANDROID .. "/app/src/main/res/raw/webview_bridge.js"), "Android bridge copy drift")
end

-- Check iOS
if path_exists(IOS) then
    local ios_webview = read_file(IOS .. "/TikTokLiveCompanion/CompanionWebView.swift")
    local pbx = read_file(IOS .. "/TikTokLiveCompanion.xcodeproj/project.pbxproj")

    require(contains(ios_webview, "forMainFrameOnly: false") and contains(ios_webview, 'securityOrigin.host == "www.tiktok.com"'), "origin-restricted iOS subframe bridge")
    require(contains(pbx, "MARKETING_VERSION = 0.8.2") and contains(pbx, "IPHONEOS_DEPLOYMENT_TARGET = 15.0"), "iOS version contract")
    require(contains(pbx, "StreamNameNormalizer.swift in Sources") and
            contains(pbx, "StreamNameNormalizerTests.swift in Sources") and
            contains(pbx, "MobileUIStructureTests.swift in Sources"), "iOS source and XCTest membership")
    require(read_file_binary(SHARED) == read_file_binary(IOS .. "/Resources/webview-bridge.js"), "iOS bridge copy drift")

    -- Parse Info.plist manually (simple key-value extraction)
    local plist_path = IOS .. "/TikTokLiveCompanion/Info.plist"
    local plist_content = read_file(plist_path)
    local version = nil
    for line in plist_content:gmatch("[^\r\n]+") do
        if line:match("<key>CFBundleShortVersionString</key>") then
            local next_line = plist_content:match("[^\r\n]*\r?\n[^\r\n]*", line:match("%d+"))
            -- Simpler: find next <string>...</string> after key
            local after = plist_content:sub(line:match("%d+") or #line + 1)
            local val_match = after:match("<string>([^<]+)</string>")
            if val_match then
                version = val_match
                break
            end
        end
    end
    require(version == "0.8.2", "iOS plist version")
end

-- Check for .p8 files
local function has_p8_files(root)
    local function search(dir)
        local iter, dir_obj = lfs.dir(dir)
        if not iter then return false end
        for entry in iter, dir_obj do
            if entry ~= "." and entry ~= ".." then
                local full = dir .. "/" .. entry
                local attr = lfs.attributes(full)
                if attr then
                    if attr.mode == "file" and entry:match("%.p8$") then
                        return true
                    elseif attr.mode == "directory" then
                        if search(full) then return true end
                    end
                end
            end
        end
        return false
    end
    return search(root)
end

require(not has_p8_files(ROOT), "Apple private key must not be committed")

-- Load and validate schema
local schema_path = ROOT .. "/plugin-source/mobile-shared/recognition-result.schema.json"
local schema_json = read_file(schema_path)
local schema, pos, err = json.decode(schema_json, 1, nil)
if err then error("JSON decode error in schema: " .. err) end

require(schema.properties and schema.properties.source and
        type(schema.properties.source.enum) == "table" and
        #schema.properties.source.enum == 2 and
        schema.properties.source.enum[1] == "microphone" and
        schema.properties.source.enum[2] == "webview",
        "recognition source schema")

print("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions")
