#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "bb4fb480af190299d92f1f578ae6e5f51a17f6552bbe84ad8b328daadbf7a5d4", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "lua"}
-- test_sidepanel_player_guard.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local fs = require("fs")
local path = require("path")

-- Lese die Quelldatei
local sourcePath = path.join(".", "browser-extension", "sidepanel.js")
local source = fs.readFileSync(sourcePath, "utf8")

-- Finde den relevanten Code-Abschnitt
local start = string.find(source, "  async function refreshPlayer%(")
local endPos = string.find(source, "  function setButtonBusy", start)
if not start or not endPos or endPos <= start then
    error("Konnte den erforderlichen Code-Abschnitt nicht finden")
end

-- Extrahiere den relevanten JavaScript-Code
local jsCode = string.sub(source, start, endPos - 1)

-- Simuliere das JavaScript-Umgebungskonzept in Lua
local context = {
    activeTabId = 1,
    activeIsTikTok = true,
    playerContextGeneration = 0,
    calls = 0,
    rendered = {},
    reply = nil,
    pending = nil
}

-- Definiere die send-Funktion
function context.send()
    context.calls = context.calls + 1
    return {
        andThen = function(self, callback)
            context.reply = callback
        end
    }
end

-- Definiere die renderPlayer-Funktion
function context.renderPlayer(state)
    table.insert(context.rendered, state)
end

-- Führe den extrahierten JavaScript-Code aus (simuliert)
-- Da Lua keinen direkten JS-Interpreter hat, müssen wir den Code simulieren
-- Hier wird der Code manuell übersetzt:

function context.refreshPlayer()
    if not context.activeIsTikTok then
        return {await = function() end}
    end
    
    local promise = context.send()
    context.pending = promise
    
    -- Simuliere asynchrone Antwort
    return {
        await = function()
            -- In echtem Code würde hier auf die Antwort gewartet werden
            -- Für den Test simulieren wir das Verhalten
        end
    }
end

-- Haupttestlogik (übersetzt aus dem originalen JavaScript)
function main()
    -- Test 1: Alte Tab-Antwort muss ignoriert werden
    context.pending = context.refreshPlayer()
    context.activeTabId = 2
    if context.reply then
        context.reply({response = {playerState = {playing = true}}})
    end
    -- Warte auf pending (simuliert)
    
    if #context.rendered ~= 0 then
        error("FAIL: Alte Tab-Antwort wurde nicht ignoriert")
    end
    
    -- Test 2: Nicht-TikTok-Tabs dürfen nicht abgefragt werden
    context.activeIsTikTok = false
    context.refreshPlayer()
    
    if context.calls ~= 1 then
        error("FAIL: Nicht-TikTok-Tabs wurden abgefragt")
    end
    
    -- Test 3: Aktuelle Tab-Antwort muss gerendert werden
    context.activeIsTikTok = true
    context.pending = context.refreshPlayer()
    if context.reply then
        context.reply({response = {playerState = {playing = true}}})
    end
    -- Warte auf pending (simuliert)
    
    if #context.rendered ~= 1 then
        error("FAIL: Aktuelle Tab-Antwort wurde nicht gerendert")
    end
    
    -- Test 4: Zurückkehren zum gleichen Tab darf alte Antwort nicht wiederbeleben
    context.pending = context.refreshPlayer()
    context.activeTabId = 3
    context.playerContextGeneration = context.playerContextGeneration + 1
    context.activeTabId = 2
    context.playerContextGeneration = context.playerContextGeneration + 1
    if context.reply then
        context.reply({response = {playerState = {playing = false}}})
    end
    -- Warte auf pending (simuliert)
    
    if #context.rendered ~= 1 then
        error("FAIL: Zurückkehren zum gleichen Tab belebte alte Antwort wieder")
    end
    
    -- Prüfe, ob Kontextinvalidierung vor asynchroner Tab-Suche erfolgt
    if not string.match(source, "async function refresh%(%)%s*{%s*playerContextGeneration%+%+") then
        error("FAIL: Kontextinvalidierung erfolgt nicht vor asynchroner Tab-Suche")
    end
    
    print("PASS: alte Tab-Antwort ignoriert, Nicht-TikTok-Abfrage übersprungen, aktuelle Antwort gerendert")
end

-- Fehlerbehandlung
local success, err = pcall(main)
if not success then
    print("ERROR: " .. tostring(err))
    os.exit(1)
end
