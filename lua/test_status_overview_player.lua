#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "562d95c6b77c2349bdc0b576ac7be0a6e9ff76b7e552279949627424d5120d7a", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "lua"}
-- test_status_overview_player.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local test = require('node:test')
local assert = require('node:assert/strict')
local fs = require('node:fs')
local vm = require('node:vm')
local path = require('node:path')

-- Read the source file
local source = fs.readFileSync(path.join('.', '..', 'browser-extension', 'status-overview-player.js'), 'utf8')

-- Element class simulation
local Element = {}
Element.__index = Element

function Element:new(tag)
    local obj = {
        tag = tag,
        style = {},
        classList = { toggle = function() end },
        children = {},
        listeners = {},
        muted = false,
        paused = true,
        src = '',
        currentTime = 0
    }
    setmetatable(obj, Element)
    return obj
end

function Element:append(...)
    local nodes = {...}
    for _, node in ipairs(nodes) do
        table.insert(self.children, node)
    end
end

function Element:addEventListener(name, fn)
    if not self.listeners[name] then
        self.listeners[name] = {}
    end
    table.insert(self.listeners[name], fn)
end

function Element:removeEventListener(name, fn)
    if self.listeners[name] then
        for i, listener in ipairs(self.listeners[name]) do
            if listener == fn then
                table.remove(self.listeners[name], i)
                break
            end
        end
    end
end

function Element:emit(name)
    if self.listeners[name] then
        for _, fn in ipairs(self.listeners[name]) do
            fn()
        end
    end
end

function Element:pause()
    self.paused = true
end

function Element:removeAttribute()
    self.src = ''
end

function Element:load()
    -- empty implementation
end

function Element:play()
    self.paused = false
    -- Simulate async behavior with a timer
    local co = coroutine.create(function()
        if string.find(self.src, 'bad') then
            self:emit('error')
        else
            self.currentTime = self.currentTime + 1
            self:emit('playing')
            self:emit('timeupdate')
        end
    end)
    coroutine.resume(co)
    return { -- Return a promise-like object
        next = function(callback)
            callback()
        end
    }
end

-- Test 1: nine independent tiles start muted and try the next source
test('nine independent tiles start muted and try the next source', function()
    local grid = Element:new('main')
    local change
    local rows = {}
    
    for i = 0, 8 do
        table.insert(rows, {
            handle = 'user' .. i,
            status = 'online',
            checkedAt = os.time(),
            media = {
                { protocol = 'hls', url = 'https://example.test/bad.m3u8' },
                { protocol = 'hls', url = 'https://example.test/good.m3u8' }
            }
        })
    end
    
    local context = {
        document = {
            getElementById = function() return grid end,
            createElement = function(tag) return Element:new(tag) end
        },
        chrome = {
            runtime = {
                sendMessage = function()
                    return {
                        ok = true,
                        config = { interval = 5 },
                        rows = rows
                    }
                end
            },
            storage = {
                onChanged = {
                    addListener = function(fn) change = fn end
                }
            }
        },
        window = {
            addEventListener = function() end
        },
        URL = _G.URL or {},
        Date = os,
        Promise = _G.Promise or {},
        Number = _G.Number or {},
        String = _G.String or {},
        Array = _G.Array or {},
        JSON = _G.JSON or {},
        Object = _G.Object or {},
        setTimeout = _G.setTimeout or function(fn, delay)
            local co = coroutine.create(fn)
            coroutine.resume(co)
        end,
        clearTimeout = _G.clearTimeout or function() end
    }
    
    vm.createContext(context)
    vm.runInContext(source, context)
    
    -- Wait for async operations
    local done = false
    setTimeout(function() done = true end, 20)
    while not done do coroutine.yield() end
    
    assert.equal(#grid.children, 29)
    
    for i = 1, 9 do
        local tile = grid.children[i]
        assert.equal(tile.children[2].muted, true)
        assert.match(tile.children[2].src, 'good')
        assert.match(tile.children[3].textContent or '', 'abgespielt')
    end
    
    rows[1] = { handle = 'user0', status = 'offline', checkedAt = os.time(), media = {} }
    change({['tlc-overview-row-0'] = {}}, 'session')
    
    setTimeout(function() done = true end, 10)
    while not done do coroutine.yield() end
    
    assert.equal(grid.children[1].hidden, true)
    assert.match(grid.children[2].children[2].src, 'good')
end)

-- Test 2: retry switches only the requested tile
test('retry switches only the requested tile, tries remaining sources and can restart a single source', function()
    local grid = Element:new('main')
    local change
    local rows = {}
    
    for i = 0, 8 do
        table.insert(rows, {
            handle = 'user' .. i,
            status = 'online',
            checkedAt = os.time() - 600000,
            media = {
                { protocol = 'hls', url = 'https://example.test/' .. i .. '-first.m3u8' },
                { protocol = 'hls', url = 'https://example.test/' .. i .. '-bad.m3u8' },
                { protocol = 'hls', url = 'https://example.test/' .. i .. '-next.m3u8' }
            }
        })
    end
    
    for _, row in ipairs(rows) do
        row.checkedAt = os.time()
    end
    
    local context = {
        document = {
            getElementById = function() return grid end,
            createElement = function(tag) return Element:new(tag) end
        },
        chrome = {
            runtime = {
                sendMessage = function()
                    return {
                        ok = true,
                        config = { interval = 5 },
                        rows = rows
                    }
                end
            },
            storage = {
                onChanged = {
                    addListener = function(fn) change = fn end
                }
            }
        },
        window = {
            addEventListener = function() end
        },
        URL = _G.URL or {},
        Date = os,
        Promise = _G.Promise or {},
        Number = _G.Number or {},
        String = _G.String or {},
        Array = _G.Array or {},
        JSON = _G.JSON or {},
        Object = _G.Object or {},
        setTimeout = _G.setTimeout or function(fn, delay)
            local co = coroutine.create(fn)
            coroutine.resume(co)
        end,
        clearTimeout = _G.clearTimeout or function() end
    }
    
    vm.createContext(context)
    vm.runInContext(source, context)
    
    local done = false
    setTimeout(function() done = true end, 20)
    while not done do coroutine.yield() end
    
    local untouched = grid.children[2].children[2].src
    assert.match(grid.children[1].children[2].src, 'first')
    
    change({['tlc-overview-retry-0'] = { newValue = { handle = 'user0', nonce = 1 } }}, 'session')
    
    setTimeout(function() done = true end, 20)
    while not done do coroutine.yield() end
    
    assert.match(grid.children[1].children[2].src, 'next')
    assert.equal(grid.children[2].children[2].src, untouched)
    
    change({['tlc-overview-retry-0'] = { newValue = { handle = 'other', nonce = 2 } }}, 'session')
    
    setTimeout(function() done = true end, 10)
    while not done do coroutine.yield() end
    
    assert.match(grid.children[1].children[2].src, 'next')
    
    rows[1].media = { { protocol = 'hls', url = 'https://example.test/only.m3u8' } }
    rows[1].checkedAt = os.time()
    change({['tlc-overview-row-0'] = {}}, 'session')
    
    setTimeout(function() done = true end, 10)
    while not done do coroutine.yield() end
    
    change({['tlc-overview-retry-0'] = { newValue = { handle = 'user0', nonce = 3 } }}, 'session')
    
    setTimeout(function() done = true end, 10)
    while not done do coroutine.yield() end
    
    assert.match(grid.children[1].children[2].src, 'only')
end)

-- Test 3: selects first online entries among 20
test('selects first online entries among 20, reverse order and four-tile mode without restarting retained streams', function()
    local grid = Element:new('main')
    local change
    local config = { interval = 5, expanded = true, grid2 = true, reverse = false, autoSort = true }
    local rows = {}
    
    for i = 0, 19 do
        table.insert(rows, {
            handle = 'user' .. i,
            status = (i % 2 == 1) and 'online' or 'offline',
            checkedAt = os.time(),
            media = {
                { protocol = 'hls', url = 'https://example.test/' .. i .. '.m3u8' }
            }
        })
    end
    
    local ctx = {
        document = {
            getElementById = function() return grid end,
            createElement = function(tag) return Element:new(tag) end
        },
        chrome = {
            runtime = {
                sendMessage = function()
                    return {
                        ok = true,
                        config = config,
                        rows = rows
                    }
                end
            },
            storage = {
                onChanged = {
                    addListener = function(fn) change = fn end
                }
            }
        },
        window = {
            addEventListener = function() end
        },
        URL = _G.URL or {},
        Date = os,
        Promise = _G.Promise or {},
        Number = _G.Number or {},
        String = _G.String or {},
        Array = _G.Array or {},
        JSON = _G.JSON or {},
        Object = _G.Object or {},
        Map = _G.Map or {},
        setTimeout = _G.setTimeout or function(fn, delay)
            local co = coroutine.create(fn)
            coroutine.resume(co)
        end,
        clearTimeout = _G.clearTimeout or function() end
    }
    
    vm.createContext(ctx)
    vm.runInContext(source, ctx)
    
    local done = false
    setTimeout(function() done = true end, 20)
    while not done do coroutine.yield() end
    
    local function shown()
        local result = {}
        for i = 1, 20 do
            if not grid.children[i].hidden then
                table.insert(result, i - 1)  -- Convert to 0-based index
            end
        end
        return result
    end
    
    assert.deepEqual(shown(), {1, 3, 5, 7})
    
    config.reverse = true
    change({['tlc-overview-config'] = {}}, 'local')
    
    setTimeout(function() done = true end, 20)
    while not done do coroutine.yield() end
    
    assert.deepEqual(shown(), {13, 15, 17, 19})
    assert.equal(grid.children[20].style.order, '0')
    
    config.grid2 = false
    change({['tlc-overview-config'] = {}}, 'local')
    
    setTimeout(function() done = true end, 20)
    while not done do coroutine.yield() end
    
    assert.equal(#shown(), 9)
    assert.equal(grid.children[20].style.order, '0')
    
    config.expanded = false
    change({['tlc-overview-config'] = {}}, 'local')
    
    setTimeout(function() done = true end, 20)
    while not done do coroutine.yield() end
    
    assert.deepEqual(shown(), {1, 3, 5, 7})
end)
