#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "2559fa67960213316985b9cf9adb9fdc42ea1a8de937cbff99540a1f2bcc5c2a", "source_sha256": "34d5172d96c2bad84f1c838a20f8818310ef280a07c06f71b94160416a810aa7", "target_language": "lua"}
-- test_issue_controls.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_issue_controls.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_issue_controls.cjs
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_issue_controls.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_issue_controls.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require('fs')
local path = require('path')
local vm = require('vm')

-- Mocking node:test and node:assert/strict
local test = {}
local assert = {
    equal = function(actual, expected, message)
        if actual ~= expected then
            error(message or ("Assertion failed: " .. tostring(actual) .. " ~= " .. tostring(expected)))
        end
    end,
    match = function(actual, pattern, message)
        if not string.match(actual, pattern) then
            error(message or ("Pattern assertion failed: " .. tostring(actual) .. " does not match " .. pattern))
        end
    end
}

-- Load source file
local sourcePath = path.join(path.dirname(debug.getinfo(1).source:sub(2)), '../browser-extension/sidepanel.js')
local source = fs.readFileSync(sourcePath, 'utf8')
local core = dofile('../browser-extension/content-core.lua') -- Assuming conversion exists

-- Helper functions
local function fragment(start, stop)
    local a = string.find(source, start, 1, true)
    local b = string.find(source, stop, a + #start, true)
    assert(a and b and b > a, "Fragment not found")
    return string.sub(source, a, b - 1)
end

local function controls()
    local document = { activeElement = nil }
    local elements = setmetatable({}, {
        __index = function(t, id)
            if not rawget(t, id) then
                rawset(t, id, {
                    hidden = true,
                    disabled = false,
                    textContent = 'Off',
                    handlers = {},
                    addEventListener = function(self, name, fn)
                        self.handlers[name] = fn
                    end,
                    focus = function(self)
                        document.activeElement = self
                    end,
                    click = function(self)
                        if self.handlers.click then
                            return self.handlers.click({ target = self })
                        end
                    end
                })
            end
            return rawget(t, id)
        end
    })
    return { elements = elements, document = document }
end

-- Test cases
table.insert(test, {
    name = '175 manual and automatic speech reject raw point triggers before author prefixes',
    func = function()
        for _, enabled in ipairs({ false, true }) do
            local spoken = {}
            local s = {
                core = core,
                filterExternalSpeechTriggers = enabled,
                externalSpeechTriggerCharacters = '.',
                speechEnabled = true,
                speechQueue = {},
                elements = { ['speech-status'] = {} },
                pumpSpeech = function() end,
                speechText = function(item)
                    return 'Autor sagt ' .. item.content
                end,
                speechLang = function()
                    return 'de'
                end,
                serviceSpeech = function(text)
                    table.insert(spoken, text)
                end,
                browserSpeech = function()
                    error('unexpected fallback')
                end
            }

            local ctx = vm.createContext(s)
            vm.runInContext(fragment('  async function speakItem(', '  async function pumpSpeech('), ctx)
            vm.runInContext(fragment('  function enqueueSpeech(', '  function '), ctx)

            for _, content in ipairs({ '.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer' }) do
                s.speakItem({ content = content })
                s.enqueueSpeech({ content = content })
            end

            assert.equal(#spoken, enabled and 2 or 5)
            assert.equal(#s.speechQueue, enabled and 2 or 5)
        end
    end
})

table.insert(test, {
    name = '187 input truncates pasted values and checkbox preserves selection',
    func = function()
        local calls = {}
        local s = vim.deepcopy(controls())
        s.core = core
        s.filterExternalSpeechTriggers = false
        s.externalSpeechTriggerCharacters = '.'
        s.send = function(type, payload)
            table.insert(calls, { type = type, externalSpeechTriggerCharacters = payload.externalSpeechTriggerCharacters, filterExternalSpeechTriggers = payload.filterExternalSpeechTriggers })
        end

        vm.runInNewContext(fragment('  elements["filter-external-speech-triggers"].addEventListener', '  elements["game-mode"].addEventListener'), s)

        local input = s.elements['external-speech-trigger-characters']
        input.value = '.,-;:!'
        input.handlers.input()
        assert.equal(input.value, '.,-;:')
        assert.equal(calls[#calls].externalSpeechTriggerCharacters, '.,-;:')

        local toggle = s.elements['filter-external-speech-triggers']
        toggle.checked = true
        toggle.handlers.change()

        toggle.checked = false
        toggle.handlers.change()
        assert.equal(input.value, '.,-;:')
        assert.equal(input.disabled, false)
        assert.equal(calls[#calls].filterExternalSpeechTriggers, false)

        input.value = '😀😁😂😃😄😅'
        input.handlers.input()
        assert.equal(input.value, '😀😁😂😃😄')

        input.value = ''
        input.handlers.input()
        assert.equal(calls[#calls].externalSpeechTriggerCharacters, '')
    end
})

table.insert(test, {
    name = '187 custom prefixes apply to manual and automatic speech before author prefixes',
    func = function()
        for _, enabled in ipairs({ false, true }) do
            local spoken = {}
            local s = {
                core = core,
                filterExternalSpeechTriggers = enabled,
                externalSpeechTriggerCharacters = '.,-',
                speechEnabled = true,
                speechQueue = {},
                elements = { ['speech-status'] = {} },
                pumpSpeech = function() end,
                speechText = function(item)
                    return 'Autor sagt ' .. item.content
                end,
                speechLang = function()
                    return 'de'
                end,
                serviceSpeech = function(text)
                    table.insert(spoken, text)
                end,
                browserSpeech = function()
                    error('unexpected fallback')
                end
            }

            local ctx = vm.createContext(s)
            vm.runInContext(fragment('  async function speakItem(', '  async function pumpSpeech('), ctx)
            vm.runInContext(fragment('  function enqueueSpeech(', '  function '), ctx)

            for _, content in ipairs({ '.Hallo', ',Hallo', '- Hallo', 'Hallo, zusammen.' }) do
                s.speakItem({ content = content })
                s.enqueueSpeech({ content = content })
            end

            assert.equal(#spoken, enabled and 1 or 4)
            assert.equal(#s.speechQueue, enabled and 1 or 4)
        end
    end
})

table.insert(test, {
    name = '176 speech switch commits On/Off only after a successful request',
    func = function()
        local s = vim.deepcopy(controls())
        s.speechEnabled = false
        s.send = function() end
        s.refresh = function() end
        s.activateSpeech = function()
            s.speechEnabled = true
        end
        s.stopSpeech = function()
            s.speechEnabled = false
        end

        vm.runInNewContext(fragment('  elements["toggle-speech"].addEventListener', '  elements["speech-volume"].addEventListener'), s)

        s.elements['toggle-speech'].click()
        assert.equal(s.speechEnabled, true)

        s.send = function()
            error('failed')
        end
        s.elements['toggle-speech'].click()
        assert.equal(s.speechEnabled, true)
        assert.match(s.elements['speech-status'].textContent, 'failed')

        s.send = function() end
        s.elements['toggle-speech'].click()
        assert.equal(s.speechEnabled, false)
    end
})

table.insert(test, {
    name = '176 Connection selects both commands and preserves state on rejection',
    func = function()
        local calls = {}
        local s = vim.deepcopy(controls())
        s.currentState = { hook = { armed = false } }
        s.send = function(cmd)
            table.insert(calls, cmd)
        end
        s.refresh = function()
            s.currentState.hook.armed = not s.currentState.hook.armed
        end

        vm.runInNewContext(fragment('  elements["toggle-hook"].addEventListener', '  elements["reset-tab"].addEventListener'), s)

        s.elements['toggle-hook'].click()
        s.elements['toggle-hook'].click()
        assert.equal(calls[1], 'TLC_ENABLE_HOOK')
        assert.equal(calls[2], 'TLC_DISABLE_HOOK')

        s.send = function()
            error('failed')
        end
        s.elements['toggle-hook'].click()
        assert.equal(s.currentState.hook.armed, false)
        assert.match(s.elements.notice.textContent, 'failed')
    end
})

table.insert(test, {
    name = '176 Connection dialog returns focus and traps Tab in both directions',
    func = function()
        local s = controls()
        vm.runInNewContext(fragment('  elements["open-connection-settings"].addEventListener', '  elements["open-speech-settings"].addEventListener'), s)

        local key
        s.document.addEventListener = function(name, fn)
            key = fn
        end

        vm.runInNewContext(fragment('  document.addEventListener("keydown"', '  elements["keep-speech-active"].addEventListener'), s)

        s.elements['open-connection-settings'].click()
        assert.equal(s.elements['connection-settings-modal'].hidden, false)
        assert.equal(s.document.activeElement, s.elements['close-connection-settings'])

        local first = s.elements['close-connection-settings']
        local last = s.elements['quick-recover-seconds']
        s.elements['connection-settings-modal'].querySelectorAll = function()
            return { first, last }
        end

        local prevented = 0
        key({ key = 'Tab', shiftKey = true, preventDefault = function()
            prevented = prevented + 1
        end })
        assert.equal(s.document.activeElement, last)

        key({ key = 'Tab', shiftKey = false, preventDefault = function()
            prevented = prevented + 1
        end })
        assert.equal(s.document.activeElement, first)
        assert.equal(prevented, 2)

        key({ key = 'Escape' })
        assert.equal(s.elements['connection-settings-modal'].hidden, true)
        assert.equal(s.document.activeElement, s.elements['open-connection-settings'])
    end
})

-- Run tests
for _, t in ipairs(test) do
    print("Running test: " .. t.name)
    t.func()
    print("Test passed: " .. t.name)
end
