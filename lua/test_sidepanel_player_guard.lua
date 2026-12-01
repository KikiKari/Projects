#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "64a2341d3e12c984da9946cb8a118e98296e49c158ac43f5ec646f52076f50cd", "source_sha256": "982245244dd1863414e9d3aaedaf8afbfb270bbbc18cd490fbb288290b7667d3", "target_language": "lua"}
-- test_sidepanel_player_guard.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_sidepanel_player_guard.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_sidepanel_player_guard.cjs
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_sidepanel_player_guard.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_sidepanel_player_guard.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require("fs")
local path = require("path")
local vm = require("vm2")

-- Lese die Quelldatei
local sourcePath = path.join(debug.getinfo(1).source:match("@(.*)"), "../browser-extension/sidepanel.js")
local source = fs.readFileSync(sourcePath, "utf8")

-- Finde den relevanten Code-Abschnitt
local startPattern = "  async function refreshPlayer()"
local endPattern = "  function setButtonBusy"
local startPos = string.find(source, startPattern, 1, true)
local endPos = string.find(source, endPattern, startPos, true)

assert(startPos and endPos and endPos > startPos, "Konnte Funktionen nicht finden")

-- Extrahiere den Code
local codeToRun = string.sub(source, startPos, endPos - 1)

-- Test-Funktion
local function main()
    local reply
    local calls = 0
    local rendered = {}
    
    -- Erstelle Kontext
    local context = {
        activeTabId = 1,
        activeIsTikTok = true,
        playerContextGeneration = 0,
        send = function()
            calls = calls + 1
            return setmetatable({}, {
                __call = function(_, resolve)
                    reply = resolve
                end
            })
        end,
        renderPlayer = function(state)
            table.insert(rendered, state)
        end
    }
    
    -- Führe den extrahierten Code im Kontext aus
    local sandbox = vm.VM:new({
        sandbox = context
    })
    
    sandbox:run(codeToRun)
    
    -- Test 1: Alte Tab-Antwort muss ignoriert werden
    local pending = context.refreshPlayer()
    context.activeTabId = 2
    reply({response = {playerState = {playing = true}}})
    
    -- Warte auf Abschluss (simuliert)
    if type(pending) == "table" and pending.await then
        pending:await()
    end
    
    assert(#rendered == 0, "Alte Tab-Antwort muss ignoriert werden")
    
    -- Test 2: Nicht-TikTok-Tabs dürfen nicht abgefragt werden
    context.activeIsTikTok = false
    local pending2 = context.refreshPlayer()
    
    if type(pending2) == "table" and pending2.await then
        pending2:await()
    end
    
    assert(calls == 1, "Nicht-TikTok-Tabs dürfen nicht abgefragt werden")
    
    -- Test 3: Aktuelle Tab-Antwort muss gerendert werden
    context.activeIsTikTok = true
    local pending3 = context.refreshPlayer()
    reply({response = {playerState = {playing = true}}})
    
    if type(pending3) == "table" and pending3.await then
        pending3:await()
    end
    
    assert(#rendered == 1, "Aktuelle Tab-Antwort muss gerendert werden")
    
    -- Test 4: Zurückkehren zum gleichen Tab darf alte Antwort nicht wiederbeleben
    local pending4 = context.refreshPlayer()
    context.activeTabId = 3
    context.playerContextGeneration = context.playerContextGeneration + 1
    context.activeTabId = 2
    context.playerContextGeneration = context.playerContextGeneration + 1
    reply({response = {playerState = {playing = false}}})
    
    if type(pending4) == "table" and pending4.await then
        pending4:await()
    end
    
    assert(#rendered == 1, "Zurückkehren zum gleichen Tab darf alte Antwort nicht wiederbeleben")
    
    -- Prüfe Source-Code-Muster
    local patternMatch = string.find(source, "async function refresh%(%s*%)%s*{%s*playerContextGeneration%+%+;")
    assert(patternMatch, "Kontext-Ungültigkeitserklärung muss vor asynchroner Tab-Suche erfolgen")
    
    print("PASS: veraltete Tab-Antwort ignoriert, Nicht-TikTok-Abfrage übersprungen, aktuelle Antwort gerendert")
end

-- Fehlerbehandlung
local success, err = pcall(main)
if not success then
    print("Fehler: " .. tostring(err))
    os.exit(1)
end
