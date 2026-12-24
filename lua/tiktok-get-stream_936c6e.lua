#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "d6d5cfe83ab78e68b3e191265d8fcabd1750db576d701040f30931e9bb056b59", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "lua"}
-- tiktok-get-stream.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
-- Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

local json = require("cjson")
local playwright = require("playwright")
local common = require("tiktok-common")

local function now()
    return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function json_encode(value)
    return json.encode(value)
end

local username
local ok, result = pcall(common.normalizeUsername, arg[1])
if not ok then
    io.stderr:write("Usage: lua tiktok-get-stream.lua <username>\n")
    io.stderr:write(tostring(result) .. "\n")
    os.exit(64)
end
username = result

common.enforceLoadLimit("playwright_network_basic")

local jsonOutput = false
for i = 1, #arg do
    if arg[i] == "--json" then
        jsonOutput = true
        break
    end
end

if common.forcedOffline("playwright_network_basic", username) then
    os.exit(1)
end

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function executable_exists(path)
    local a, _, code = os.execute("test -x " .. shell_quote(path))
    return a == true or a == 0 or code == 0
end

local function get_stream_url(user)
    local chromium = playwright.chromium
    local executablePath = chromium.executablePath()
    if not executable_exists(executablePath) then
        io.stderr:write(json_encode({
            error = true,
            status = "dependency_missing",
            method = "playwright_network_basic",
            message = "Playwright Chromium unavailable: executable not found or not executable",
            timestamp = now()
        }) .. "\n")
        return 2
    end

    local browser
    local exitCode = 2

    local ok, err = pcall(function()
        browser = chromium.launch({ headless = true })
        local context = browser.newContext({
            userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
        })
        local page = context.newPage()

        local flvUrls = {}
        local maxCollectedUrls = 100

        -- Monitor network traffic for FLV streams.
        page:on("response", function(response)
            local url = response:url()
            local status = response:status()
            if #flvUrls < maxCollectedUrls
                and common.isSuccessfulStreamResponse(status, url) then
                flvUrls[#flvUrls + 1] = {
                    url = url,
                    status = status,
                    timestamp = now()
                }
            end
        end)

        -- Navigate to the live page.
        page["goto"](page, "https://www.tiktok.com/@" .. user .. "/live", {
            waitUntil = "load",
            timeout = 60000
        })

        -- Wait for potential DSGVO/consent dialogs.
        page:waitForTimeout(3000)

        -- Accept cookies if present.
        local acceptButton = page["$"](page, 'button[data-e2e="cookie-banner-accept"]')
        if acceptButton then
            acceptButton:click()
            page:waitForTimeout(1000)
        end

        -- Wait for the stream to load (typically 5–10 seconds).
        page:waitForTimeout(8000)

        -- Try to trigger video playback if needed.
        local video = page["$"](page, "video")
        if video then
            pcall(function()
                video:evaluate("v => v.play()")
            end)
            page:waitForTimeout(3000)
        end

        if #flvUrls > 0 then
            -- Deduplicate URLs, retaining the last observed response for each URL.
            local uniqueByUrl = {}
            local urlOrder = {}
            for _, item in ipairs(flvUrls) do
                if uniqueByUrl[item.url] == nil then
                    urlOrder[#urlOrder + 1] = item.url
                end
                uniqueByUrl[item.url] = item
            end

            local uniqueUrls = {}
            for _, url in ipairs(urlOrder) do
                uniqueUrls[#uniqueUrls + 1] = uniqueByUrl[url]
            end

            local function get_quality(url)
                local digits = url:match("(%d+)p")
                return digits and tonumber(digits) or 0
            end

            for i = 1, #uniqueUrls do
                uniqueUrls[i]._order = i
            end
            table.sort(uniqueUrls, function(a, b)
                local qa = get_quality(a.url)
                local qb = get_quality(b.url)
                if qa == qb then
                    return a._order < b._order
                end
                return qa > qb
            end)

            local streams = {}
            for i = 1, math.min(10, #uniqueUrls) do
                local item = uniqueUrls[i]
                streams[#streams + 1] = {
                    url = item.url,
                    status = item.status,
                    timestamp = item.timestamp,
                    quality = common.qualityKeyFromUrl(item.url)
                }
            end

            local result = {
                success = true,
                status = "live",
                method = "playwright",
                username = user,
                isLive = true,
                streamCount = #uniqueUrls,
                streams = streams,
                url = uniqueUrls[1].url,
                timestamp = now()
            }

            if jsonOutput then
                io.stdout:write(json_encode(result) .. "\n")
            else
                io.stdout:write(result.url .. "\n")
            end
            exitCode = 0
        else
            io.stderr:write(json_encode({
                success = false,
                status = "offline",
                method = "playwright",
                username = user,
                isLive = false,
                error = "No stream URLs found - user may not be live",
                timestamp = now()
            }) .. "\n")
            exitCode = 1
        end
    end)

    if not ok then
        io.stderr:write(json_encode({
            error = true,
            status = "technical_error",
            method = "playwright",
            message = tostring(err),
            timestamp = now()
        }) .. "\n")
        exitCode = 2
    end

    if browser then
        local closeOk, closeErr = pcall(function()
            browser:close()
        end)
        if not closeOk and ok then
            io.stderr:write(json_encode({
                error = true,
                status = "technical_error",
                method = "playwright",
                message = tostring(closeErr),
                timestamp = now()
            }) .. "\n")
            exitCode = 2
        end
    end

    return exitCode
end

os.exit(get_stream_url(username))
