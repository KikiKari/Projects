#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "8bd91fd759f84527caefd3281d31a9c4df41ed14cb7fb87d7000a9cd4b27b06d", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "lua"}
-- update-nodes-report.js — portiert nach lua
-- Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
-- auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

local C = {
  green = "\27[32m",
  yellow = "\27[33m",
  red = "\27[31m",
  blue = "\27[34m",
  reset = "\27[0m"
}

local function run_command(command)
  local handle, err = io.popen(command, "r")
  if not handle then
    return nil, err or "could not start command"
  end

  local output = handle:read("*a")
  local ok, reason, code = handle:close()
  if not ok then
    return nil, string.format("command failed (%s%s)", tostring(reason or "exit"), code and " " .. tostring(code) or "")
  end

  return output
end

local function normalize_path(path)
  local parts = {}
  local absolute = path:sub(1, 1) == "/"

  for part in path:gmatch("[^/]+") do
    if part == ".." then
      if #parts > 0 and parts[#parts] ~= ".." then
        table.remove(parts)
      elseif not absolute then
        parts[#parts + 1] = part
      end
    elseif part ~= "." then
      parts[#parts + 1] = part
    end
  end

  local result = table.concat(parts, "/")
  if absolute then
    return "/" .. result
  end
  return result == "" and "." or result
end

local cwd = run_command("pwd")
if cwd then
  cwd = cwd:gsub("%s+$", "")
else
  cwd = "."
end

local script_path = arg and arg[0] or "update-nodes-report.lua"
if script_path:sub(1, 1) ~= "/" then
  script_path = cwd .. "/" .. script_path
end
script_path = normalize_path(script_path)

local script_dir = script_path:match("^(.*)/[^/]*$") or cwd
local dashboard_path = normalize_path(script_dir .. "/../dashboards/nodes-overview.md")

local JSON_NULL = {}

local function utf8_encode(codepoint)
  if codepoint <= 0x7F then
    return string.char(codepoint)
  elseif codepoint <= 0x7FF then
    return string.char(
      0xC0 + math.floor(codepoint / 0x40),
      0x80 + codepoint % 0x40
    )
  elseif codepoint <= 0xFFFF then
    return string.char(
      0xE0 + math.floor(codepoint / 0x1000),
      0x80 + math.floor(codepoint / 0x40) % 0x40,
      0x80 + codepoint % 0x40
    )
  end

  return string.char(
    0xF0 + math.floor(codepoint / 0x40000),
    0x80 + math.floor(codepoint / 0x1000) % 0x40,
    0x80 + math.floor(codepoint / 0x40) % 0x40,
    0x80 + codepoint % 0x40
  )
end

local function decode_json(text)
  local index = 1
  local length = #text

  local function skip_whitespace()
    while index <= length and text:sub(index, index):match("%s") do
      index = index + 1
    end
  end

  local function parse_string()
    index = index + 1
    local chunks = {}
    local chunk_start = index

    while index <= length do
      local byte = text:byte(index)

      if byte == 34 then
        chunks[#chunks + 1] = text:sub(chunk_start, index - 1)
        index = index + 1
        return table.concat(chunks)
      elseif byte == 92 then
        chunks[#chunks + 1] = text:sub(chunk_start, index - 1)
        index = index + 1

        local escape = text:sub(index, index)
        local replacements = {
          ['"'] = '"',
          ["\\"] = "\\",
          ["/"] = "/",
          b = "\b",
          f = "\f",
          n = "\n",
          r = "\r",
          t = "\t"
        }

        if replacements[escape] then
          chunks[#chunks + 1] = replacements[escape]
          index = index + 1
        elseif escape == "u" then
          local hex = text:sub(index + 1, index + 4)
          if #hex ~= 4 or not hex:match("^%x%x%x%x$") then
            error("Invalid Unicode escape in JSON")
          end

          local codepoint = tonumber(hex, 16)
          index = index + 5

          if codepoint >= 0xD800 and codepoint <= 0xDBFF
            and text:sub(index, index + 1) == "\\u" then
            local low_hex = text:sub(index + 2, index + 5)
            local low = tonumber(low_hex, 16)
            if low and low >= 0xDC00 and low <= 0xDFFF then
              codepoint = 0x10000 + (codepoint - 0xD800) * 0x400 + (low - 0xDC00)
              index = index + 6
            end
          end

          chunks[#chunks + 1] = utf8_encode(codepoint)
        else
          error("Invalid escape in JSON")
        end

        chunk_start = index
      elseif byte < 32 then
        error("Control character in JSON string")
      else
        index = index + 1
      end
    end

    error("Unterminated string in JSON")
  end

  local parse_value

  local function parse_number()
    local remainder = text:sub(index)
    local patterns = {
      "^%-?%d+%.%d+[eE][%+%-]?%d+",
      "^%-?%d+[eE][%+%-]?%d+",
      "^%-?%d+%.%d+",
      "^%-?%d+"
    }

    for _, pattern in ipairs(patterns) do
      local number = remainder:match(pattern)
      if number then
        index = index + #number
        return tonumber(number)
      end
    end

    error("Invalid number in JSON")
  end

  local function parse_array()
    index = index + 1
    skip_whitespace()
    local result = {}

    if text:sub(index, index) == "]" then
      index = index + 1
      return result
    end

    while true do
      result[#result + 1] = parse_value()
      skip_whitespace()
      local delimiter = text:sub(index, index)

      if delimiter == "]" then
        index = index + 1
        return result
      elseif delimiter == "," then
        index = index + 1
        skip_whitespace()
      else
        error("Expected ',' or ']' in JSON array")
      end
    end
  end

  local function parse_object()
    index = index + 1
    skip_whitespace()
    local result = {}

    if text:sub(index, index) == "}" then
      index = index + 1
      return result
    end

    while true do
      if text:sub(index, index) ~= '"' then
        error("Expected a string key in JSON object")
      end

      local key = parse_string()
      skip_whitespace()
      if text:sub(index, index) ~= ":" then
        error("Expected ':' in JSON object")
      end

      index = index + 1
      skip_whitespace()
      result[key] = parse_value()
      skip_whitespace()

      local delimiter = text:sub(index, index)
      if delimiter == "}" then
        index = index + 1
        return result
      elseif delimiter == "," then
        index = index + 1
        skip_whitespace()
      else
        error("Expected ',' or '}' in JSON object")
      end
    end
  end

  parse_value = function()
    skip_whitespace()
    local character = text:sub(index, index)

    if character == '"' then
      return parse_string()
    elseif character == "{" then
      return parse_object()
    elseif character == "[" then
      return parse_array()
    elseif character == "-" or character:match("%d") then
      return parse_number()
    elseif text:sub(index, index + 3) == "true" then
      index = index + 4
      return true
    elseif text:sub(index, index + 4) == "false" then
      index = index + 5
      return false
    elseif text:sub(index, index + 3) == "null" then
      index = index + 4
      return JSON_NULL
    end

    error("Unexpected token in JSON")
  end

  local value = parse_value()
  skip_whitespace()
  if index <= length then
    error("Unexpected trailing data in JSON")
  end

  return value
end

local function get_node_status()
  local output, command_error = run_command("openclaw nodes status --json")
  if not output then
    io.stderr:write(C.red, "❌ Fehler beim Abrufen des Node-Status:", C.reset, " ", tostring(command_error), "\n")
    return {}
  end

  local ok, result = pcall(decode_json, output)
  if not ok then
    io.stderr:write(C.red, "❌ Fehler beim Abrufen des Node-Status:", C.reset, " ", tostring(result), "\n")
    return {}
  end

  return result
end

local function format_berlin_time(timestamp)
  local output = run_command("TZ=Europe/Berlin date '+%d.%m.%Y, %H:%M:%S'")
  if output then
    return output:gsub("%s+$", "")
  end
  return os.date("%d.%m.%Y, %H:%M:%S", timestamp)
end

local function format_local_time(timestamp)
  local ok, result = pcall(os.date, "%d.%m.%Y, %H:%M:%S", timestamp)
  if ok then
    return result
  end
  return "Invalid Date"
end

local node_config = {
  { id = "1", name = "Gateway", os = "Ubuntu 22.04", ip = "152.53.145.65", wg = "10.10.0.1", tunnel = "–", mode = "Gateway" },
  { id = "2", name = "Netcup Server", os = "Ubuntu 22.04", ip = "78.46.123.10", wg = "10.10.0.2", tunnel = "–", mode = "Node" },
  { id = "3", name = "xNetX VPS", os = "Debian 11", ip = "5.45.105.20", wg = "–", tunnel = "Port 18794", mode = "Node" },
  { id = "4", name = "Webhosting", os = "Shared Linux", ip = "–", wg = "–", tunnel = "–", mode = "–" },
  { id = "5", name = "Redmi Note 11", os = "Android", ip = "–", wg = "10.10.0.5", tunnel = "–", mode = "Node" },
  { id = "6", name = "Lenovo (Win)", os = "Windows 11", ip = "–", wg = "–", tunnel = "–", mode = "Node" }
}

local function find_node(nodes, config)
  if type(nodes) ~= "table" then
    return nil
  end

  local first_name = config.name:match("^(%S+)") or config.name
  for _, node in ipairs(nodes) do
    if type(node) == "table" then
      if node.nodeId == config.id
        or (type(node.name) == "string" and node.name:find(first_name, 1, true)) then
        return node
      end
    end
  end

  return nil
end

local function update_dashboard(nodes)
  local now = format_berlin_time(os.time())
  local rows = {}

  for _, config in ipairs(node_config) do
    local node = find_node(nodes, config)
    local status_vpn = node and (node.status == "paired" and "✅" or "🔴") or "⚠️"
    local status_ssh = config.tunnel ~= "–" and "✅" or "❌"

    local ssh_key
    if config.id == "2" or config.id == "3" then
      ssh_key = "❌ (Pending)"
    elseif config.id == "1" then
      ssh_key = "Local (id_ed25519)"
    else
      ssh_key = "❌"
    end

    local last_check = "–"
    if node then
      local last_seen = tonumber(node.lastSeen)
      if last_seen then
        last_check = format_local_time(last_seen)
      else
        last_check = "Invalid Date"
      end
    end

    rows[#rows + 1] = string.format(
      "| %s    | %s | %s | %s | %s       | %s             | %s | %s | %s | %s | %s |",
      config.id,
      config.name,
      config.os,
      config.ip,
      config.mode,
      config.wg,
      config.tunnel,
      status_vpn,
      status_ssh,
      ssh_key,
      last_check
    )
  end

  local content = table.concat({
    "# Nodes Overview (Network Status)",
    "",
    "| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |",
    "|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|",
    table.concat(rows, "\n"),
    "",
    "> 💡 **Legende:** ",
    "> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes",
    "> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)",
    "> - **StatusVPN**: Verbunden über OpenClaw/WireGuard",
    "> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv",
    "> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist",
    "> - Letzter Stand: **" .. now .. " CET**",
    "",
    "*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*"
  }, "\n")

  local file, err = io.open(dashboard_path, "w")
  if not file then
    io.stderr:write(C.red, "❌ Fehler beim Schreiben der Datei:", C.reset, " ", tostring(err), "\n")
    return
  end

  local ok, write_error = file:write(content)
  local close_ok, close_error = file:close()
  if not ok or not close_ok then
    io.stderr:write(C.red, "❌ Fehler beim Schreiben der Datei:", C.reset, " ", tostring(write_error or close_error), "\n")
    return
  end

  io.stdout:write(C.green, "✅ Dashboard aktualisiert:", C.reset, " ", dashboard_path, "\n")
end

io.stdout:write(C.blue, "🔄 Aktualisiere Nodes-Übersicht...", C.reset, "\n")
local nodes = get_node_status()
update_dashboard(nodes)
