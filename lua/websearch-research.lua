#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "35071415920d2fcef0b183d5e5799f94b14d547c05d055580850fcb1e36ce1f9", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "lua"}
-- websearch-research.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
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
  return "'" .. value:gsub("'", "'\\''") .. "'"
end

local function command_output(command)
  local pipe = io.popen(command, "r")
  if not pipe then
    return ""
  end
  local result = pipe:read("*a") or ""
  pipe:close()
  return result:gsub("[\r\n]+$", "")
end

local function json_quote(value)
  return '"' .. value:gsub('[%z\1-\31\\"]', function(char)
    local escapes = {
      ['"'] = '\\"',
      ['\\'] = '\\\\',
      ['\b'] = '\\b',
      ['\f'] = '\\f',
      ['\n'] = '\\n',
      ['\r'] = '\\r',
      ['\t'] = '\\t',
    }
    return escapes[char] or string.format("\\u%04x", char:byte())
  end) .. '"'
end

os.execute("mkdir -p " .. shell_quote(output_dir))

local filename_timestamp = command_output("date +%Y%m%d_%H%M%S")
local output_file = output_dir .. "/incident_" .. filename_timestamp .. ".md"
local date_string = command_output("date")

local file = io.open(output_file, "w")
if file then
  file:write(
    "# Incident Research\n",
    "Datum: ", date_string, "\n",
    "Query: ", query, "\n",
    "\n",
    "## 1. Schnelle Recherche (EXA)\n"
  )
  file:close()
end

local api_key = os.getenv("OPENROUTER_API_KEY") or ""
local endpoint = "https://openrouter.ai/api/v1/chat/completions"
local jq_filter = shell_quote('.choices[0].message.content // "Keine Ergebnisse"')

local exa_payload = '{"model":"openai/gpt-5.6-terra","messages":[{"role":"user","content":'
  .. json_quote(query)
  .. '}],"plugins":[{"id":"web","engine":"exa","max_results":5}]}'

local exa_command = "curl -s -X POST " .. shell_quote(endpoint)
  .. " -H " .. shell_quote("Authorization: Bearer " .. api_key)
  .. " -H " .. shell_quote("Content-Type: application/json")
  .. " -d " .. shell_quote(exa_payload)
  .. " 2>/dev/null | jq -r " .. jq_filter
  .. " >> " .. shell_quote(output_file)

os.execute(exa_command)

local perplexity_payload = '{"model":"perplexity/sonar:online","messages":[{"role":"user","content":'
  .. json_quote(query .. " troubleshooting")
  .. '}]}'

local perplexity_command = "printf '\\n---\\n\\n## 2. Verifizierte Fakten (Perplexity)\\n' >> "
  .. shell_quote(output_file)
  .. " && curl -s -X POST " .. shell_quote(endpoint)
  .. " -H " .. shell_quote("Authorization: Bearer " .. api_key)
  .. " -d " .. shell_quote(perplexity_payload)
  .. " 2>/dev/null | jq -r " .. jq_filter
  .. " >> " .. shell_quote(output_file)
  .. " && printf '\\n' >> " .. shell_quote(output_file)

os.execute(perplexity_command)

io.write("Gespeichert in: ", output_file, "\n")
