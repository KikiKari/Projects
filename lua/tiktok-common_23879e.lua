#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "c8dccc7f53cb57a24693243b8ecc8eccaf9aa4fa4564e4d5c6ab9aa48ad6d9fd", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "lua"}
-- tiktok-common.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- Shared TikTok LIVE safety contract: handle normalization, per-CPU load
-- preflight, exact account LIVE selectors, strict HTTPS TikTok-CDN FLV
-- validation, and normalized extractor statuses.

local os = require('os')
local math = math
local string = string
local table = table
local type = type
local pairs = pairs
local ipairs = ipairs
local setmetatable = setmetatable
local tostring = tostring
local tonumber = tonumber
local assert = assert
local error = error
local rawequal = rawequal
local rawget = rawget
local rawlen = rawlen
local pcall = pcall
local load = load
local io = io
local debug = debug

local DEFAULT_MAX_LOAD_PER_CPU = 1.5
local USERNAME_PATTERN = "^[@]?[A-Za-z0-9._]{1,24}$"
local FAILURE_STATUSES = {
    offline = true,
    restricted = true,
    overloaded = true,
    dependency_missing = true,
    technical_error = true
}

local function normalizeUsername(raw)
    local username = tostring(raw or "")
    username = username:gsub("^%s*(.-)%s*$", "%1") -- trim
    username = username:gsub("^@+", "") -- remove leading @
    if not username:match(USERNAME_PATTERN) then
        error("Invalid TikTok username; expected 1-24 letters, digits, dots, or underscores")
    end
    return username
end

local function loadState(env)
    env = env or _G
    local cpuCount = math.max(1, os.cpu_count and os.cpu_count() or 1)
    local observed
    if env.TIKTOK_TEST_LOAD_PER_CPU == nil then
        local loadavg = os.loadavg and os.loadavg() or {0}
        observed = loadavg[1] / cpuCount
    else
        observed = tonumber(env.TIKTOK_TEST_LOAD_PER_CPU)
    end
    local maximum
    if env.TIKTOK_MAX_LOAD_PER_CPU == nil then
        maximum = DEFAULT_MAX_LOAD_PER_CPU
    else
        maximum = tonumber(env.TIKTOK_MAX_LOAD_PER_CPU)
    end
    if type(observed) ~= "number" or type(maximum) ~= "number" or maximum <= 0 then
        error("Invalid TikTok load configuration")
    end
    return {
        overloaded = observed > maximum,
        loadPerCpu = observed,
        maximum = maximum
    }
end

local function enforceLoadLimit(method)
    local state = loadState()
    if not state.overloaded then
        return state
    end
    local msg = string.format("%s\n", require('cjson').encode({
        status = "overloaded",
        method = method,
        loadPerCpu = tonumber(string.format("%.3f", state.loadPerCpu)),
        maximum = state.maximum,
        message = "Host is overloaded; retry on another node or later"
    }))
    io.stderr:write(msg)
    os.exit(75)
end

local function liveHrefSelectors(username)
    local href = "/@" .. username .. "/live"
    return { string.format('a[href="%s"]', href), string.format('a[href^="%s?"]', href) }
end

local function isAllowedStreamUrl(value)
    local ok, url = pcall(function()
        local s = tostring(value)
        local protocol, host, path = s:match("^([a-zA-Z][a-zA-Z0-9+.-]*)://([^/]*)(.*)$")
        if not protocol or not host or not path then return nil end
        local hostname = host:lower()
        local pathLower = path:lower()
        return {
            protocol = protocol:lower(),
            hostname = hostname,
            pathname = path,
            pathLower = pathLower
        }
    end)
    if not ok or not url then return false end
    local hostname = url.hostname
    local pathLower = url.pathLower
    return url.protocol == "https" and
           pathLower:find("%.flv") and
           (hostname:match("^%.?tiktokcdn%-?[a-z0-9%-]*%.com$") ~= nil)
end

local function isSuccessfulStreamResponse(status, value)
    if type(status) ~= "number" then return false end
    if status < 200 or status >= 300 then return false end
    return isAllowedStreamUrl(value)
end

local QUALITY_URL_PATTERN = "_(uhd_60|hd_60|origin|hd|sd|ld|ao)%.%(flv|m3u8)"

local function qualityKeyFromUrl(value)
    local ok, url = pcall(function()
        local s = tostring(value)
        local protocol, host, path = s:match("^([a-zA-Z][a-zA-Z0-9+.-]*)://([^/]*)(.*)$")
        if not protocol or not host or not path then return nil end
        return { pathname = path }
    end)
    if not ok or not url then return nil end
    local match = url.pathname:lower():match(QUALITY_URL_PATTERN)
    return match and match[1] or nil
end

local function normalizeExtractorResult(value, method, username)
    local technicalError = {
        success = false,
        status = "technical_error",
        method = method,
        username = username,
        message = "invalid extractor result"
    }
    if not value or type(value) ~= "table" or type(value[1]) == "number" then
        return technicalError
    end
    if value.success == true then
        if value.status ~= "live" or not isAllowedStreamUrl(value.url) then
            return technicalError
        end
        local res = {}
        for k, v in pairs(value) do res[k] = v end
        res.success = true
        res.status = "live"
        return res
    end
    if value.success ~= false then
        return technicalError
    end
    local result = {}
    for k, v in pairs(value) do result[k] = v end
    result.success = false
    result.status = FAILURE_STATUSES[value.status] and value.status or "technical_error"
    result.method = type(value.method) == "string" and value.method or method
    result.username = type(value.username) == "string" and value.username or username
    result.url = nil
    result.streams = nil
    result.allUrls = nil
    return result
end

local function classifyFinalFailure(results)
    local statuses = {}
    for _, result in ipairs(results) do
        if result and result.status and FAILURE_STATUSES[result.status] then
            statuses[result.status] = true
        end
    end
    if statuses.overloaded then return "overloaded" end
    if statuses.restricted then return "restricted" end
    if statuses.technical_error then return "technical_error" end
    if statuses.offline then return "offline" end
    if statuses.dependency_missing then return "dependency_missing" end
    return "technical_error"
end

local function exitCodeForResult(result)
    if result and result.success == true and result.status == "live" then
        return 0
    end
    if result and result.status == "overloaded" then
        return 75
    end
    if result and (result.status == "offline" or result.status == "restricted") then
        return 1
    end
    return 2
end

local function classifyDirectLiveState(args)
    local username = args.username
    local currentPath = args.currentPath
    local title = args.title or ""
    local bodyText = args.bodyText or ""
    local successfulStreamResponse = args.successfulStreamResponse

    local expectedPath = "/@" .. username .. "/live"
    if currentPath ~= expectedPath then
        return { status = "offline", reason = "target live page redirected" }
    end
    if successfulStreamResponse then
        return { status = "live", reason = "successful TikTok CDN stream response" }
    end

    local normalizedBody = string.gsub(string.gsub(bodyText, "%s+", " "), "^%s*(.-)%s*$", "%1"):lower()
    local normalizedTitle = string.gsub(title, "^%s*(.-)%s*$", "%1"):lower()
    local accountLiveTitle = normalizedTitle:find(string.format("@%s%s", username:lower(), "%s.*is live")) ~= nil
    local endedMarkers = {
        "live has ended",
        "das live ist beendet",
        "live wurde beendet",
        "dieses live ist beendet",
        "stream has ended"
    }
    for _, marker in ipairs(endedMarkers) do
        if normalizedBody:find(marker) then
            return { status = "offline", reason = "target live page reports ended stream" }
        end
    end

    local restrictionMarkers = {
        "dieses live enthält themen, die von einigen als unangenehm empfunden werden könnten",
        "melde dich an, um das beste aus deiner tiktok-erfahrung herauszuholen",
        "bei tiktok anmelden",
        "melde dich an für das volle live-erlebnis",
        "melde dich an für das vollständige erlebnis",
        "this live may contain content that could be uncomfortable",
        "log in to tiktok",
        "log in for the full live experience",
        "mature content",
        "age-restricted",
        "viewer discretion"
    }

    if accountLiveTitle then
        for _, marker in ipairs(restrictionMarkers) do
            if normalizedBody:find(marker) then
                return { status = "restricted", reason = "target live page requires authentication" }
            end
        end
        return {
            status = "restricted",
            reason = "target is live but no accessible media response was available"
        }
    end

    return { status = "offline", reason = "no account-specific live signal" }
end

local function forcedOffline(method, username)
    if os.getenv("TIKTOK_TEST_OFFLINE") ~= "1" then
        return false
    end
    local msg = string.format("%s\n", require('cjson').encode({
        success = false,
        status = "offline",
        method = method,
        username = username,
        message = "forced offline test mode"
    }))
    io.stderr:write(msg)
    return true
end

return {
    classifyDirectLiveState = classifyDirectLiveState,
    classifyFinalFailure = classifyFinalFailure,
    enforceLoadLimit = enforceLoadLimit,
    exitCodeForResult = exitCodeForResult,
    forcedOffline = forcedOffline,
    isAllowedStreamUrl = isAllowedStreamUrl,
    isSuccessfulStreamResponse = isSuccessfulStreamResponse,
    liveHrefSelectors = liveHrefSelectors,
    loadState = loadState,
    normalizeExtractorResult = normalizeExtractorResult,
    normalizeUsername = normalizeUsername,
    qualityKeyFromUrl = qualityKeyFromUrl
}
