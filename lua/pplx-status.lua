#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "fe1334982c07aa28393dac52b7acd6ef2b26a4ca546c1d617233807c0f38c482", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "lua"}
-- pplx-status.sh — portiert nach lua
-- Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

-- Quick status of the codespace Perplexity daemon session.
local os = require("os")
local io = require("io")

local CFG = os.getenv("PERPLEXITY_CONFIG_DIR") or (os.getenv("HOME") .. "/.perplexity-mcp")
local PROFILE = os.getenv("PERPLEXITY_PROFILE") or "codespace"
local STAT = CFG .. "/profiles/" .. PROFILE .. "/daemon-status.json"

local function file_exists(path)
    local file = io.open(path, "r")
    if file then
        file:close()
        return true
    else
        return false
    end
end

local function read_file(path)
    local file = io.open(path, "r")
    if file then
        local content = file:read("*a")
        file:close()
        return content
    else
        return nil
    end
end

local function pretty_print_json(json_str)
    -- Simple indentation for JSON-like formatting
    local indent = 0
    for line in json_str:gmatch("[^\r\n]+") do
        if line:match("[{}%[%]]") then
            local closing = line:match("^%s*[}%]%]]")
            if closing then
                indent = indent - 2
            end
            print(string.rep(" ", indent) .. line)
            if not closing and line:match("[{%[]") then
                indent = indent + 2
            end
        else
            print(string.rep(" ", indent) .. line)
        end
    end
end

if file_exists(STAT) then
    local content = read_file(STAT)
    if content then
        pretty_print_json(content)
    else
        print("Failed to read " .. STAT)
    end
else
    print("no daemon-status.json at " .. STAT)
end

print("--- recent auth lines ---")

local log_path = CFG .. "/daemon.log"
local log_content = read_file(log_path)

if log_content then
    local lines = {}
    for line in log_content:gmatch("[^\r\n]+") do
        if line:lower():match("authenticated as user") or 
           line:lower():match("account tier") or 
           line:lower():match("injected .* cookies") or 
           line:lower():match("reinit requested") or 
           line:lower():match("not%-logged%-in") then
            table.insert(lines, line)
        end
    end
    
    -- Print last 6 matching lines
    local start_index = math.max(1, #lines - 5)
    for i = start_index, #lines do
        print(lines[i])
    end
end
