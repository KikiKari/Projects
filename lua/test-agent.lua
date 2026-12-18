#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "f5a425f04789ec4acb3ea376c007333f8584f4be2aba9b53c8d1958c7fcc8c77", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "lua"}
-- test-agent.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
-- auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
-- auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
-- auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
-- Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

local function die(msg)
  io.stderr:write(msg .. "\n")
  os.exit(1)
end

local function shell_quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function json_escape(s)
  local map = {
    ['"'] = '\\"',
    ['\\'] = '\\\\',
    ['\b'] = '\\b',
    ['\f'] = '\\f',
    ['\n'] = '\\n',
    ['\r'] = '\\r',
    ['\t'] = '\\t',
  }
  return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
    return map[c] or string.format('\\u%04x', c:byte())
  end) .. '"'
end

local api_key = os.getenv("PERPLEXITY_API_KEY")
if not api_key or api_key == "" then
  die("PERPLEXITY_API_KEY is required")
end

local default_prompt = "Compare recent open-source LLMs in terms of performance, licensing, and practical use."
local prompt = arg[1]
if not prompt or prompt == "" then
  prompt = default_prompt
end

local tmpdir = os.getenv("TMPDIR")
if not tmpdir or tmpdir == "" then
  tmpdir = "/tmp"
end
local out = tmpdir .. "/perplexity-agent-test.json"

local body = '{"preset":"fast-search","input":' .. json_escape(prompt) .. '}'
local body_file = os.tmpname()
local f = assert(io.open(body_file, "w"))
f:write(body)
f:close()

local cmd = string.format(
  "curl -sS -o %s -w '%%{http_code}' https://api.perplexity.ai/v1/agent -H %s -H 'Content-Type: application/json' -d @%s",
  shell_quote(out),
  shell_quote("Authorization: Bearer " .. api_key),
  shell_quote(body_file)
)

local handle, err = io.popen(cmd, "r")
if not handle then
  os.remove(body_file)
  die("Failed to run curl: " .. tostring(err))
end
local code = handle:read("*a")
local ok = handle:close()
os.remove(body_file)
if not ok then
  die("curl failed")
end
code = code:gsub("%s+$", "")

print("agent_http=" .. code)

local jq_filter = '{keys: keys, id:(.id // null), status:(.status // null), output_count:((.output // []) | length), error:(.error // null)}'
local jq_cmd = string.format("jq %s %s", shell_quote(jq_filter), shell_quote(out))
local jq_handle, jq_err = io.popen(jq_cmd, "r")
if not jq_handle then
  die("Failed to run jq: " .. tostring(jq_err))
end
local summary = jq_handle:read("*a")
local jq_ok = jq_handle:close()
if not jq_ok then
  die("jq failed")
end
io.write(summary)
