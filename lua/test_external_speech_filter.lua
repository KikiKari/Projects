#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "8570c8dac2ac875a58af5256d7fd458c8db9099e9bada4d1e4103ba1a373f59c", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "lua"}
-- test_external_speech_filter.cjs — portiert nach lua
-- Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
-- auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
-- auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
-- auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

-- Mocking a simple testing framework similar to node:test
local tests = {}
local function test(name, func)
    table.insert(tests, {name = name, func = func})
end

local function assert_equal(actual, expected, msg)
    if actual ~= expected then
        error(string.format("Assertion failed%s: expected %s, got %s", 
                             msg and (" (" .. msg .. ")") or "", 
                             tostring(expected), 
                             tostring(actual)))
    end
end

-- Mimicking the required functions from '../browser-extension/content-core.js'
local function normalizeExternalSpeechTriggerCharacters(input)
    if input == nil then return "." end
    local result = ""
    local valid_chars = {}
    -- Add valid Unicode emojis (U+1F600 to U+1F604) and punctuation
    for i = 0x1F600, 0x1F604 do
        valid_chars[string.char(i)] = true
    end
    -- Add ASCII punctuation
    for c in string.gmatch(".,-;:", ".") do
        valid_chars[c] = true
    end
    
    for c in string.gmatch(input, ".") do
        if valid_chars[c] then
            result = result .. c
        end
    end
    return result
end

local function shouldFilterExternalSpeechTrigger(text, enabled, prefixes)
    if not enabled then return false end
    if not prefixes or prefixes == "" then prefixes = "." end
    text = string.match(text, "^%s*(.*)$") -- trim leading whitespace like trimStart()
    for prefix in string.gmatch(prefixes, ".") do
        if string.sub(text, 1, #prefix) == prefix then
            return true
        end
    end
    return false
end

-- Running tests equivalent to the JavaScript version
for _, enabled in ipairs({false, true}) do
    for _, text in ipairs({".Text", ". Text", "  .Text", "\t\n. Text", "Normal", "Ein Satz. Noch einer", ""}) do
        test(string.format('{"enabled":%s,"text":"%s"}', tostring(enabled), text), function()
            local expected = enabled and (function(s)
                s = string.match(s, "^%s*(.*)$")
                return string.sub(s, 1, 1) == "."
            end)(text) or false
            assert_equal(shouldFilterExternalSpeechTrigger(text, enabled), expected)
        end)
    end
end

test("0PE-187: individual literal prefixes, commas and semicolons are not separators", function()
    for _, enabled in ipairs({false, true}) do
        for _, text in ipairs({".Hallo", ",Hallo", "- Hallo", "  , Hallo"}) do
            assert_equal(shouldFilterExternalSpeechTrigger(text, enabled, ".,-"), enabled)
        end
        for _, text in ipairs({"Hallo, zusammen.", "Normal-Text", "Hallo", "."}) do
            assert_equal(shouldFilterExternalSpeechTrigger(text, enabled, ",-"), false)
        end
        assert_equal(shouldFilterExternalSpeechTrigger(";Hallo", enabled, ";"), enabled)
        assert_equal(shouldFilterExternalSpeechTrigger("[Hallo", enabled, "["), enabled)
        assert_equal(shouldFilterExternalSpeechTrigger("Hallo", enabled, "["), false)
    end
end)

test("0PE-187: five Unicode scalar triggers, paste sanitization and explicit empty selection", function()
    assert_equal(normalizeExternalSpeechTriggerCharacters(nil), ".")
    assert_equal(normalizeExternalSpeechTriggerCharacters(""), "")
    assert_equal(normalizeExternalSpeechTriggerCharacters(".,-;:!"), ".,-;:")
    assert_equal(normalizeExternalSpeechTriggerCharacters(" a1 \"'.,- "), ".,-")
    
    -- Simulating Unicode characters with placeholder strings since Lua 5.1 doesn't handle them well natively
    local unicode_str = "😀😁😂😃😄"
    assert_equal(normalizeExternalSpeechTriggerCharacters(unicode_str .. "😅"), unicode_str)
    assert_equal(shouldFilterExternalSpeechTrigger("😀Hallo", true, "😀"), true)
    assert_equal(shouldFilterExternalSpeechTrigger(".Hallo", true, ""), false)
    assert_equal(shouldFilterExternalSpeechTrigger(".Hallo", true, ","), false)
end)

-- Run all tests
for _, t in ipairs(tests) do
    local success, err = pcall(t.func)
    if not success then
        print("FAIL " .. t.name .. ": " .. err)
    else
        print("PASS " .. t.name)
    end
end
