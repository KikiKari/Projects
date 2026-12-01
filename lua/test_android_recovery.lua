#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "68b343f5bcec40fb7d3f07c174506069799b43f96249e6d02d659c677c443b5b", "source_sha256": "540e6cfc6935d274b674e971c4a24b50d8fe060708c1717b6dbe4e08d1dbb398", "target_language": "lua"}
-- test_android_recovery.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_android_recovery.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_android_recovery.cjs
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_android_recovery.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_android_recovery.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require('fs')
local path = require('path')
local vm = require('vm')

-- Mocking node:test and node:assert/strict behavior using plain Lua
-- This is a simplified version for demonstration purposes
local test_cases = {}
local function test(name, fn)
    table.insert(test_cases, {name = name, fn = fn})
end

local function assert_equal(a, b, msg)
    if a ~= b then
        error(string.format("Assertion failed [%s]: expected %s, got %s", msg or "", tostring(b), tostring(a)))
    end
end

local function assert_ok(condition, msg)
    if not condition then
        error("Assertion failed: " .. (msg or ""))
    end
end

local function assert_match(str, pattern, msg)
    if not string.match(str, pattern) then
        error(string.format("Assertion failed [%s]: '%s' does not match pattern '%s'", msg or "", str, pattern))
    end
end

local function assert_deep_equal(a, b, msg)
    if type(a) ~= type(b) then
        error(string.format("Assertion failed [%s]: types differ", msg or ""))
    end
    if type(a) == "table" then
        for k, v in pairs(a) do
            if b[k] == nil or b[k] ~= v then
                error(string.format("Assertion failed [%s]: tables differ at key %s", msg or "", k))
            end
        end
        for k, v in pairs(b) do
            if a[k] == nil or a[k] ~= v then
                error(string.format("Assertion failed [%s]: tables differ at key %s", msg or "", k))
            end
        end
    elseif a ~= b then
        error(string.format("Assertion failed [%s]: expected %s, got %s", msg or "", tostring(b), tostring(a)))
    end
end

-- Setup function mimicking the JavaScript setup
local function setup(ios)
    ios = ios or false
    local now = 10000
    local plays = 0
    local seq = 0
    local timers = {}
    local intervals = {}
    local listeners = {}
    local events = {}

    local video = {
        clientWidth = 100,
        clientHeight = 100,
        currentTime = 1,
        paused = false,
        ended = false,
        readyState = 4,
        dataset = {},
        addEventListener = function(n, f)
            listeners[n] = f
        end,
        play = function()
            return coroutine.wrap(function()
                plays = plays + 1
            end)
        end,
        textTracks = {}
    }

    local root = {
        location = {
            origin = "https://www.tiktok.com",
            pathname = "/@creator/live"
        },
        crypto = {
            randomUUID = function()
                seq = seq + 1
                return string.format("11111111-1111-1111-1111-%012d", seq)
            end
        },
        Date = {
            now = function()
                return now
            end
        },
        document = {
            scripts = {},
            body = {
                innerText = ""
            },
            querySelectorAll = function(s)
                if s == "video" then
                    return {video}
                else
                    return {}
                end
            end,
            querySelector = function()
                return nil
            end
        },
        tlcBridge = {
            postMessage = function(s)
                table.insert(events, type(s) == "string" and JSON.parse(s) or s)
            end
        },
        addEventListener = function(n, f)
            listeners[n] = f
        end,
        postMessage = function(m)
            table.insert(events, m)
        end,
        setInterval = function(f)
            table.insert(intervals, f)
            return #intervals
        end,
        clearInterval = function() end,
        setTimeout = function(f, ms)
            seq = seq + 1
            timers[seq] = {f = f, at = now + ms}
            return seq
        end,
        clearTimeout = function(id)
            timers[id] = nil
        end
    }

    if ios then
        root.tlcBridge = nil
        root.webkit = {
            messageHandlers = {
                tlcBridge = {
                    postMessage = function(m)
                        table.insert(events, m)
                    end
                }
            }
        }
    end

    root.top = root

    -- Load script content
    local scriptPath = path.join(raw, "android_recovery.js")
    local scriptContent = fs.readFileSync(scriptPath, "utf8")
    vm.runInNewContext(scriptContent, root)

    local function dispatch(data)
        local sourceObj = vm.runInNewContext("globalThis", root)
        local fullData = {source = "tiktok-live-companion"}
        for k, v in pairs(data) do
            fullData[k] = v
        end
        listeners.message({
            source = sourceObj,
            origin = root.location.origin,
            data = fullData
        })
    end

    local function tick(ms)
        now = now + ms
        for _, f in ipairs(intervals) do
            f()
        end
        for id, t in pairs(timers) do
            if t.at <= now then
                timers[id] = nil
                t.f()
            end
        end
    end

    return {
        dispatch = dispatch,
        root = root,
        video = video,
        events = events,
        timers = timers,
        get_plays = function()
            return plays
        end,
        tick = tick,
        api = root.TLC_MOBILE_RECOVERY
    }
end

-- Test cases translated to Lua
test('player recovery waits configured interval once and never touches navigation', function()
    local s = setup()
    s.api.command('set-auto-reconnect', {enabled = true, delaySeconds = 3})
    s.api.recover('stalled')
    assert_equal(#s.timers, 1)
    s.tick(2999)
    assert_equal(s.get_plays(), 0)
    s.tick(1)
    assert_equal(s.get_plays(), 1)
    assert_equal(s.root.location.pathname, '/@creator/live')
end)

test('user pause and VLC cancel pending recovery', function()
    for _, cmd in ipairs({'pause', 'set-vlc-active'}) do
        local s = setup()
        s.api.command('set-auto-reconnect', {enabled = true})
        s.api.recover('stalled')
        s.api.command(cmd, {active = true})
        s.tick(4000)
        assert_equal(s.get_plays(), 0)
    end
end)

test('media progress cancels attempt without replacing media', function()
    local s = setup()
    s.api.command('set-auto-reconnect', {enabled = true})
    s.api.recover('waiting')
    s.video.currentTime = 2
    s.tick(3000)
    assert_equal(s.get_plays(), 0)
end)

test('caption websocket activity expires independently from menu', function()
    local s = setup()
    s.dispatch({type = "caption", caption = {contents = {{lang = "de", text = "test"}}}})
    local captionEvents = {}
    for _, e in ipairs(s.events) do
        if e.type == "caption-state" then
            table.insert(captionEvents, e)
        end
    end
    local lastEvent = captionEvents[#captionEvents]
    assert_equal(lastEvent.payload.websocket, true)
    s.tick(16000)
    local captionEventsAfter = {}
    for _, e in ipairs(s.events) do
        if e.type == 'caption-state' then
            table.insert(captionEventsAfter, e)
        end
    end
    local e = captionEventsAfter[#captionEventsAfter]
    assert_equal(e.payload.websocket, false)
    assert_equal(e.payload.activityTtlMs, 15000)
end)

test('Android uses byte-identical browser controller and protocol parser', function()
    for _, files in ipairs({
        {'hook_recovery.js', 'hook-recovery.js'},
        {'recovery_hook.js', 'hook.js'},
        {'proto_main.js', 'proto-main.js'}
    }) do
        local mobile, browser = files[1], files[2]
        local mobileContent = fs.readFileSync(path.join(raw, mobile))
        local browserContent = fs.readFileSync(path.resolve(__dirname, '../browser-extension', browser))
        assert_deep_equal(mobileContent, browserContent)
    end
end)

test('iOS WebKit bridge receives correlated recovery observations', function()
    local s = setup(true)
    s.tick(1000)
    local e
    for _, event in ipairs(s.events) do
        if event.type == 'player-observation' then
            e = event
            break
        end
    end
    assert_ok(e ~= nil)
    assert_equal(e.payload.frameKind, 'top')
    assert_match(e.payload.documentId, "^[%x-]+$") -- Simplified UUID check
    s.dispatch({type = 'caption', caption = {text = 'ios-caption'}})
    local captionEvents = {}
    for _, x in ipairs(s.events) do
        if x.type == 'caption' then
            table.insert(captionEvents, x)
        end
    end
    assert_equal(captionEvents[#captionEvents].payload.text, 'ios-caption')
end)

test('iOS and Android inject identical recovery implementations', function()
    local ios = path.resolve(__dirname, '../../mobile/ios/Resources')
    for _, pair in ipairs({
        {'android_recovery.js', 'mobile-recovery.js'},
        {'hook_recovery.js', 'hook-recovery.js'},
        {'recovery_hook.js', 'recovery-hook.js'},
        {'export_privacy.js', 'export-privacy.js'},
        {'proto_main.js', 'proto-main.js'},
        {'content_core.js', 'content-core.js'}
    }) do
        local a, b = pair[1], pair[2]
        local androidContent = fs.readFileSync(path.join(raw, a))
        local iosContent = fs.readFileSync(path.join(ios, b))
        assert_deep_equal(androidContent, iosContent)
    end
end)

test('Connection off stops Companion chat delivery, on resumes without touching player', function()
    for _, ios in ipairs({false, true}) do
        local s = setup(ios)
        s.api.command('set-connection', {enabled = false})
        s.dispatch({type = 'chat-message', chatMessage = {content = 'hidden from Companion'}})
        local chatCount = 0
        for _, e in ipairs(s.events) do
            if e.type == 'chat' then
                chatCount = chatCount + 1
            end
        end
        assert_equal(chatCount, 0)
        s.api.command('set-connection', {enabled = true})
        s.dispatch({type = 'chat-message', chatMessage = {content = 'visible'}})
        local chatCountVisible = 0
        for _, e in ipairs(s.events) do
            if e.type == 'chat' then
                chatCountVisible = chatCountVisible + 1
            end
        end
        assert_equal(chatCountVisible, 1)
        assert_equal(s.get_plays(), 0)
    end
end)

-- Run all tests
for _, tc in ipairs(test_cases) do
    print("Running test: " .. tc.name)
    tc.fn()
    print("Test passed: " .. tc.name)
end
