#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "8aa0d45c804776d01475b5b5f579723cf1343c55c22ed9f255790054359d44fa", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "lua"}
-- test_issue_controls.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require("fs")
local path_module = require("path")
local vm = require("vm")

-- Lade die Quelldateien
local source_path = path_module.join(debug.getinfo(1).source:match("@(.*)"), "../browser-extension/sidepanel.js")
local source = fs.readFileSync(source_path, "utf8")
local core_path = path_module.join(debug.getinfo(1).source:match("@(.*)"), "../browser-extension/content-core.js")
local core = dofile(core_path)

-- Hilfsfunktion zum Extrahieren von Code-Fragmenten
local function fragment(start_pattern, end_pattern)
    local a = source:find(start_pattern, 1, true)
    if not a then error("Start pattern not found: " .. start_pattern) end
    local b = source:find(end_pattern, a + #start_pattern, true)
    if not b then error("End pattern not found: " .. end_pattern) end
    return source:sub(a, b + #end_pattern - 1)
end

-- Mock für DOM-ähnliche Struktur
local function controls()
    local document = { activeElement = nil }
    local elements = {}

    setmetatable(elements, {
        __index = function(t, id)
            if not rawget(t, id) then
                local element = {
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
                }
                rawset(t, id, element)
            end
            return rawget(t, id)
        end
    })

    return {
        elements = elements,
        document = document
    }
end

-- Test 175
local function test_175()
    for _, enabled in ipairs({false, true}) do
        local spoken = {}
        local s = {
            core = core,
            filterExternalSpeechTriggers = enabled,
            speechEnabled = true,
            speechQueue = {},
            elements = { ['speech-status'] = {} },
            pumpSpeech = function() end,
            speechText = function(item) return "Autor sagt " .. item.content end,
            speechLang = function() return 'de' end,
            serviceSpeech = function(text) table.insert(spoken, text) end,
            browserSpeech = function() error("unexpected fallback") end
        }

        local ctx = vm.createContext(s)
        
        -- Führe die relevanten Funktionen im Kontext aus
        vm.runInContext(fragment("  async function speakItem(", "  async function pumpSpeech("), ctx)
        vm.runInContext(fragment("  function enqueueSpeech(", "  function "), ctx)

        -- Simuliere die Ausführung der Funktionen
        for _, content in ipairs({ '.Text', '. Text', '  .Text', 'Normal', 'Ein Satz. Noch einer' }) do
            -- Da wir keine echte asynchrone Ausführung haben, simulieren wir den Aufruf direkt
            if s.speakItem then
                s.speakItem({content = content})
            end
            if s.enqueueSpeech then
                s.enqueueSpeech({content = content})
            end
        end

        -- Überprüfe die Ergebnisse (angepasst für synchrone Ausführung)
        local expected_length = enabled and 2 or 5
        assert(#spoken == expected_length, "Expected " .. expected_length .. " spoken items, got " .. #spoken)
        assert(#s.speechQueue == expected_length, "Expected " .. expected_length .. " queue items, got " .. #s.speechQueue)
    end
    print("Test 175 passed")
end

-- Test 176 (Teil 1)
local function test_176_speech_switch()
    local s = controls()
    s.speechEnabled = false
    s.send = function() return {} end
    s.refresh = function() end
    s.activateSpeech = function() s.speechEnabled = true end
    s.stopSpeech = function() s.speechEnabled = false end

    -- Führe den relevanten Code-Abschnitt aus
    local code = fragment('  elements["toggle-speech"].addEventListener', '  elements["speech-volume"].addEventListener')
    local func = loadstring(code)
    setfenv(func, s)
    func()

    -- Führe die Tests durch
    s.elements['toggle-speech']:click()
    assert(s.speechEnabled == true, "Speech should be enabled after first click")

    s.send = function() error("failed") end
    s.elements['toggle-speech']:click()
    assert(s.speechEnabled == true, "Speech should remain enabled after failed request")
    assert(string.find(s.elements['speech-status'].textContent or "", "failed"), "Status should contain 'failed'")

    s.send = function() return {} end
    s.elements['toggle-speech']:click()
    assert(s.speechEnabled == false, "Speech should be disabled after successful request")

    print("Test 176 (speech switch) passed")
end

-- Test 176 (Teil 2)
local function test_176_connection()
    local calls = {}
    local s = controls()
    s.currentState = { hook = { armed = false } }
    s.send = function(cmd) table.insert(calls, cmd) return {} end
    s.refresh = function() s.currentState.hook.armed = not s.currentState.hook.armed end

    -- Führe den relevanten Code-Abschnitt aus
    local code = fragment('  elements["toggle-hook"].addEventListener', '  elements["reset-tab"].addEventListener')
    local func = loadstring(code)
    setfenv(func, s)
    func()

    -- Führe die Tests durch
    s.elements['toggle-hook']:click()
    s.elements['toggle-hook']:click()
    assert(#calls == 2 and calls[1] == 'TLC_ENABLE_HOOK' and calls[2] == 'TLC_DISABLE_HOOK', "Expected enable/disable calls")

    s.send = function() error("failed") end
    s.elements['toggle-hook']:click()
    assert(s.currentState.hook.armed == false, "Hook should be disarmed after failure")
    assert(string.find(s.elements.notice.textContent or "", "failed"), "Notice should contain 'failed'")

    print("Test 176 (connection) passed")
end

-- Test 176 (Teil 3)
local function test_176_dialog_focus()
    local s = controls()
    
    -- Führe den relevanten Code-Abschnitt aus
    local code1 = fragment('  elements["open-connection-settings"].addEventListener', '  elements["open-speech-settings"].addEventListener')
    local func1 = loadstring(code1)
    setfenv(func1, s)
    func1()

    local key
    s.document.addEventListener = function(name, fn) key = fn end

    local code2 = fragment('  document.addEventListener("keydown"', '  elements["keep-speech-active"].addEventListener')
    local func2 = loadstring(code2)
    setfenv(func2, s)
    func2()

    -- Führe die Tests durch
    s.elements['open-connection-settings']:click()
    assert(s.elements['connection-settings-modal'].hidden == false, "Modal should be visible")
    assert(s.document.activeElement == s.elements['close-connection-settings'], "Focus should be on close button")

    local first = s.elements['close-connection-settings']
    local last = s.elements['quick-recover-seconds']
    s.elements['connection-settings-modal'].querySelectorAll = function() return {first, last} end

    local prevented = 0
    local function preventDefault() prevented = prevented + 1 end

    key({key='Tab', shiftKey=true, preventDefault=preventDefault})
    assert(s.document.activeElement == last, "Focus should move to last element")

    key({key='Tab', shiftKey=false, preventDefault=preventDefault})
    assert(s.document.activeElement == first, "Focus should move to first element")
    assert(prevented == 2, "preventDefault should be called twice")

    key({key='Escape'})
    assert(s.elements['connection-settings-modal'].hidden == true, "Modal should be hidden after Escape")
    assert(s.document.activeElement == s.elements['open-connection-settings'], "Focus should return to open button")

    print("Test 176 (dialog focus) passed")
end

-- Führe alle Tests aus
test_175()
test_176_speech_switch()
test_176_connection()
test_176_dialog_focus()

print("Alle Tests erfolgreich abgeschlossen!")
