#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "d03b332c18c3ce1ae69d86c632e747e6bb3b10b458903e797f665dbb8771b238", "source_sha256": "e190771731206d75eebd1a9213900e407b752909dabcfb13d38b115d7710d8e1", "target_language": "lua"}
-- test_mobile_projects.py — portiert nach lua
-- Quelle: python, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_projects.py
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local ROOT = (...):gsub("[^/\\]+[/\\][^/\\]+[/\\]([^/\\]+)[/\\].*$", "%1")
local IOS = ROOT .. "/mobile/ios"
local ANDROID = ROOT .. "/mobile/android"
local SHARED = ROOT .. "/plugin-source/mobile-shared/webview-bridge.js"

-- Helper function to check conditions and throw errors
local function requireCondition(condition, message)
    if not condition then
        error(message, 2)
    end
end

-- Read file content as string
local function readFile(path)
    local file = io.open(path, "r")
    if not file then return nil end
    local content = file:read("*a")
    file:close()
    return content
end

-- Read file content as binary
local function readBinaryFile(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local content = file:read("*a")
    file:close()
    return content
end

-- Check if directory exists
local function dirExists(path)
    local attr = io.popen("ls -ld " .. path):read("*l")
    return attr and attr:match("^d") ~= nil
end

-- Simple glob implementation for *.aar files
local function globAarFiles(dir)
    local files = {}
    local pipe = io.popen("find " .. dir .. " -name '*.aar'")
    for filename in pipe:lines() do
        table.insert(files, filename)
    end
    pipe:close()
    return files
end

-- Simple rglob implementation for *.p8 files
local function rglobP8Files(dir)
    local files = {}
    local pipe = io.popen("find " .. dir .. " -name '*.p8'")
    for filename in pipe:lines() do
        table.insert(files, filename)
    end
    pipe:close()
    return files
end

-- Load JSON from file
local function loadJson(path)
    local content = readFile(path)
    if not content then return nil end
    
    -- Basic JSON parsing (very simplified)
    local func, err = load("return " .. content)
    if not func then
        error("Failed to parse JSON: " .. err)
    end
    return func()
end

-- Load plist-like structure from Info.plist (simplified)
local function loadPlist(path)
    local content = readFile(path)
    if not content then return nil end
    
    -- Very basic parser that extracts CFBundleShortVersionString value
    local version = content:match("<key>CFBundleShortVersionString</key>%s*<string>([^<]+)</string>")
    return {
        CFBundleShortVersionString = version
    }
end

-- Android checks
if dirExists(ANDROID) then
    local manifestPath = ANDROID .. "/app/src/main/AndroidManifest.xml"
    local gradlePath = ANDROID .. "/app/build.gradle.kts"
    local webviewPath = ANDROID .. "/app/src/main/java/app/tiktoklivecompanion/CompanionWebView.kt"
    local bridgePath = ANDROID .. "/app/src/main/res/raw/webview-bridge.js"
    local aarDir = ANDROID .. "/app/libs"
    
    local manifest = readFile(manifestPath)
    local gradle = readFile(gradlePath)
    local android_webview = readFile(webviewPath)
    
    requireCondition(
        gradle:find('minSdk = 21') and gradle:find('versionName = "0.8.2"'),
        "Android version contract"
    )
    
    requireCondition(
        manifest:find('usesCleartextTraffic="false"'),
        "Android cleartext must be disabled"
    )
    
    requireCondition(
        not android_webview:find("addJavascriptInterface"),
        "insecure Android JavaScript interface"
    )
    
    requireCondition(
        android_webview:find("addWebMessageListener") and android_webview:find("ALLOWED_ORIGIN"),
        "origin-restricted Android bridge"
    )
    
    local aarFiles = globAarFiles(aarDir)
    requireCondition(
        #aarFiles == 0,
        "ShazamKit AAR must not be committed"
    )
    
    local sharedBytes = readBinaryFile(SHARED)
    local bridgeBytes = readBinaryFile(bridgePath)
    requireCondition(
        sharedBytes == bridgeBytes,
        "Android bridge copy drift"
    )
end

-- iOS checks
if dirExists(IOS) then
    local webviewPath = IOS .. "/TikTokLiveCompanion/CompanionWebView.swift"
    local pbxPath = IOS .. "/TikTokLiveCompanion.xcodeproj/project.pbxproj"
    local infoPath = IOS .. "/TikTokLiveCompanion/Info.plist"
    local resourcePath = IOS .. "/Resources/webview-bridge.js"
    
    local ios_webview = readFile(webviewPath)
    local pbx = readFile(pbxPath)
    
    requireCondition(
        ios_webview:find("forMainFrameOnly: false") and ios_webview:find('securityOrigin.host == "www.tiktok.com"'),
        "origin-restricted iOS subframe bridge"
    )
    
    requireCondition(
        pbx:find("MARKETING_VERSION = 0.8.2") and pbx:find("IPHONEOS_DEPLOYMENT_TARGET = 15.0"),
        "iOS version contract"
    )
    
    local hasSources = true
    local sources = {
        "StreamNameNormalizer.swift in Sources",
        "StreamNameNormalizerTests.swift in Sources", 
        "MobileUIStructureTests.swift in Sources"
    }
    
    for _, source in ipairs(sources) do
        if not pbx:find(source, 1, true) then
            hasSources = false
            break
        end
    end
    
    requireCondition(
        hasSources,
        "iOS source and XCTest membership"
    )
    
    local sharedBytes = readBinaryFile(SHARED)
    local resourceBytes = readBinaryFile(resourcePath)
    requireCondition(
        sharedBytes == resourceBytes,
        "iOS bridge copy drift"
    )
    
    local info = loadPlist(infoPath)
    requireCondition(
        info and info.CFBundleShortVersionString == "0.8.2",
        "iOS plist version"
    )
end

-- Check for p8 files
local p8Files = rglobP8Files(ROOT)
requireCondition(
    #p8Files == 0,
    "Apple private key must not be committed"
)

-- Schema validation
local schemaPath = ROOT .. "/plugin-source/mobile-shared/recognition-result.schema.json"
local schema = loadJson(schemaPath)
requireCondition(
    schema and 
    schema.properties and 
    schema.properties.source and 
    schema.properties.source.enum and
    #schema.properties.source.enum == 2 and
    schema.properties.source.enum[1] == "microphone" and
    schema.properties.source.enum[2] == "webview",
    "recognition source schema"
)

print("PASS: available mobile platform versions, bridge boundaries, policies, schema, source sync and secret exclusions")
