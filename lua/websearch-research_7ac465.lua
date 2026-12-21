#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "638bb9a6745a56824809f08c2e486caedebfe57d0accbc7673bfbc0a0e1f5624", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "lua"}
-- websearch-research.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

-- Web Search Script: Deep Research für Incidents
-- Verwendung: ./websearch-research.lua "Beschreibung des Problems"

local query = arg[1] or ""
local output_dir = arg[2]
if output_dir == nil or output_dir == "" then
  output_dir = "./research"
end

if query == "" then
  io.stderr:write('Verwendung: ', arg[0] or "websearch-research.lua", ' "Problem Beschreibung" [OUTPUT_DIR]\n')
  os.exit(1)
end

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function capture(command)
  local pipe = io.popen(command, "r")
  if not pipe then
    return ""
  end
  local result = pipe:read("*a") or ""
  pipe:close()
  return result
end

local function json_string(value)
  return '"' .. value:gsub('[%z\1-\31\\"]', function(character)
    local escapes = {
      ['"'] = '\\"',
      ['\\'] = '\\\\',
      ['\b'] = '\\b',
      ['\f'] = '\\f',
      ['\n'] = '\\n',
      ['\r'] = '\\r',
      ['\t'] = '\\t'
    }
    return escapes[character] or string.format("\\u%04x", string.byte(character))
  end) .. '"'
end

local function json_payload(model, content, with_plugin)
  local payload = '{"model":' .. json_string(model)
    .. ',"messages":[{"role":"user","content":' .. json_string(content) .. '}]'
  if with_plugin then
    payload = payload .. ',"plugins":[{"id":"web","engine":"exa","max_results":5}]'
  end
  return payload .. '}'
end

os.execute("mkdir -p " .. shell_quote(output_dir))

local timestamp = capture("date +%Y%m%d_%H%M%S"):gsub("%s+$", "")
local output_file = output_dir .. "/incident_" .. timestamp .. ".md"
local file = io.open(output_file, "w")
if file then
  file:write("# Incident Research\n")
  file:write("Datum: ", capture("date"):gsub("%s+$", ""), "\n")
  file:write("Query: ", query, "\n\n")
  file:write("## 1. Schnelle Recherche (EXA)\n")
  file:close()
end

local api_key = os.getenv("OPENROUTER_API_KEY") or ""

local function append_search(payload, include_content_type)
  local command = "curl -s -X POST https://openrouter.ai/api/v1/chat/completions"
    .. " -H " .. shell_quote("Authorization: Bearer " .. api_key)
  if include_content_type then
    command = command .. " -H 'Content-Type: application/json'"
  end
  command = command .. " -d " .. shell_quote(payload)
    .. " 2>/dev/null | jq -r '.choices[0].message.content // \"Keine Ergebnisse\"'"

  local result = capture(command)
  local output = io.open(output_file, "a")
  if output then
    output:write(result)
    output:close()
  end
end

append_search(json_payload("openai/gpt-5.4-mini", query, true), true)

local file_after_exa = io.open(output_file, "a")
if file_after_exa then
  file_after_exa:write("\n---\n")
  file_after_exa:write("## 2. Verifizierte Fakten (Perplexity)\n")
  file_after_exa:close()
end

append_search(json_payload("perplexity/sonar:online", query .. " troubleshooting", false), false)

local final_file = io.open(output_file, "a")
if final_file then
  final_file:write("\n")
  final_file:close()
end

print("Gespeichert in: " .. output_file)
