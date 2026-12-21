#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "eeb757903da52a1793bd1e01607aa63a4dc33525e7e073b3fbbcfbabf641dbbe", "source_sha256": "9411ee01f75190a7b3bf9f276fc6bb624d2c943629885c1ddfc9f71a0039070e", "target_language": "lua"}
-- gemini-ask.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway1:scripts/gemini-ask.js
-- auch in: OpenClaw@gateway2:scripts/gemini-ask.js
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

-- gemini-ask.lua - CLI tool for Google Gemini API
--
-- Usage:
--   lua gemini-ask.lua "Your question here"
--   echo "Your question" | lua gemini-ask.lua
--   lua gemini-ask.lua --file prompt.txt
--   lua gemini-ask.lua --model gemini-pro "Your question"
--
-- Environment:
--   GEMINI_API_KEY - Required API key
--   GEMINI_MODEL   - Optional default model (default: gemini-pro)

local DEFAULT_MODEL = os.getenv("GEMINI_MODEL")
if not DEFAULT_MODEL or DEFAULT_MODEL == "" then
  DEFAULT_MODEL = "gemini-pro"
end

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function url_encode(value)
  return (tostring(value):gsub("([^A-Za-z0-9%-_%.~])", function(char)
    return string.format("%%%02X", string.byte(char))
  end))
end

local function json_encode_string(value)
  local replacements = {
    ['"'] = '\\"',
    ['\\'] = '\\\\',
    ['\b'] = '\\b',
    ['\f'] = '\\f',
    ['\n'] = '\\n',
    ['\r'] = '\\r',
    ['\t'] = '\\t',
  }

  return '"' .. value:gsub('[%z\1-\31\\"]', function(char)
    return replacements[char] or string.format("\\u%04x", string.byte(char))
  end) .. '"'
end

local function encode_contents(contents)
  local encoded = {}
  for i, item in ipairs(contents) do
    encoded[i] = '{"role":' .. json_encode_string(item.role)
      .. ',"parts":[{"text":' .. json_encode_string(item.text) .. '}]}'
  end
  return "[" .. table.concat(encoded, ",") .. "]"
end

local function utf8_char(codepoint)
  if codepoint <= 0x7F then
    return string.char(codepoint)
  elseif codepoint <= 0x7FF then
    return string.char(
      0xC0 + math.floor(codepoint / 0x40),
      0x80 + (codepoint % 0x40)
    )
  elseif codepoint <= 0xFFFF then
    return string.char(
      0xE0 + math.floor(codepoint / 0x1000),
      0x80 + (math.floor(codepoint / 0x40) % 0x40),
      0x80 + (codepoint % 0x40)
    )
  end
  return string.char(
    0xF0 + math.floor(codepoint / 0x40000),
    0x80 + (math.floor(codepoint / 0x1000) % 0x40),
    0x80 + (math.floor(codepoint / 0x40) % 0x40),
    0x80 + (codepoint % 0x40)
  )
end

local function json_decode(source)
  local index = 1
  local length = #source
  local null_value = {}

  local function skip_whitespace()
    while index <= length and source:sub(index, index):match("%s") do
      index = index + 1
    end
  end

  local function parse_string()
    index = index + 1
    local chunks = {}
    local start = index

    while index <= length do
      local char = source:sub(index, index)
      if char == '"' then
        chunks[#chunks + 1] = source:sub(start, index - 1)
        index = index + 1
        return table.concat(chunks)
      elseif char == "\\" then
        chunks[#chunks + 1] = source:sub(start, index - 1)
        index = index + 1
        local escape = source:sub(index, index)
        local escapes = {
          ['"'] = '"',
          ["\\"] = "\\",
          ["/"] = "/",
          b = "\b",
          f = "\f",
          n = "\n",
          r = "\r",
          t = "\t",
        }

        if escapes[escape] then
          chunks[#chunks + 1] = escapes[escape]
          index = index + 1
        elseif escape == "u" then
          local hex = source:sub(index + 1, index + 4)
          local codepoint = tonumber(hex, 16)
          if not codepoint then
            error("Invalid Unicode escape in JSON")
          end
          index = index + 5

          if codepoint >= 0xD800 and codepoint <= 0xDBFF
              and source:sub(index, index + 1) == "\\u" then
            local low_hex = source:sub(index + 2, index + 5)
            local low = tonumber(low_hex, 16)
            if low and low >= 0xDC00 and low <= 0xDFFF then
              codepoint = 0x10000 + (codepoint - 0xD800) * 0x400 + (low - 0xDC00)
              index = index + 6
            end
          end

          chunks[#chunks + 1] = utf8_char(codepoint)
        else
          error("Invalid escape in JSON")
        end
        start = index
      else
        index = index + 1
      end
    end

    error("Unterminated string in JSON")
  end

  local parse_value

  local function parse_array()
    index = index + 1
    skip_whitespace()
    local array = {}

    if source:sub(index, index) == "]" then
      index = index + 1
      return array
    end

    while true do
      array[#array + 1] = parse_value()
      skip_whitespace()
      local char = source:sub(index, index)
      if char == "]" then
        index = index + 1
        return array
      elseif char ~= "," then
        error("Invalid JSON array")
      end
      index = index + 1
      skip_whitespace()
    end
  end

  local function parse_object()
    index = index + 1
    skip_whitespace()
    local object = {}

    if source:sub(index, index) == "}" then
      index = index + 1
      return object
    end

    while true do
      if source:sub(index, index) ~= '"' then
        error("Invalid JSON object key")
      end
      local key = parse_string()
      skip_whitespace()
      if source:sub(index, index) ~= ":" then
        error("Invalid JSON object")
      end
      index = index + 1
      skip_whitespace()
      object[key] = parse_value()
      skip_whitespace()

      local char = source:sub(index, index)
      if char == "}" then
        index = index + 1
        return object
      elseif char ~= "," then
        error("Invalid JSON object")
      end
      index = index + 1
      skip_whitespace()
    end
  end

  local function parse_number()
    local start = index
    if source:sub(index, index) == "-" then
      index = index + 1
    end

    if source:sub(index, index) == "0" then
      index = index + 1
    else
      if not source:sub(index, index):match("%d") then
        error("Invalid number in JSON")
      end
      while source:sub(index, index):match("%d") do
        index = index + 1
      end
    end

    if source:sub(index, index) == "." then
      index = index + 1
      if not source:sub(index, index):match("%d") then
        error("Invalid number in JSON")
      end
      while source:sub(index, index):match("%d") do
        index = index + 1
      end
    end

    local char = source:sub(index, index)
    if char == "e" or char == "E" then
      index = index + 1
      char = source:sub(index, index)
      if char == "+" or char == "-" then
        index = index + 1
      end
      if not source:sub(index, index):match("%d") then
        error("Invalid number in JSON")
      end
      while source:sub(index, index):match("%d") do
        index = index + 1
      end
    end

    local number = tonumber(source:sub(start, index - 1))
    if not number then
      error("Invalid number in JSON")
    end
    return number
  end

  parse_value = function()
    skip_whitespace()
    local char = source:sub(index, index)

    if char == '"' then
      return parse_string()
    elseif char == "{" then
      return parse_object()
    elseif char == "[" then
      return parse_array()
    elseif char == "-" or char:match("%d") then
      return parse_number()
    elseif source:sub(index, index + 3) == "true" then
      index = index + 4
      return true
    elseif source:sub(index, index + 4) == "false" then
      index = index + 5
      return false
    elseif source:sub(index, index + 3) == "null" then
      index = index + 4
      return null_value
    end

    error("Invalid JSON value")
  end

  local value = parse_value()
  skip_whitespace()
  if index <= length then
    error("Unexpected data after JSON value")
  end
  return value
end

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function is_stdin_tty()
  local result = os.execute("test -t 0 >/dev/null 2>&1")
  if type(result) == "boolean" then
    return result
  end
  return result == 0
end

local function find_option(args, long_name, short_name)
  for index, value in ipairs(args) do
    if value == long_name or value == short_name then
      return index
    end
  end
  return nil
end

local function remove_range(args, first, count)
  for _ = 1, count do
    table.remove(args, first)
  end
end

local function fail(message)
  io.stderr:write(message, "\n")
  os.exit(1)
end

local function main()
  local api_key = os.getenv("GEMINI_API_KEY")
  if not api_key or api_key == "" then
    fail("Error: GEMINI_API_KEY environment variable is required")
  end

  local args = {}
  for index = 1, #arg do
    args[index] = arg[index]
  end

  local model_name = DEFAULT_MODEL
  local model_index = find_option(args, "--model", "-m")
  if model_index and args[model_index + 1] then
    model_name = args[model_index + 1]
    remove_range(args, model_index, 2)
  end

  local system_prompt = ""
  local system_index = find_option(args, "--system", "-s")
  if system_index and args[system_index + 1] then
    system_prompt = args[system_index + 1]
    remove_range(args, system_index, 2)
  end

  local prompt = ""
  local file_index = find_option(args, "--file", "-f")
  if file_index then
    local file_path = args[file_index + 1]
    if not file_path then
      fail("Error: No file specified")
    end

    local file, open_error = io.open(file_path, "rb")
    if not file then
      fail("Error: " .. tostring(open_error))
    end
    prompt = file:read("*a")
    file:close()
    remove_range(args, file_index, 2)
  elseif #args > 0 then
    prompt = table.concat(args, " ")
  elseif not is_stdin_tty() then
    prompt = io.read("*a") or ""
  end

  if trim(prompt) == "" then
    io.stderr:write("Error: No prompt provided\n")
    io.stderr:write('Usage: gemini-ask "your question"\n')
    io.stderr:write('       gemini-ask --model gemini-pro "your question"\n')
    io.stderr:write('       echo "your question" | gemini-ask\n')
    os.exit(1)
  end

  local contents
  if system_prompt ~= "" then
    contents = {
      { role = "user", text = system_prompt },
      { role = "model", text = "Understood. I will follow that instruction." },
      { role = "user", text = prompt },
    }
  else
    contents = {
      { role = "user", text = prompt },
    }
  end

  local body = '{"contents":' .. encode_contents(contents)
    .. ',"generationConfig":{"maxOutputTokens":8192,"temperature":0.7,"topP":0.95}}'

  local url = "https://generativelanguage.googleapis.com/v1beta/models/"
    .. url_encode(model_name)
    .. ":generateContent?key="
    .. url_encode(api_key)

  local command = "curl -sS -w '\\n%{http_code}' --url "
    .. shell_quote(url)
    .. " -H 'Content-Type: application/json' --data-binary "
    .. shell_quote(body)
    .. " 2>/dev/null"

  local pipe, pipe_error = io.popen(command, "r")
  if not pipe then
    io.stderr:write("Error: ", tostring(pipe_error), "\n")
    os.exit(1)
  end

  local output = pipe:read("*a") or ""
  local close_ok = pipe:close()
  local response_body, status_code = output:match("^(.*)\n(%d%d%d)%s*$")

  if not response_body then
    local message = trim(output)
    if message == "" then
      message = "Request failed"
    end
    io.stderr:write("Error: ", message, "\n")
    os.exit(1)
  end

  local decoded_ok, response = pcall(json_decode, response_body)
  local error_message

  if not decoded_ok then
    error_message = "Invalid response from Gemini API"
  elseif tonumber(status_code) < 200 or tonumber(status_code) >= 300 then
    error_message = response.error and response.error.message
      or ("HTTP " .. status_code)
  else
    local candidates = response.candidates
    local candidate = candidates and candidates[1]
    local parts = candidate and candidate.content and candidate.content.parts
    local text_parts = {}

    if parts then
      for _, part in ipairs(parts) do
        if type(part.text) == "string" then
          text_parts[#text_parts + 1] = part.text
        end
      end
    end

    if #text_parts == 0 then
      error_message = response.promptFeedback and response.promptFeedback.blockReason
        and ("Candidate was blocked: " .. tostring(response.promptFeedback.blockReason))
        or "No text was returned by Gemini"
    else
      print(table.concat(text_parts))
      return
    end
  end

  io.stderr:write("Error: ", tostring(error_message), "\n")
  if tostring(error_message):find("API key", 1, true) then
    io.stderr:write("Make sure GEMINI_API_KEY is set correctly\n")
  end
  os.exit(1)
end

main()
