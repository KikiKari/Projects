// abstraction-provenance: {"artifact_sha256": "142086159107e67d42cb3716bdebc9523b09e10151065174b2e3ae928c7a1507", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "fsharp"}
// server-maintenance.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
// auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

module ServerMaintenance

open System
open System.Diagnostics
open System.Globalization
open System.IO

// Server Maintenance Script
// RAM: 8GB, Uhr: Europe/Berlin

let logPath = "/var/log/server-maintenance.log"
let date = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture)
let host = Environment.MachineName

// Farben für Terminal
let red = "\033[0;31m"
let green = "\033[0;32m"
let yellow = "\033[1;33m"
let nc = "\033[0m"

let appendToLog (text: string) =
    try
        File.AppendAllText(logPath, text)
    with ex ->
        eprintfn "tee: %s: %s" logPath ex.Message

let teeLine (line: string) =
    Console.Out.WriteLine(line)
    appendToLog (line + Environment.NewLine)

let teeRaw (text: string) =
    Console.Out.Write(text)
    appendToLog text

let logLine (message: string) =
    teeLine (sprintf "[%s] %s" date message)

let tryParseInt (value: string) =
    match Int32.TryParse(value.Trim()) with
    | true, number -> number
    | _ -> 0

let runShell (command: string) =
    let psi = ProcessStartInfo()
    psi.FileName <- "/bin/bash"
    psi.ArgumentList.Add("-c")
    psi.ArgumentList.Add(command)
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    psi.UseShellExecute <- false
    psi.CreateNoWindow <- true

    use p = new Process()
    p.StartInfo <- psi
