// abstraction-provenance: {"artifact_sha256": "5e5664bfbb7facbec6c096beebbedface14af384fede3398ff1b703584892dc7", "source_sha256": "a26da3d1befb1a302d385e0a3c85117de3ec06543d5017cf1d706e7f0602be0f", "target_language": "fsharp"}
// spawn_agent.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

namespace SpawnAgent

open System
open System.IO
open System.Text.Json
open System.Collections.Generic
open System.CommandLine
open System.CommandLine.Invocation

type Config = {
    Task: string
    Label: string option
    Model: string option
    Thinking: string option
    RunTimeoutSeconds: int option
    Thread: bool option
    Mode: string option
}

module Helpers =
    let loadModels () : string list =
        let configPathEnv = Environment.GetEnvironmentVariable("OPENCLAW_CONFIG")
        let configPath = 
            if String.IsNullOrEmpty(configPathEnv) then 
                "/home/openclaw/.openclaw/openclaw.json" 
            else 
                configPathEnv
        
        try
            let configText = File.ReadAllText(configPath)
            let config = JsonSerializer.Deserialize<Dictionary<string, obj>>(configText)
            
            let agents = config.["agents"] :?> JsonElement
            let defaults = agents.GetProperty("defaults")
            let modelConfig = defaults.GetProperty("model")
            
            let primary = modelConfig.GetProperty("primary").GetString()
            let fallbacks = modelConfig.GetProperty("fallbacks") :?> JsonElement
            
            let candidates = seq {
                yield primary
                for fallback in fallbacks.EnumerateArray() do
                    if fallback.ValueKind = JsonValueKind.String then
                        yield fallback.GetString()
            }
            
            let models = 
                candidates
                |> Seq.filter (fun model -> 
                    not (String.IsNullOrEmpty(model)) && not (model.StartsWith("anthropic/")))
                |> Seq.distinct
                |> Seq.toList
                
            if List.isEmpty models then
                failwith $"Keine allgemein verfügbaren Modelle in {configPath}"
                
            models
        with
        | :? IOException as ex -> failwith $"Modellkonfiguration kann nicht geladen werden: {configPath}: {ex.Message}"
        | :? JsonException as ex -> failwith $"Modellkonfiguration kann nicht geladen werden: {configPath}: {ex.Message}"
        | :? KeyNotFoundException as ex -> failwith $"Modellkonfiguration kann nicht geladen werden: {configPath}: {ex.Message}"
        | :? InvalidOperationException as ex -> failwith $"Modellkonfiguration kann nicht geladen werden: {configPath}: {ex.Message}"

type SubAgentSpawner() =
    static member GetSpawnConfig(task: string, ?label: string, ?model: string, ?thinking: string, ?timeout: int, ?thread: bool, ?mode: string) : Config =
        let threadVal = defaultArg thread false
        let modeVal = defaultArg mode "run"
        
        {
            Task = task
            Label = label
            Model = if model.IsSome && List.contains model.Value (Helpers.loadModels()) then model else None
            Thinking = thinking
            RunTimeoutSeconds = timeout
            Thread = if threadVal then Some(true) else None
            Mode = if threadVal && modeVal = "run" then Some("session") else Some(modeVal)
        }
    
    static member PrintSpawnCommand(config: Config) =
        printfn "\n🛠️  Tool-Aufruf:"
        printfn "=================================================="
        printfn "sessions_spawn("
        printfn $"    task=\"{config.Task}\""
        config.Label |> Option.iter (fun l -> printfn $"    label=\"{l}\"")
        config.Model |> Option.iter (fun m -> printfn $"    model=\"{m}\"")
        config.Thinking |> Option.iter (fun t -> printfn $"    thinking=\"{t}\"")
        config.RunTimeoutSeconds |> Option.iter (fun t -> printfn $"    runTimeoutSeconds={t}")
        config.Thread |> Option.iter (fun t -> printfn $"    thread={t}")
        config.Mode |> Option.iter (fun m -> printfn $"    mode=\"{m}\"")
        printfn ")"
        printfn "=================================================="
    
    static member PrintSlashCommand(config: Config) =
        let task = config.Task
        let label = defaultArg config.Label "agent"
        let model = defaultArg config.Model ""
        
        let mutable cmd = $"/subagents spawn {label} \"{task}\""
        if not (String.IsNullOrEmpty(model)) then
            cmd <- cmd + $" --model {model}"
        config.Thinking |> Option.iter (fun thinking -> cmd <- cmd + $" --thinking {thinking}")
            
        printfn "\n💬 Slash Command:"
        printfn "=================================================="
        printfn $"{cmd}"
        printfn "=================================================="

[<EntryPoint>]
let main argv =
    let models = Helpers.loadModels()
    
    let rootCommand = RootCommand(Description = "Sub-Agent Spawn Helper")
    
    let taskOption = Option<string>("--task", alias = "-t", Description = "Aufgabenbeschreibung")
    taskOption.IsRequired <- true
    rootCommand.AddOption(taskOption)
    
    let labelOption = Option<string>("--label", alias = "-l", Description = "Optionaler Label")
    rootCommand.AddOption(labelOption)
    
    let modelOption = Option<string>("--model", alias = "-m", Description = "KI-Modell")
    modelOption.FromAmong(models |> List.toArray)
    rootCommand.AddOption(modelOption)
    
    let thinkingOption = Option<string>("--thinking", Description = "Thinking Level")
    thinkingOption.FromAmong([|"low"; "medium"; "high"|])
    rootCommand.AddOption(thinkingOption)
    
    let timeoutOption = Option<int>("--timeout", Description = "Timeout in Sekunden (default: 900)")
    timeoutOption.SetDefaultValue(900)
    rootCommand.AddOption(timeoutOption)
    
    let threadOption = Option<bool>("--thread", Description = "Thread-Binding aktivieren")
    threadOption.SetDefaultValue(false)
    rootCommand.AddOption(threadOption)
    
    let modeOption = Option<string>("--mode", Description = "Run mode")
    modeOption.SetDefaultValue("run")
    modeOption.FromAmong([|"run"; "session"|])
    rootCommand.AddOption(modeOption)
    
    let outputOption = Option<string>("--output", alias = "-o", Description = "Output format")
    outputOption.SetDefaultValue("tool")
    outputOption.FromAmong([|"tool"; "slash"; "json"|])
    rootCommand.AddOption(outputOption)
    
    rootCommand.SetHandler(fun task label model thinking timeout thread mode output ->
        let spawner = SubAgentSpawner()
        let config = spawner.GetSpawnConfig(
            task = task,
            ?label = label,
            ?model = model,
            ?thinking = thinking,
            ?timeout = Some timeout,
            ?thread = Some thread,
            ?mode = Some mode
        )
        
        printfn "✅ Sub-Agent Konfiguration:"
        let options = JsonSerializerOptions(WriteIndented = true)
        let json = JsonSerializer.Serialize(config, options)
        printfn $"{json}"
        
        match output with
        | "tool" -> SubAgentSpawner.PrintSpawnCommand(config)
        | "slash" -> SubAgentSpawner.PrintSlashCommand(config)
        | "json" ->
            printfn "\n📄 JSON:"
            printfn $"{json}"
            
            // Speichere als Datei
            let fileName = match config.Label with
                           | Some l -> $"subagent_{l}.json"
                           | None -> "subagent_spawn.json"
            let outputPath = Path.Combine(Path.GetTempPath(), fileName)
            File.WriteAllText(outputPath, json)
            printfn $"💾 Gespeichert: {outputPath}"
        | _ -> ()
    , taskOption, labelOption, modelOption, thinkingOption, timeoutOption, threadOption, modeOption, outputOption)
    
    rootCommand.Invoke(argv)
