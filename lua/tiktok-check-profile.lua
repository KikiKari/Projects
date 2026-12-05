#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "9acac5c32f5f2633fefdb05a90cdb118131a4038bfa31a560ee5f24fb0d7fcce", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "lua"}
-- tiktok-check-profile.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- TikTok Live Status Checker
-- Prüft ausschließlich profilgebundene Live-Indikatoren.
-- Der allgemeine TikTok-Navigationspunkt "LIVE" ist kein Statussignal.
-- Unterstützt @handle-Normalisierung und optionalen Node-Lastschutz
-- via TIKTOK_MAX_LOAD_PER_CPU (Exit-Code 75 bei NODE_BUSY).

local rawUsername = arg[1]
if not rawUsername then
    io.stderr:write("Usage: lua tiktok-check-profile.lua <username>\n")
    os.exit(1)
end
local username = rawUsername:gsub("^@+", "")
if username == "" then
    io.stderr:write("Username must not be empty\n")
    os.exit(1)
end

local function shellEscape(s)
    return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function escapePattern(s)
    return s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
end

local function rejectBusyNode()
    local limitStr = os.getenv("TIKTOK_MAX_LOAD_PER_CPU")
    if not limitStr then return end
    local limit = tonumber(limitStr)
    if not limit or limit <= 0 then return end

    local cpuCount = 1
    local f = io.open("/proc/cpuinfo", "r")
    if f then
        local count = 0
        for line in f:lines() do
            if line:match("^processor%s*:") then
                count = count + 1
            end
        end
        f:close()
        if count > 0 then cpuCount = count end
    else
        local p = io.popen("nproc 2>/dev/null")
        if p then
            local n = p:read("*l")
            p:close()
            if n then
                local num = tonumber(n)
                if num and num > 0 then cpuCount = num end
            end
        end
    end

    local load = 0
    local lf = io.open("/proc/loadavg", "r")
    if lf then
        local line = lf:read("*l")
        lf:close()
        if line then
            local first = line:match("^(%S+)")
            if first then
                load = tonumber(first) or 0
            end
        end
    end

    local normalizedLoad = load / cpuCount
    if normalizedLoad > limit then
        io.stderr:write(string.format("NODE_BUSY normalizedLoad=%.2f limit=%s\n", normalizedLoad, limitStr))
        os.exit(75)
    end
end

rejectBusyNode()

local function jsonEscape(s)
    if not s then return "null" end
    s = s:gsub("\\", "\\\\")
    s = s:gsub("\"", "\\\"")
    s = s:gsub("\n", "\\n")
    s = s:gsub("\r", "\\r")
    s = s:gsub("\t", "\\t")
    s = s:gsub("\b", "\\b")
    s = s:gsub("\f", "\\f")
    s = s:gsub("[%z\1-\31]", function(c)
        return string.format("\\u%04x", c:byte())
    end)
    return "\"" .. s .. "\""
end

local function checkLiveStatus(username)
    local userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    local url = "https://www.tiktok.com/@" .. username
    local cmd = string.format("curl -s -L --compressed -A %s %s", shellEscape(userAgent), shellEscape(url))
    local p = io.popen(cmd)
    if not p then
        error("Failed to execute curl")
    end
    local html = p:read("*a")
    local ok = p:close()
    if not ok then
        error("curl failed")
    end

    -- Method 1: data-e2e="live-icon"
    local liveIconVisible = html:find('data-e2e="live-icon"', 1, true) ~= nil

    -- Method 2: LIVE text/badge (scoped to profile header/avatar)
    local liveBadgeVisible = false
    local lowerHtml = html:lower()
    if lowerHtml:find(">live<", 1, true) or lowerHtml:find(">live%s*<") then
        liveBadgeVisible = true
    end
    if html:find('data-e2e="live-badge"', 1, true) then
        liveBadgeVisible = true
    end

    -- Method 3: Roter Rahmen um Profilbild - nicht aus statischem HTML prüfbar
    local hasLiveBorder = false

    -- Method 4: Check für Live-Link oder Live-Button
    local escapedUser = escapePattern(username)
    local liveLinkPattern = 'href="[^"]*/@' .. escapedUser .. '/live"'
    local hasLiveLink = html:find(liveLinkPattern) ~= nil
    if not hasLiveLink then
        local relPattern = 'href="/@' .. username .. '/live"'
        hasLiveLink = html:find(relPattern, 1, true) ~= nil
    end

    -- Method 5: Check für pulsierenden roten Punkt (Live-Indikator)
    local liveIndicatorVisible = false
    if html:find('live-indicator', 1, true) or html:find('LiveBadge', 1, true) then
        liveIndicatorVisible = true
    end

    -- Zusätzliche Prüfung: JSON-Daten können isLive enthalten
    if not (liveIconVisible or liveBadgeVisible or hasLiveLink or liveIndicatorVisible) then
        if html:find('"isLive":true', 1, true) or html:find('"isLive": true', 1, true) then
            liveIconVisible = true
        end
        if html:find('"liveRoom"', 1, true) then
            liveIndicatorVisible = true
        end
    end

    local isLive = liveIconVisible or liveBadgeVisible or hasLiveBorder or hasLiveLink or liveIndicatorVisible

    local timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")

    local json = string.format([[
{
  "username": %s,
  "isLive": %s,
  "timestamp": %s,
  "indicators": {
    "liveIcon": %s,
    "liveBadge": %s,
    "liveBorder": %s,
    "liveLink": %s,
    "liveIndicator": %s
  }
}
]], jsonEscape(username), tostring(isLive), jsonEscape(timestamp),
    tostring(liveIconVisible), tostring(liveBadgeVisible), tostring(hasLiveBorder),
    tostring(hasLiveLink), tostring(liveIndicatorVisible))

    print(json)
    return isLive
end

local ok, result = pcall(checkLiveStatus, username)
if not ok then
    local err = result
    local timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
    local json = string.format([[
{
  "error": true,
  "message": %s,
  "timestamp": %s
}
]], jsonEscape(tostring(err)), jsonEscape(timestamp))
    io.stderr:write(json .. "\n")
    os.exit(1)
end

os.exit(result and 0 or 1)
