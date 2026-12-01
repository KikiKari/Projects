#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "36ca053227fb52d51380c7efb6913efc3b179f199636b49eb351f50578b30cf1", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "lua"}
-- test_external_speech_filter.cjs — portiert nach lua
-- Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
-- Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

local function shouldFilterExternalSpeechTrigger(text, enabled)
    if not enabled then
        return false
    end
    return string.match(text, "^%s*%.") ~= nil
end

local function run_test(case)
    local result = shouldFilterExternalSpeechTrigger(case.text, case.enabled)
    local expected = case.enabled and string.match(case.text, "^%s*%.") ~= nil
    if result ~= expected then
        error("Test failed for case: " .. require("cjson").encode(case) .. 
              " - Expected: " .. tostring(expected) .. ", Got: " .. tostring(result))
    end
end

-- Test cases
local test_cases = {}
for _, enabled in ipairs({false, true}) do
    for _, text in ipairs({".Text", ". Text", "  .Text", "\t\n. Text", "Normal", "Ein Satz. Noch einer", ""}) do
        table.insert(test_cases, {enabled = enabled, text = text})
    end
end

for _, case in ipairs(test_cases) do
    run_test(case)
end

print("All tests passed!")
