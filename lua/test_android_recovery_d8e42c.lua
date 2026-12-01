#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "e416e19920c21b2ed4121cf73044142b2e8a916524c4f6eec3f744209a4f547a", "source_sha256": "d8e42c38897dd1b82f3759021d6707e4d890c7d1abd26c0c3746aa542a38641d", "target_language": "lua"}
-- test_android_recovery.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_android_recovery.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require('fs')
local path = require('path')
local vm = require('vm')

-- Mock Node.js modules and functions used in the original JavaScript code
local node_test = { test = function(name, fn) fn() end }
local assert = { equal = function(a, b) if a ~= b then error("Assertion failed") end end, ok = function(a) if not a then error("Assertion failed") end end, deepEqual = function(a, b) if a ~= b then error("Assertion failed") end end }
local node_vm = { runInNewContext = function(code, context) load(code, nil, 't', context)() end }
local node_fs = { readFileSync = function(file, encoding) local f = io.open(file, "rb"); local content = f:read("*all"); f:close(); return content end }
local node_path = { resolve = function(...) return table.concat({...}, "/") end, join = function(...) return table.concat({...}, "/") end }

-- Simulate __dirname as current directory
local __dirname = "."

-- Setup function equivalent to JS setup()
local function setup(ios)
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
        location = { origin = 'https://www.tiktok.com', pathname = '/@creator/live' },
        crypto = { randomUUID = function()
            seq = seq + 1
            return string.format("11111111-1111-1111-1111-%012d", seq)
        end },
        Date = { now = function() return now end },
        document = {
            scripts = {},
            body = { innerText = '' },
            querySelectorAll = function(s)
                if s == 'video' then return { video } else return {} end
            end,
            querySelector = function() return nil end
        },
        tlcBridge = {
            postMessage = function(s)
                table.insert(events, s)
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
            local id = seq
            timers[id] = { f = f, at = now + ms }
            return id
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

    -- Load script file (simulate reading android_recovery.js)
    local scriptPath = node_path.join(node_path.resolve(__dirname, '../../mobile/android/app/src/main/res/raw'), 'android_recovery.js')
    local scriptContent = node_fs.readFileSync(scriptPath, 'utf8')
    node_vm.runInNewContext(scriptContent, root)

    -- Return mock object with methods similar to JS version
    return {
        dispatch = function(data)
            local eventSource = setmetatable({}, { __index = root })
            listeners.message({
                source = eventSource,
                origin = root.location.origin,
                data = { source = "tiktok-live-companion", type = data.type, payload = data.payload or {} }
            })
        end,
        root = root,
        video = video,
        events = events,
        timers = timers,
        get_plays = function() return plays end,
        tick = function(ms)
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
        end,
        api = root.TLC_MOBILE_RECOVERY
    }
end

-- Test cases translated from JavaScript to Lua
node_test.test('player recovery waits configured interval once and never touches navigation', function()
    local s = setup()
    s.api.command('set-auto-reconnect', { enabled = true, delaySeconds = 3 })
    s.api.recover('stalled')
    assert.equal(#s.timers, 1)
    s.tick(2999)
    assert.equal(s.get_plays(), 0)
    s.tick(1)
    assert.equal(s.get_plays(), 1)
    assert.equal(s.root.location.pathname, '/@creator/live')
end)

node_test.test('user pause and VLC cancel pending recovery', function()
    for _, cmd in ipairs({ 'pause', 'set-vlc-active' }) do
        local s = setup()
        s.api.command('set-auto-reconnect', { enabled = true })
        s.api.recover('stalled')
        s.api.command(cmd, { active = true })
        s.tick(4000)
        assert.equal(s.get_plays(), 0)
    end
end)

node_test.test('media progress cancels attempt without replacing media', function()
    local s = setup()
    s.api.command('set-auto-reconnect', { enabled = true })
    s.api.recover('waiting')
    s.video.currentTime = 2
    s.tick(3000)
    assert.equal(s.get_plays(), 0)
end)

node_test.test('caption websocket activity expires independently from menu', function()
    local s = setup()
    s.dispatch({ type = "caption", caption = { contents = { { lang = "de", text = "test" } } } })
    local lastEvent = nil
    for i = #s.events, 1, -1 do
        if s.events[i].type == "caption-state" then
            lastEvent = s.events[i]
            break
        end
    end
    assert.equal(lastEvent.payload.websocket, true)
    s.tick(16000)
    local e = nil
    for i = #s.events, 1, -1 do
        if s.events[i].type == 'caption-state' then
            e = s.events[i]
            break
        end
    end
    assert.equal(e.payload.websocket, false)
    assert.equal(e.payload.activityTtlMs, 15000)
end)

node_test.test('Android uses byte-identical browser controller and protocol parser', function()
    for _, files in ipairs({ { 'hook_recovery.js', 'hook-recovery.js' }, { 'recovery_hook.js', 'hook.js' }, { 'proto_main.js', 'proto-main.js' } }) do
        local mobileFile = node_path.join(node_path.resolve(__dirname, '../../mobile/android/app/src/main/res/raw'), files[1])
        local browserFile = node_path.resolve(__dirname, '../browser-extension', files[2])
        assert.deepEqual(node_fs.readFileSync(mobileFile), node_fs.readFileSync(browserFile))
    end
end)

node_test.test('iOS WebKit bridge receives correlated recovery observations', function()
    local s = setup(true)
    s.tick(1000)
    local e = nil
    for _, x in ipairs(s.events) do
        if x.type == 'player-observation' then
            e = x
            break
        end
    end
    assert.ok(e)
    assert.equal(e.payload.frameKind, 'top')
    assert.match(e.payload.documentId, "^[%x-]+$")
    s.dispatch({ type = 'caption', caption = { text = 'ios-caption' } })
    local lastCaption = nil
    for i = #s.events, 1, -1 do
        if s.events[i].type == 'caption' then
            lastCaption = s.events[i]
            break
        end
    end
    assert.equal(lastCaption.payload.text, 'ios-caption')
end)

node_test.test('iOS and Android inject identical recovery implementations', function()
    local ios = node_path.resolve(__dirname, '../../mobile/ios/Resources')
    for _, pair in ipairs({
        { 'android_recovery.js', 'mobile-recovery.js' },
        { 'hook_recovery.js', 'hook-recovery.js' },
        { 'recovery_hook.js', 'recovery-hook.js' },
        { 'export_privacy.js', 'export-privacy.js' },
        { 'proto_main.js', 'proto-main.js' },
        { 'content_core.js', 'content-core.js' }
    }) do
        local a = pair[1]
        local b = pair[2]
        local rawA = node_path.join(node_path.resolve(__dirname, '../../mobile/android/app/src/main/res/raw'), a)
        local iosB = node_path.join(ios, b)
        assert.deepEqual(node_fs.readFileSync(rawA), node_fs.readFileSync(iosB))
    end
end)

node_test.test('Connection off stops Companion chat delivery, on resumes without touching player', function()
    for _, ios in ipairs({ false, true }) do
        local s = setup(ios)
        s.api.command('set-connection', { enabled = false })
        s.dispatch({ type = 'chat-message', chatMessage = { content = 'hidden from Companion' } })
        local chatCount = 0
        for _, e in ipairs(s.events) do
            if e.type == 'chat' then
                chatCount = chatCount + 1
            end
        end
        assert.equal(chatCount, 0)
        s.api.command('set-connection', { enabled = true })
        s.dispatch({ type = 'chat-message', chatMessage = { content = 'visible' } })
        chatCount = 0
        for _, e in ipairs(s.events) do
            if e.type == 'chat' then
                chatCount = chatCount + 1
            end
        end
        assert.equal(chatCount, 1)
        assert.equal(s.get_plays(), 0)
    end
end)
