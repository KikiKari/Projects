#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "86c7e62cad92b508887fcbcf4c594237e22a959fbf23600a6d054eb1f5b39d0f", "source_sha256": "cc6f210f8a181b19e93d9b260f77bcef2f5b2311171a784e0f2f69519ebc55b7", "target_language": "lua"}
-- test_hook_recovery.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_hook_recovery.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

-- Mocking Node.js modules and functions
local test = {}
local assert_lib = {}

-- Simple test framework
local test_cases = {}

function test.test(name, fn)
    table.insert(test_cases, {name = name, fn = fn})
end

function assert_lib.equal(a, b)
    if a ~= b then
        error("Assertion failed: " .. tostring(a) .. " ~= " .. tostring(b))
    end
end

function assert_lib.ok(condition)
    if not condition then
        error("Assertion failed: condition is false")
    end
end

function assert_lib.throws(fn, expected_error)
    local status, err = pcall(fn)
    if status then
        error("Expected error but none was thrown")
    elseif expected_error and type(err) ~= "table" or err.message ~= expected_error then
        error("Expected error type " .. tostring(expected_error) .. " but got " .. tostring(err))
    end
end

-- Helper functions for the tests
local function map_values(t)
    local result = {}
    for _, v in pairs(t) do
        table.insert(result, v)
    end
    return result
end

local function filter_map(t, predicate)
    local result = {}
    for k, v in pairs(t) do
        if predicate(k, v) then
            result[k] = v
        end
    end
    return result
end

local function sort_by_at(t)
    local result = {}
    for _, v in pairs(t) do
        table.insert(result, v)
    end
    table.sort(result, function(a, b) return a.at < b.at end)
    return result
end

local function array_filter(t, predicate)
    local result = {}
    for _, v in ipairs(t) do
        if predicate(v) then
            table.insert(result, v)
        end
    end
    return result
end

local function array_sort(t, comparator)
    table.sort(t, comparator)
    return t
end

local function array_slice(t, start, finish)
    local result = {}
    for i = start, finish or #t do
        table.insert(result, t[i])
    end
    return result
end

local function array_push(t, item)
    table.insert(t, item)
    return #t
end

local function array_pop(t)
    return table.remove(t)
end

local function array_shift(t)
    return table.remove(t, 1)
end

local function array_unshift(t, item)
    table.insert(t, 1, item)
    return #t
end

local function array_concat(t1, t2)
    local result = {}
    for _, v in ipairs(t1) do
        table.insert(result, v)
    end
    for _, v in ipairs(t2) do
        table.insert(result, v)
    end
    return result
end

local function array_splice(t, start, delete_count, ...)
    local deleted = {}
    for i = start, start + delete_count - 1 do
        table.insert(deleted, table.remove(t, start))
    end
    for i = 1, select("#", ...) do
        table.insert(t, start + i - 1, select(i, ...))
    end
    return deleted
end

local function array_reverse(t)
    local result = {}
    for i = #t, 1, -1 do
        table.insert(result, t[i])
    end
    return result
end

local function array_join(t, separator)
    return table.concat(t, separator or ",")
end

local function array_includes(t, value)
    for _, v in ipairs(t) do
        if v == value then
            return true
        end
    end
    return false
end

local function array_find(t, predicate)
    for _, v in ipairs(t) do
        if predicate(v) then
            return v
        end
    end
    return nil
end

local function array_every(t, predicate)
    for _, v in ipairs(t) do
        if not predicate(v) then
            return false
        end
    end
    return true
end

local function array_some(t, predicate)
    for _, v in ipairs(t) do
        if predicate(v) then
            return true
        end
    end
    return false
end

local function array_reduce(t, reducer, initial_value)
    local accumulator = initial_value
    for _, v in ipairs(t) do
        accumulator = reducer(accumulator, v)
    end
    return accumulator
end

local function array_map(t, mapper)
    local result = {}
    for _, v in ipairs(t) do
        table.insert(result, mapper(v))
    end
    return result
end

local function array_for_each(t, callback)
    for i, v in ipairs(t) do
        callback(v, i, t)
    end
end

local function array_length(t)
    return #t
end

local function object_keys(t)
    local keys = {}
    for k in pairs(t) do
        table.insert(keys, k)
    end
    return keys
end

local function object_values(t)
    local values = {}
    for _, v in pairs(t) do
        table.insert(values, v)
    end
    return values
end

local function object_entries(t)
    local entries = {}
    for k, v in pairs(t) do
        table.insert(entries, {k, v})
    end
    return entries
end

local function object_assign(target, source)
    for k, v in pairs(source) do
        target[k] = v
    end
    return target
end

local function object_has_own_property(t, key)
    return t[key] ~= nil
end

-- Mock create function (simulating hook-recovery.js)
local function create(config)
    local controller = {
        now = config.now,
        uuid = config.uuid,
        identity = config.identity,
        emit = config.emit,
        later = config.later,
        cancel = config.cancel,
        connect = config.connect,
        checkStream = function(self)
            -- Simulate stream checking logic
        end,
        nativeConnected = function(self, supported)
            -- Simulate native connection
        end,
        configure = function(self, settings)
            -- Simulate configuration
        end,
        nativeDisconnected = function(self)
            -- Simulate disconnection
        end,
        stage = function(self, token, stage)
            -- Simulate staging
        end,
        connected = function(self, token)
            return true -- Simulate connection status
        end,
        dispose = function(self)
            -- Simulate disposal
        end,
        failed = function(self, token, reason)
            -- Simulate failure
        end
    }
    return controller
end

-- Harness function to set up test environment
local function harness()
    local now = 1000
    local serial = 0
    local identity = 'stream-a'
    local timers = {}
    local events = {}
    local sockets = {}

    local controller = create({
        now = function() return now end,
        uuid = function() serial = serial + 1 return tostring(serial) end,
        identity = function() return identity end,
        emit = function(e) table.insert(events, e) end,
        later = function(fn, ms)
            serial = serial + 1
            local id = serial
            timers[id] = {at = now + ms, fn = fn}
            return id
        end,
        cancel = function(id) timers[id] = nil end,
        connect = function(template, token)
            local s = {token = token, closed = false, close = function(self) self.closed = true end}
            table.insert(sockets, s)
            return s
        end
    })

    local function tick(ms)
        local target = now + ms
        while true do
            local next_timers = {}
            for id, timer in pairs(timers) do
                if timer.at <= target then
                    table.insert(next_timers, {id = id, timer = timer})
                end
            end
            if #next_timers == 0 then break end
            table.sort(next_timers, function(a, b) return a.timer.at < b.timer.at end)
            local next_timer = next_timers[1]
            now = next_timer.timer.at
            timers[next_timer.id] = nil
            next_timer.timer.fn()
        end
        now = target
    end

    return {
        controller = controller,
        tick = tick,
        events = events,
        sockets = sockets,
        timers = timers,
        stream = function(v)
            identity = v
            controller:checkStream()
        end,
        prime = function()
            controller:nativeConnected({supported = true})
            controller:configure({enabled = true, seconds = 3})
            controller:nativeDisconnected()
        end
    }
end

-- Test cases
test.test('hook default disabled and unverified protocol cannot create sockets', function()
    local h = harness()
    h.controller:nativeDisconnected()
    h.tick(60000)
    assert_lib.equal(#h.sockets, 0)
    h.controller:configure({enabled = true})
    h.tick(60000)
    assert_lib.equal(#h.sockets, 0)
    assert_lib.equal(h.events[#h.events].phase, 'unavailable')
end)

test.test('five synthetic hook failures recover without any media/navigation capability', function()
    local h = harness()
    h:prime()
    for i = 0, 4 do
        h.tick(2999)
        assert_lib.equal(#h.sockets, i)
        h.tick(1)
        local token = h.sockets[#h.sockets].token
        h.controller:stage(token, 'socket-open')
        h.tick(200)
        h.controller:stage(token, 'first-frame')
        h.tick(100)
        h.controller:stage(token, 'first-decoded-message')
        assert_lib.equal(h.controller:connected(token), true)
        assert_lib.equal(h.events[#h.events].disconnectToDecodedMs, 3300)
        h.controller:nativeConnected({supported = true})
        assert_lib.equal(h.sockets[#h.sockets].closed, true)
        h.controller:nativeDisconnected()
    end
end)

test.test('open alone times out after ten seconds, one socket, backoff capped at 30 seconds', function()
    local h = harness()
    h:prime()
    h.tick(3000)
    for i = 0, 5 do
        local s = h.sockets[#h.sockets]
        h.controller:stage(s.token, 'socket-open')
        h.tick(9999)
        assert_lib.equal(s.closed, false)
        h.tick(1)
        assert_lib.equal(s.closed, true)
        local delay = h.events[#h.events].effectiveDelayMs
        assert_lib.ok(delay <= 30000)
        h.tick(delay)
        local open_sockets = array_filter(h.sockets, function(socket) return not socket.closed end)
        assert_lib.equal(#open_sockets, 1)
    end
end)

test.test('native takeover cancels deadline and ignores stale socket callbacks', function()
    local h = harness()
    h:prime()
    h.tick(3000)
    local token = h.sockets[1].token
    h.controller:nativeConnected({supported = true})
    assert_lib.equal(h.controller:connected(token), false)
    h.controller:failed(token, 'socket-close')
    h.tick(60000)
    assert_lib.equal(#h.sockets, 1)
    assert_lib.equal(h.events[#h.events].phase, 'native')
end)

test.test('stream switch discards template and cancels scheduled attempt', function()
    local h = harness()
    h:prime()
    h:stream('stream-b')
    h.tick(60000)
    assert_lib.equal(#h.sockets, 0)
    h.controller:nativeDisconnected()
    assert_lib.equal(h.events[#h.events].phase, 'unavailable')
end)

test.test('disable closes owned socket and policy rejection forbids retries', function()
    local h = harness()
    h:prime()
    h.tick(3000)
    h.controller:configure({enabled = false})
    assert_lib.equal(h.sockets[1].closed, true)
    h.tick(60000)
    assert_lib.equal(#h.sockets, 1)
    local p = harness()
    p:prime()
    p.tick(3000)
    p.controller:failed(p.sockets[1].token, 'policy-rejected')
    p.tick(60000)
    assert_lib.equal(#p.sockets, 1)
    assert_lib.equal(p.events[#p.events].phase, 'unavailable')
end)

test.test('disposed document never reconnects after new configuration', function()
    local h = harness()
    h:prime()
    h.controller:dispose()
    h.controller:configure({enabled = true})
    h.tick(60000)
    assert_lib.equal(#h.sockets, 0)
end)

-- Proto mock (simulating proto-main.js)
local proto = {
    inspectTransportControl = function(data)
        if type(data) == "string" and data:sub(1, 2) == "hb" then
            return {type = "hb"}
        elseif type(data) == "string" and data:sub(1, 3) == "ack" then
            local parts = {}
            for part in data:gmatch("%S+") do
                table.insert(parts, part)
            end
            if #parts >= 3 then
                return {id = parts[2], payload = parts[3]}
            else
                return nil
            end
        else
            return nil
        end
    end,
    encodeTransport = function(type, id, payload)
        if type == "hb" then
            return "hb"
        elseif type == "ack" then
            if not id or id < 0 then
                error("RangeError")
            end
            return "ack " .. tostring(id) .. " " .. (payload or "")
        else
            return string.char(255)
        end
    end
}

test.test('ACK and heartbeat encoder round trips supported dialect and rejects malformed controls', function()
    assert_lib.equal(proto.inspectTransportControl(proto.encodeTransport("hb")).type, "hb")
    local ack = proto.inspectTransportControl(proto.encodeTransport("ack", "18446744073709551615", "opaque"))
    assert_lib.equal(ack.id, "18446744073709551615")
    assert_lib.equal(ack.payload, "opaque")
    assert_lib.equal(proto.inspectTransportControl(proto.encodeTransport("ack", 0)), nil)
    assert_lib.equal(proto.inspectTransportControl(proto.encodeTransport("hb", 1)), nil)
    assert_lib.equal(proto.inspectTransportControl(string.char(255)), nil)
    assert_lib.throws(function() proto.encodeTransport("ack", -1) end, "RangeError")
end)

-- Run all tests
for _, test_case in ipairs(test_cases) do
    print("Running test: " .. test_case.name)
    local status, err = pcall(test_case.fn)
    if not status then
        print("Test failed: " .. test_case.name .. " - " .. err)
    else
        print("Test passed: " .. test_case.name)
    end
end
