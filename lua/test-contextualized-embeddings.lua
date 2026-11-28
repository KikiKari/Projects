#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "b17dc133e24ec66c3681b69778de4a941453fb2ffdbf977c7a9463dc51918af8", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "lua"}
-- test-contextualized-embeddings.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
-- auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
-- auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
-- auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local json = require("cjson")
local http = require("socket.http")
local ltn12 = require("ltn12")

-- Hilfsfunktion für Umgebungsvariablen
local function getenv(var)
  return os.getenv(var) or error(var .. " is required")
end

-- Hilfsfunktion für temporäre Dateien
local function tmpfile_path()
  local tmpdir = os.getenv("TMPDIR") or "/tmp"
  return tmpdir .. "/perplexity-contextualized-embeddings-test.json"
end

-- Hauptlogik
local PERPLEXITY_API_KEY = getenv("PERPLEXITY_API_KEY")
local out = tmpfile_path()

local payload = {
  input = {{
    "OpenClaw can route web search through Perplexity.",
    "The Perplexity MCP server exposes search and reasoning tools.",
    "Contextualized embeddings improve document chunk retrieval."
  }},
  model = "pplx-embed-context-v1-4b"
}

local payload_json = json.encode(payload)

local response_body = {}
local response, status_code, headers, status_text = http.request{
  url = "https://api.perplexity.ai/v1/contextualizedembeddings",
  method = "POST",
  headers = {
    ["Authorization"] = "Bearer " .. PERPLEXITY_API_KEY,
    ["Content-Type"] = "application/json",
    ["Content-Length"] = #payload_json
  },
  source = ltn12.source.string(payload_json),
  sink = ltn12.sink.table(response_body)
}

-- Schreibe Antwort in Datei
local file = io.open(out, "w")
if file then
  file:write(table.concat(response_body))
  file:close()
end

print("contextualized_embeddings_http=" .. (status_code or ""))

-- Lese und verarbeite JSON-Antwort
local file_content = table.concat(response_body)
local response_data = {}

if file_content and file_content ~= "" then
  local success, result = pcall(function() return json.decode(file_content) end)
  if success then
    response_data = result
  end
end

-- Gebe strukturierte Ausgabe aus
local output = {
  keys = {},
  model = response_data.model or nil,
  document_count = response_data.data and #response_data.data or 0,
  first_chunk_count = response_data.data and response_data.data[1] and response_data.data[1].data and #response_data.data[1].data or 0,
  error = response_data.error or nil
}

-- Extrahiere Schlüssel
if type(response_data) == "table" then
  for k, _ in pairs(response_data) do
    table.insert(output.keys, k)
  end
end

print(json.encode(output))
