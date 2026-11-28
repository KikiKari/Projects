#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "84102e35d62047b06c298a9034de5a349b6da124f1d28f75cccb91090ad05d39", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "lua"}
-- test-embeddings.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
-- auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
-- auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
-- auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local json = require("cjson")
local http = require("socket.http")
local ltn12 = require("ltn12")

-- Hilfsfunktion zur Umwandlung von JSON-String in Tabelle
local function parse_json(str)
    local success, result = pcall(json.decode, str)
    if not success then
        error("Failed to parse JSON: " .. tostring(result))
    end
    return result
end

-- Hilfsfunktion zur Serialisierung von Tabelle zu JSON-String
local function to_json(obj)
    local success, result = pcall(json.encode, obj)
    if not success then
        error("Failed to encode JSON: " .. tostring(result))
    end
    return result
end

-- Prüfe ob PERPLEXITY_API_KEY gesetzt ist
local api_key = os.getenv("PERPLEXITY_API_KEY")
if not api_key or api_key == "" then
    error("PERPLEXITY_API_KEY is required")
end

-- Temporäre Datei festlegen
local tmpdir = os.getenv("TMPDIR") or "/tmp"
local out_file = tmpdir .. "/perplexity-embeddings-test.json"

-- Payload vorbereiten
local payload_data = {
    input = {
        "Scientists explore the universe driven by curiosity.",
        "Curiosity compels us to seek explanations, not just observations.",
        "Historical discoveries began with curious questions.",
        "The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
        "Philosophy examines the nature of curiosity."
    },
    model = "pplx-embed-v1-4b"
}

local payload = to_json(payload_data)

-- HTTP-Anfrage durchführen
local response_body = {}
local res, code, headers, status = http.request{
    url = "https://api.perplexity.ai/v1/embeddings",
    method = "POST",
    headers = {
        ["Authorization"] = "Bearer " .. api_key,
        ["Content-Type"] = "application/json",
        ["Content-Length"] = #payload
    },
    source = ltn12.source.string(payload),
    sink = ltn12.sink.table(response_body)
}

-- Antwort speichern
local file = io.open(out_file, "w")
if not file then
    error("Could not open file for writing: " .. out_file)
end
file:write(table.concat(response_body))
file:close()

print("embeddings_http=" .. tostring(code))

-- Ergebnis analysieren
local response_str = table.concat(response_body)
local response = parse_json(response_str)

-- Extrahiere relevante Informationen
local output = {
    keys = {},
    model = response.model or nil,
    item_count = #(response.data or {}),
    first_dim = (((response.data or {})[1] or {}).embedding or {}),
    error = response.error or nil
}

-- Keys sammeln (Lua verwendet numerische Indizes)
for k, _ in pairs(response) do
    table.insert(output.keys, k)
end

-- first_dim bestimmen
output.first_dim = #output.first_dim

-- Ausgabe formatieren
print(to_json({
    keys = output.keys,
    model = output.model,
    item_count = output.item_count,
    first_dim = output.first_dim,
    error = output.error
}))
