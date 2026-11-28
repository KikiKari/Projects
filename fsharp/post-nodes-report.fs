// abstraction-provenance: {"artifact_sha256": "8799a3c96f108f44cb8bd62e4a19ad925d17956e25832d434527a56d6dbc8a3a", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "fsharp"}
// post-nodes-report.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

module PostNodesReport

open System
open System.IO
open System.Diagnostics

// Pfade
let dashboardPath = Path.Combine(__SOURCE_DIRECTORY__, "../dashboards/nodes-overview.md")
let reportLog = Path.Combine(__SOURCE_DIRECTORY__, "../logs/nodes-report.log")

// Farbcodes
module C =
    let green = "\x1b[32m"
    let yellow = "\x1b[33m"
    let red = "\x1b[31m"
    let reset = "\x1b[0m"

let postReport () =
    let content =
        try
            File.ReadAllText(dashboardPath)
        with
        | ex ->
            Console.Error.WriteLine($"{C.red}❌ Fehler beim Lesen der Dashboard-Datei:{C.reset} {ex.Message}")
            Environment.Exit(1)
            "" // Dieser Wert wird nie verwendet, aber der Compiler braucht ihn

    // Nachricht über OpenClaw message senden
    let escapedContent = content.Replace("\"", "\\\"").Replace("\n", "\\n")
    let messageCmd = $"openclaw message send --target=main --message \"{escapedContent}\""

    try
        let startInfo = ProcessStartInfo("bash", $"-c \"{messageCmd}\"")
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        
        use proc = new Process()
        proc.StartInfo <- startInfo
        proc.Start() |> ignore
        
        let output = proc.StandardOutput.ReadToEnd()
        let error = proc.StandardError.ReadToEnd()
        proc.WaitForExit()
        
        if proc.ExitCode = 0 then
            Console.WriteLine($"{C.green}✅ Report erfolgreich im 'main'-Channel gepostet.{C.reset}")
            File.AppendAllText(reportLog, $"[{DateTime.UtcNow.ToString("o")}] Report posted.\n")
        else
            Console.Error.WriteLine($"{C.red}❌ Fehler beim Senden der Nachricht:{C.reset} {error}")
            File.AppendAllText(reportLog, $"[{DateTime.UtcNow.ToString("o")}] Failed to post: {error}\n")
    with
    | ex ->
        Console.Error.WriteLine($"{C.red}❌ Fehler beim Senden der Nachricht:{C.reset} {ex.Message}")
        File.AppendAllText(reportLog, $"[{DateTime.UtcNow.ToString("o")}] Failed to post: {ex.Message}\n")

// Hauptausführung
Console.WriteLine($"{C.yellow}📤 Sende Nodes-Übersicht in 'main'...{C.reset}")
postReport()
