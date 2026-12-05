#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "b69807025ec080d3344c81792b9b821b59d680521125033b6bed0bf3fc591568", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "lua"}
-- tiktok-common.test.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

local tiktok = require('tiktok-common')

local function assert_equal(actual, expected, message)
    if actual ~= expected then
        error((message or 'assertion failed') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual), 2)
    end
end

local function assert_deep_equal(actual, expected, message)
    local function deep_eq(a, b)
        if type(a) ~= type(b) then return false end
        if type(a) ~= 'table' then return a == b end
        for k, v in pairs(a) do
            if not deep_eq(v, b[k]) then return false end
        end
        for k, v in pairs(b) do
            if a[k] == nil then return false end
        end
        return true
    end
    if not deep_eq(actual, expected) then
        error((message or 'deep assertion failed'), 2)
    end
end

local function assert_throws(fn, message)
    local ok = pcall(fn)
    if ok then
        error((message or 'expected function to throw'), 2)
    end
end

local function query_selector(html, selectors)
    local hrefs = {}
    for href in html:gmatch('href="([^"]*)"') do
        table.insert(hrefs, href)
    end
    for _, selector in ipairs(selectors) do
        local exact = selector:match('^a%[href="(.*)"%]$')
        if exact then
            for _, href in ipairs(hrefs) do
                if href == exact then
                    return href
                end
            end
        else
            local prefix = selector:match('^a%[href%^="(.*)"%]$')
            if prefix then
                for _, href in ipairs(hrefs) do
                    if href:sub(1, #prefix) == prefix then
                        return href
                    end
                end
            end
        end
    end
    return nil
end

local function main()
    assert_equal(tiktok.normalizeUsername('@example_creator'), 'example_creator')
    assert_equal(tiktok.normalizeUsername(' example_creator '), 'example_creator')
    assert_throws(function() tiktok.normalizeUsername('example_creator;id') end)
    assert_deep_equal(tiktok.liveHrefSelectors('example_creator'), {
        'a[href="/@example_creator/live"]',
        'a[href^="/@example_creator/live?"]'
    })
    assert_equal(tiktok.loadState({
        TIKTOK_TEST_LOAD_PER_CPU = '2',
        TIKTOK_MAX_LOAD_PER_CPU = '1.5'
    }).overloaded, true)
    assert_equal(tiktok.isAllowedStreamUrl('https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x'), true)
    assert_equal(tiktok.isAllowedStreamUrl('https://attacker.example/path/tiktokcdn/video.flv'), false)
    assert_equal(tiktok.isAllowedStreamUrl('http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv'), false)
    local allowedUrl = 'https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x'
    assert_equal(tiktok.isSuccessfulStreamResponse(200, allowedUrl), true)
    assert_equal(tiktok.isSuccessfulStreamResponse(206, allowedUrl), true)
    assert_equal(tiktok.isSuccessfulStreamResponse(404, allowedUrl), false)
    assert_equal(tiktok.normalizeExtractorResult(
        { success = 'false', status = 'offline' },
        'streamlink',
        'example_creator'
    ).status, 'technical_error')
    assert_equal(tiktok.normalizeExtractorResult(
        { success = true, status = 'live' },
        'streamlink',
        'example_creator'
    ).status, 'technical_error')
    local offlineResult = tiktok.normalizeExtractorResult(
        { success = false, status = 'offline', url = allowedUrl },
        'streamlink',
        'example_creator'
    )
    assert_equal(offlineResult.status, 'offline')
    assert_equal(offlineResult.url, nil)
    assert_equal(tiktok.normalizeExtractorResult(
        { success = true, status = 'live', url = allowedUrl },
        'streamlink',
        'example_creator'
    ).status, 'live')
    assert_equal(tiktok.classifyFinalFailure({
        { status = 'offline' },
        { status = 'dependency_missing' }
    }), 'offline')
    assert_equal(tiktok.exitCodeForResult({ success = false, status = 'restricted' }), 1)
    assert_equal(tiktok.exitCodeForResult({ success = false, status = 'technical_error' }), 2)
    assert_equal(tiktok.classifyDirectLiveState({
        username = 'example_creator',
        currentPath = '/@example_creator/live',
        title = 'Example (@example_creator) is LIVE - TikTok LIVE',
        bodyText = 'Dieses LIVE enthält Themen, die unangenehm sein könnten.',
        successfulStreamResponse = false
    }).status, 'restricted')
    assert_equal(tiktok.classifyDirectLiveState({
        username = 'example_creator',
        currentPath = '/@example_creator/live',
        title = 'Example (@example_creator) is LIVE - TikTok LIVE',
        bodyText = 'LIVE has ended',
        successfulStreamResponse = false
    }).status, 'offline')
    assert_equal(tiktok.classifyDirectLiveState({
        username = 'example_creator',
        currentPath = '/@example_creator/live',
        title = 'Example (@example_creator) is LIVE - TikTok LIVE',
        bodyText = 'Suggested LIVE creators',
        successfulStreamResponse = true
    }).status, 'live')

    local html = [[
        <aside><a href="/@other_creator/live"><span>LIVE</span></a></aside>
        <main><header><h1>example_creator</h1></header></main>
    ]]
    local selectors = tiktok.liveHrefSelectors('example_creator')
    local ownLiveLink = query_selector(html, selectors)
    assert_equal(ownLiveLink, nil, 'sidebar LIVE for another account must not match')
end

local ok, err = pcall(main)
if not ok then
    io.stderr:write(tostring(err) .. '\n')
    os.exit(1)
end
