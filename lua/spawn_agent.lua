#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "e7646f0d5c339414fc04d16619ef922f5d7966edaa87cd099e9bbdb43e290a3a", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "lua"}
-- spawn_agent.py — portiert nach lua
-- Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

--[[
Sub-Agent spawner - Einfache CLI für sessions_spawn
]]

local json = require("cjson")
local argparse = require("argparse")

-- Hilfsfunktion zum Lesen von Dateien
local function read_file(path)
    local file = io.open(path, "r")
    if not file then
        return nil
    end
    local content = file:read("*a")
    file:close()
    return content
end

-- Hilfsfunktion zum Entfernen von Duplikaten aus einer Liste
local function unique_list(list)
    local seen = {}
    local result = {}
    for _, v in ipairs(list) do
        if not seen[v] then
            seen[v] = true
            table.insert(result, v)
        end
    end
    return result
end

local function load_models()
    local config_path = os.getenv("OPENCLAW_CONFIG") or "/home/openclaw/.openclaw/openclaw.json"
    local content = read_file(config_path)
    if not content then
        error("Modellkonfiguration kann nicht geladen werden: " .. config_path .. ": Datei nicht gefunden")
    end
    
    local status, config = pcall(json.decode, content)
    if not status then
        error("Modellkonfiguration kann nicht geladen werden: " .. config_path .. ": " .. config)
    end
    
    local model_config = config.agents.defaults.model
    if not model_config then
        error("Modellkonfiguration kann nicht geladen werden: " .. config_path .. ": agents.defaults.model fehlt")
    end
    
    local candidates = {model_config.primary}
    if model_config.fallbacks then
        for _, fallback in ipairs(model_config.fallbacks) do
            table.insert(candidates, fallback)
        end
    end
    
    local models = {}
    for _, model in ipairs(candidates) do
        if type(model) == "string" and model ~= "" and not string.match(model, "^anthropic/") then
            table.insert(models, model)
        end
    end
    
    models = unique_list(models)
    
    if #models == 0 then
        error("Keine allgemein verfügbaren Modelle in " .. config_path)
    end
    
    return models
end

local MODELS = load_models()

local SubAgentSpawner = {}

function SubAgentSpawner.get_spawn_config(task, label, model, thinking, timeout, thread, mode)
    local config = {
        task = task
    }
    
    if label then
        config.label = label
    end
    if model and model ~= "" then
        for _, m in ipairs(MODELS) do
            if m == model then
                config.model = model
                break
            end
        end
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
            print(string.format('    %s="%s"', key, value))
        else
            print(string.format('    %s=%s', key, tostring(value)))
        end
    end
    print(")")
    print(string.rep("=", 50))
end

function SubAgentSpawner.print_slash_command(config)
    local task = config.task or ""
    local label = config.label or "agent"
    local model = config.model or ""
    
    local cmd = string.format("/subagents spawn %s \"%s\"", label, task)
    if model ~= "" then
        cmd = cmd .. string.format(" --model %s", model)
    end
    if config.thinking then
        cmd = cmd .. string.format(" --thinking %s", config.thinking)
    end
    
    print("\n💬 Slash Command:")
    print(string.rep("=", 50))
    print(cmd)
    print(string.rep("=", 50))
end

local function main()
    local parser = argparse.ArgumentParser({
        description = "Sub-Agent Spawn Helper",
        epilog = [[
Beispiele:
  ]] .. arg[0] .. [[ -t "Analyze logs" 
  ]] .. arg[0] .. [[ -t "Code review" -m openai/gpt-5.6-sol --timeout 1800
  ]] .. arg[0] .. [[ -t "Batch process" -l "batch-worker" --thread
        ]]
    })
    
    parser:add_argument("--task", "-t", {required = true, help = "Aufgabenbeschreibung"})
    parser:add_argument("--label", "-l", {help = "Optionaler Label"})
    parser:add_argument("--model", "-m", {choices = MODELS, help = "KI-Modell"})
    parser:add_argument("--thinking", {choices = {"low", "medium", "high"}, help = "Thinking Level"})
    parser:add_argument("--timeout", {type = "number", default = 900, help = "Timeout in Sekunden (default: 900)"})
    parser:add_argument("--thread", {action = "store_true", help = "Thread-Binding aktivieren"})
    parser:add_argument("--mode", {choices = {"run", "session"}, default = "run", help = "Run mode"})
    parser:add_argument("--output", "-o", {choices = {"tool", "slash", "json"}, default = "tool", help = "Output format"})
    
    local args = parser:parse_args()
    
    local config = SubAgentSpawner.get_spawn_config(
        args.task,
        args.label,
        args.model,
        args.thinking,
        args.timeout,
        args.thread,
        args.mode
    )
    
    print("✅ Sub-Agent Konfiguration:")
    print(json.encode(config, {indent = true}))
    
    if args.output == "tool" then
        SubAgentSpawner.print_spawn_command(config)
    elseif args.output == "slash" then
        SubAgentSpawner.print_slash_command(config)
    elseif args.output == "json" then
        print("\n📄 JSON:")
        print(json.encode(config))
        
        -- Speichere als Datei
        local label = config.label or "spawn"
        local output_file = "/tmp/subagent_" .. label .. ".json"
        local file = io.open(output_file, "w")
        if file then
            file:write(json.encode(config, {indent = true}))
            file:close()
            print("💾 Gespeichert: " .. output_file)
        else
            print("❌ Fehler beim Speichern: " .. output_file)
        end
    end
end

main()
