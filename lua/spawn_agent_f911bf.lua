#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "79defbce94699ee52ccd62cdd9a92f6d45b00d579311a8a72d9fe688066963ef", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "lua"}
-- spawn_agent.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[
Sub-Agent spawner - Einfache CLI für sessions_spawn
]]

local WORKSPACE = "/home/openclaw/.openclaw/workspace"
package.path = package.path .. ";" .. WORKSPACE .. "/?.lua"

-- Simuliere configured_models und ModelConfigError
-- In echter Umgebung würden diese aus einem Modul kommen
local function configured_models()
    -- Beispielmodelle - in echter Anwendung dynamisch geladen
    return {
        ["openrouter/anthropic/claude-haiku-4.5"] = true,
        ["openai/gpt-4-turbo"] = true,
        ["mistral/mistral-large"] = true
    }
end

local MODELS = configured_models()

-- Hilfsfunktion zur JSON-Kodierung (vereinfacht)
local function json_encode(tbl)
    local result = {}
    local function encode(val)
        if type(val) == "table" then
            local t = {}
            for k, v in pairs(val) do
                table.insert(t, '"' .. tostring(k) .. '":' .. encode(v))
            end
            return "{" .. table.concat(t, ",") .. "}"
        elseif type(val) == "string" then
            return '"' .. val .. '"'
        else
            return tostring(val)
        end
    end
    return encode(tbl)
end

-- Hilfsfunktion zur Pretty-Print von Tabellen
local function pretty_print(tbl, indent)
    indent = indent or 0
    local spaces = string.rep(" ", indent)
    print(spaces .. "{")
    for k, v in pairs(tbl) do
        if type(v) == "table" then
            print(spaces .. "  " .. tostring(k) .. " = ")
            pretty_print(v, indent + 4)
        else
            print(spaces .. "  " .. tostring(k) .. " = " .. tostring(v))
        end
    end
    print(spaces .. "}")
end

local SubAgentSpawner = {}

function SubAgentSpawner.get_spawn_config(task, label, model, thinking, timeout, thread, mode)
    local config = {
        task = task
    }
    
    if label then
        config.label = label
    end
    if model and MODELS[model] then
        config.model = model
    end
    if thinking then
        config.thinking = thinking
    end
    if timeout then
        config.runTimeoutSeconds = timeout
    end
    if thread then
        config.thread = true
        if mode == "run" then
            config.mode = "session"  -- thread requires session mode
        end
    else
        config.mode = mode
    end
    
    return config
end

function SubAgentSpawner.print_spawn_command(config)
    print("\n🛠️  Tool-Aufruf:")
    print(string.rep("=", 50))
    print("sessions_spawn(")
    for key, value in pairs(config) do
        if type(value) == "string" then
            print('    ' .. key .. '="' .. value .. '"')
        else
            print('    ' .. key .. '=' .. tostring(value))
        end
    end
    print(")")
    print(string.rep("=", 50))
end

function SubAgentSpawner.print_slash_command(config)
    local task = config.task or ""
    local label = config.label or "agent"
    local model = config.model or ""
    
    local cmd = "/subagents spawn " .. label .. " \"" .. task .. "\""
    if model ~= "" then
        cmd = cmd .. " --model " .. model
    end
    if config.thinking then
        cmd = cmd .. " --thinking " .. config.thinking
    end
    
    print("\n💬 Slash Command:")
    print(string.rep("=", 50))
    print(cmd)
    print(string.rep("=", 50))
end

local function split(str, sep)
    local fields = {}
    local pattern = string.format("([^%s]+)", sep)
    str:gsub(pattern, function(c) fields[#fields+1] = c end)
    return fields
end

local function file_exists(name)
    local f = io.open(name, "r")
    if f ~= nil then
        io.close(f)
        return true
    else
        return false
    end
end

local function main()
    -- Vereinfachte Argumentverarbeitung
    -- In echter Anwendung würde man ein vollständiges ArgParse-ähnliches Modul verwenden
    local args = {
        task = nil,
        label = nil,
        model = nil,
        thinking = nil,
        timeout = 900,
        thread = false,
        mode = "run",
        output = "tool"
    }
    
    -- Parse command line arguments manually
    local i = 1
    while i <= #arg do
        local a = arg[i]
        if a == "--task" or a == "-t" then
            i = i + 1
            args.task = arg[i]
        elseif a == "--label" or a == "-l" then
            i = i + 1
            args.label = arg[i]
        elseif a == "--model" or a == "-m" then
            i = i + 1
            args.model = arg[i]
        elseif a == "--thinking" then
            i = i + 1
            args.thinking = arg[i]
        elseif a == "--timeout" then
            i = i + 1
            args.timeout = tonumber(arg[i])
        elseif a == "--thread" then
            args.thread = true
        elseif a == "--mode" then
            i = i + 1
            args.mode = arg[i]
        elseif a == "--output" or a == "-o" then
            i = i + 1
            args.output = arg[i]
        end
        i = i + 1
    end
    
    -- Prüfe ob task angegeben wurde
    if not args.task then
        print("Fehler: --task ist erforderlich")
        print("Verwendung: " .. arg[0] .. " --task <Aufgabe> [Optionen]")
        os.exit(1)
    end
    
    -- Prüfe ob model gültig ist
    if args.model and not MODELS[args.model] then
        print("Fehler: Ungültiges Modell '" .. args.model .. "'")
        print("Verfügbare Modelle:")
        for m in pairs(MODELS) do
            print("  " .. m)
        end
        os.exit(1)
    end
    
    local spawner = SubAgentSpawner
    local config = spawner.get_spawn_config(
        args.task,
        args.label,
        args.model,
        args.thinking,
        args.timeout,
        args.thread,
        args.mode
    )
    
    print("✅ Sub-Agent Konfiguration:")
    print(json_encode(config))
    
    if args.output == "tool" then
        spawner.print_spawn_command(config)
    elseif args.output == "slash" then
        spawner.print_slash_command(config)
    elseif args.output == "json" then
        print("\n📄 JSON:")
        print(json_encode(config))
        
        -- Speichere als Datei
        local label = config.label or "spawn"
        local output_file = "/tmp/subagent_" .. label .. ".json"
        local file = io.open(output_file, "w")
        if file then
            file:write(json_encode(config))
            file:close()
            print("💾 Gespeichert: " .. output_file)
        else
            print("❌ Fehler beim Speichern: " .. output_file)
        end
    end
end

main()
