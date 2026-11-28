// abstraction-provenance: {"artifact_sha256": "77a60265653ccba48865c9aca95384cfc7aa7565050cf5686fdc2f21289202c1", "source_sha256": "f911bfbdbdc66c53e970ead9851f23e8c415a17f83d92cea3a53539f83a49ad2", "target_language": "fsharp"}
// spawn_agent.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:skills/sub-agents-utils/scripts/spawn_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Sub-Agent spawner - Einfache CLI für sessions_spawn

open System
open System.IO
open System.Text.Json
open FSharp.Core
open ArgumentParser

// WORKSPACE wird hier nicht benötigt da wir direkt auf das Modell zugreifen

// Verfügbare Modelle - hier simuliert durch eine Liste
let MODELS = ["openrouter/anthropic/claude-haiku-4.5"; "openai/gpt-4"; "google/gemini-pro"]

type OutputFormat = 
    | Tool 
    | Slash 
    | Json

type RunMode = 
    | Run 
    | Session

type ThinkingLevel = 
    | Low 
    | Medium 
    | High

type Config = {
    Task: string
    Label: string option
    Model: string option
    Thinking: ThinkingLevel option
    Timeout: int option
    Thread: bool
    Mode: RunMode
}

module SubAgentSpawner =
    let getSpawnConfig (task: string) (label: string option) (model: string option) (thinking: ThinkingLevel option) (timeout: int option) (thread: bool) (mode: RunMode) : Config =
        {
            Task = task
            Label = label
            Model = if model.IsSome && List.contains model.Value MODELS then model else None
            Thinking = thinking
            Timeout = timeout
            Thread = thread
            Mode = if thread && mode = Run then Session else mode
        }

    let printSpawnCommand (config: Config) =
        printfn "\n🛠️  Tool-Aufruf:"
        printfn "=================================================="
        printfn "sessions_spawn("
        printf $"    task=\"%s{config.Task}\"\n"
        match config.Label with
        | Some l -> printf $"    label=\"%s{l}\"\n"
        | None -> ()
        match config.Model with
        | Some m -> printf $"    model=\"%s{m}\"\n"
        | None -> ()
        match config.Thinking with
        | Some t -> printf $"    thinking=\"%A{t}\"\n"
        | None -> ()
        match config.Timeout with
        | Some t -> printf $"    runTimeoutSeconds=%d{t}\n"
        | None -> ()
        if config.Thread then
            printf "    thread=true\n"
            printf "    mode=\"session\"\n"
        else
            printf $"    mode=\"%A{config.Mode}\"\n"
        printfn ")"
        printfn "=================================================="

    let printSlashCommand (config: Config) =
        let label = defaultArg config.Label "agent"
        let cmd = $"/subagents spawn %s{label} \"%s{config.Task}\""
        let cmd = 
            match config.Model with
            | Some m -> cmd + $" --model %s{m}"
            | None -> cmd
        let cmd = 
            match config.Thinking with
            | Some t -> cmd + $" --thinking %A{t}"
            | None -> cmd
        printfn "\n💬 Slash Command:"
        printfn "=================================================="
        printfn "%s" cmd
        printfn "=================================================="

let serializeConfig (config: Config) : string =
    let options = JsonSerializerOptions(WriteIndented = true)
    JsonSerializer.Serialize(config, options)

let saveToFile (config: Config) =
    let label = defaultArg config.Label "spawn"
    let filename = Path.Combine("/tmp", $"subagent_%s{label}.json")
    let json = serializeConfig config
    File.WriteAllText(filename, json)
    printfn "💾 Gespeichert: %s" filename

let parseArgs () =
    let parser = ArgumentParser.Create<"task:string,label:string option,model:string option,thinking:string option,timeout:int option,thread:bool,mode:string option,output:string option">()
    parser.AddArgument("-t", "--task", required=true, help="Aufgabenbeschreibung")
    parser.AddArgument("-l", "--label", required=false, help="Optionaler Label")
    parser.AddArgument("-m", "--model", required=false, choices=MODELS, help="KI-Modell")
    parser.AddArgument("--thinking", required=false, choices=["low"; "medium"; "high"], help="Thinking Level")
    parser.AddArgument("--timeout", required=false, defaultValue=900, help="Timeout in Sekunden (default: 900)")
    parser.AddArgument("--thread", required=false, action=SetTrue, help="Thread-Binding aktivieren")
    parser.AddArgument("--mode", required=false, choices=["run"; "session"], defaultValue="run", help="Run mode")
    parser.AddArgument("-o", "--output", required=false, choices=["tool"; "slash"; "json"], defaultValue="tool", help="Output format")
    parser.Parse()

[<EntryPoint>]
let main argv =
    try
        let args = parseArgs()
        
        let thinkingLevel = 
            match args.thinking with
            | Some "low" -> Some Low
            | Some "medium" -> Some Medium
            | Some "high" -> Some High
            | _ -> None
            
        let mode = 
            match args.mode with
            | "session" -> Session
            | _ -> Run
            
        let config = SubAgentSpawner.getSpawnConfig 
                        args.task 
                        args.label 
                        args.model 
                        thinkingLevel 
                        (Some args.timeout) 
                        args.thread 
                        mode
        
        printfn "✅ Sub-Agent Konfiguration:"
        printfn "%s" (serializeConfig config)
        
        match args.output with
        | "tool" -> SubAgentSpawner.printSpawnCommand config
        | "slash" -> SubAgentSpawner.printSlashCommand config
        | "json" -> 
            printfn "\n📄 JSON:"
            printfn "%s" (serializeConfig config)
            saveToFile config
        | _ -> SubAgentSpawner.printSpawnCommand config
            
        0
    with
    | ex -> 
        eprintf "Fehler: %s" ex.Message
        1
