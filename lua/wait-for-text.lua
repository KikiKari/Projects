#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "e14050dc1f23b12ae591963fd61202dbeaa2362b29f866a4b14149a4577b636e", "source_sha256": "96bc42702f7353c32233c223d61dd11f2f99033267aeefac838aea8983a67735", "target_language": "lua"}
-- wait-for-text.sh — portiert nach lua
-- Quelle: shell, OpenClaw@gateway1:skills/tmux/scripts/wait-for-text.sh
-- auch in: OpenClaw@gateway2:skills/tmux/scripts/wait-for-text.sh
-- Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

local function usage()
  io.stdout:write([[Usage: wait-for-text.sh -t target -p pattern [options]

Poll a tmux pane for text and exit when found.

Options:
  -t, --target    tmux target (session:window.pane), required
  -p, --pattern   regex pattern to look for, required
  -F, --fixed     treat pattern as a fixed string (grep -F)
  -T, --timeout   seconds to wait (integer, default: 15)
  -i, --interval  poll interval in seconds (default: 0.5)
  -l, --lines     number of history lines to inspect (integer, default: 1000)
  -h, --help      show this help
]])
end

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function command_succeeded(command)
  local result = os.execute(command)
  if result == true then
    return true
  end
  return type(result) == "number" and result == 0
end

local target = ""
local pattern = ""
local grep_flag = "-E"
local timeout = "15"
local interval = "0.5"
local lines = "1000"

local i = 1
while i <= #arg do
  local option = arg[i]
  if option == "-t" or option == "--target" then
    target = arg[i + 1] or ""
    i = i + 2
  elseif option == "-p" or option == "--pattern" then
    pattern = arg[i + 1] or ""
    i = i + 2
  elseif option == "-F" or option == "--fixed" then
    grep_flag = "-F"
    i = i + 1
  elseif option == "-T" or option == "--timeout" then
    timeout = arg[i + 1] or ""
    i = i + 2
  elseif option == "-i" or option == "--interval" then
    interval = arg[i + 1] or ""
    i = i + 2
  elseif option == "-l" or option == "--lines" then
    lines = arg[i + 1] or ""
    i = i + 2
  elseif option == "-h" or option == "--help" then
    usage()
    os.exit(0)
  else
    io.stderr:write("Unknown option: ", option, "\n")
    usage()
    os.exit(1)
  end
end

if target == "" or pattern == "" then
  io.stderr:write("target and pattern are required\n")
  usage()
  os.exit(1)
end

if not timeout:match("^%d+$") then
  io.stderr:write("timeout must be an integer number of seconds\n")
  os.exit(1)
end

if not lines:match("^%d+$") then
  io.stderr:write("lines must be an integer\n")
  os.exit(1)
end

if not command_succeeded("command -v tmux >/dev/null 2>&1") then
  io.stderr:write("tmux not found in PATH\n")
  os.exit(1)
end

local temp_path = os.tmpname()
os.remove(temp_path)

local function finish(status)
  os.remove(temp_path)
  os.exit(status)
end

-- End time in epoch seconds (integer, good enough for polling).
local deadline = os.time() + (tonumber(timeout) or 0)

while true do
  -- -J joins wrapped lines, -S uses negative index to read last N lines.
  local capture_command = "tmux capture-pane -p -J -t "
    .. shell_quote(target)
    .. " -S "
    .. shell_quote("-" .. lines)
    .. " > "
    .. shell_quote(temp_path)
    .. " 2>/dev/null"
  command_succeeded(capture_command)

  local file = io.open(temp_path, "rb")
  local pane_text = ""
  if file then
    pane_text = file:read("*a") or ""
    file:close()
  end

  -- Command substitution in the shell removes all trailing newlines.
  pane_text = pane_text:gsub("\n+$", "")

  local output = io.open(temp_path, "wb")
  if output then
    output:write(pane_text, "\n")
    output:close()
  end

  local grep_command = "grep "
    .. grep_flag
    .. " -- "
    .. shell_quote(pattern)
    .. " "
    .. shell_quote(temp_path)
    .. " >/dev/null 2>&1"
  if command_succeeded(grep_command) then
    finish(0)
  end

  if os.time() >= deadline then
    io.stderr:write("Timed out after ", timeout, "s waiting for pattern: ", pattern, "\n")
    io.stderr:write("Last ", lines, " lines from ", target, ":\n")
    io.stderr:write(pane_text, "\n")
    finish(1)
  end

  if not command_succeeded("sleep " .. shell_quote(interval)) then
    finish(1)
  end
end
