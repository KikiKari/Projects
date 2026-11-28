// abstraction-provenance: {"artifact_sha256": "e4e9476d87f7ebf5ce8de25b00a74dfecae63be3d366aff7b64dd7b18ee1248f", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "fsharp"}
// pplx-status.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Quick status of the codespace Perplexity daemon session.
open System
open System.IO
open System.Text.Json
open System.Diagnostics

let getConfigDir () =
    match Environment.GetEnvironmentVariable("PERPLEXITY_CONFIG_DIR") with
    | null -> Path.Combine(Environment.GetEnvironmentVariable("HOME"), ".perplexity-mcp")
    | dir -> dir

let getProfile () =
    match Environment.GetEnvironmentVariable("PERPLEXITY_PROFILE") with
    | null -> "codespace"
    | profile -> profile

let configDir = getConfigDir ()
let profile = getProfile ()
let statusFile = Path.Combine(configDir, "profiles", profile, "daemon-status.json")

if File.Exists(statusFile) then
    try
        let jsonContent = File.ReadAllText(statusFile)
        use jsonDocument = JsonDocument.Parse(jsonContent)
        use stream = Console.OpenStandardOutput()
        let options = JsonSerializerOptions(WriteIndented = true)
        JsonSerializer.Serialize(stream, jsonDocument.RootElement, options)
        Console.WriteLine()
    with
    | ex -> Console.Error.WriteLine($"Error parsing JSON: {ex.Message}")
else
    Console.WriteLine($"no daemon-status.json at {statusFile}")

Console.WriteLine("--- recent auth lines ---")

let logFile = Path.Combine(configDir, "daemon.log")
if File.Exists(logFile) then
    try
        let lines = 
            File.ReadAllLines(logFile)
            |> Array.filter (fun line -> 
                line.ToLower().Contains("authenticated as user") ||
                line.ToLower().Contains("account tier") ||
                line.ToLower().Contains("injected") && line.ToLower().Contains("cookies") ||
                line.ToLower().Contains("reinit requested") ||
                line.ToLower().Contains("not-logged-in"))
        
        let recentLines = 
            if lines.Length > 6 then 
                lines.[lines.Length - 6..]
            else 
                lines
        
        recentLines |> Array.iter Console.WriteLine
    with
    | _ -> ()
