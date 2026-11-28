// abstraction-provenance: {"artifact_sha256": "b3fbfed14a17045dbe9a5d38bb90d8c9789e21fcdb0d8fb835d5165dd2c78d6f", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "fsharp"}
// serve_compare_transfer.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Diagnostics

let compareDir = "/home/openclaw/.openclaw/workspace/vscode/compare"
let transferDir = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
let hostIp = "152.53.145.65"
let port = "80"
let selfPath = Uri(System.Reflection.Assembly.GetExecutingAssembly().Location).LocalPath

let getFiles () =
    Directory.GetFiles(compareDir, "*", SearchOption.TopDirectoryOnly)
    |> Array.filter (fun f -> f <> selfPath)
    |> Array.sort

let files = getFiles ()

if Array.isEmpty files then
    printfn "Keine Dateien in %s gefunden." compareDir
    Environment.Exit 1

printfn ""
printfn "Bereitgestellte Dateien aus %s:" compareDir
for src in files do
    printfn "- %s" (Path.GetFileName src)

printfn ""
printfn "Copy/Paste auf anderem Gateway (Download nach %s):" transferDir
for src in files do
    let file = Path.GetFileName src
    printfn "curl -fL --retry 3 --connect-timeout 10 -o %s/%s http://%s:%s/%s" transferDir file hostIp port file

printfn ""
printfn "Server auf Port %s aktiv. Beenden mit STRG+C." port
printfn ""

// Starte HTTP-Server
Environment.CurrentDirectory <- compareDir
let psi = ProcessStartInfo("python3", sprintf "-m http.server %s --bind 0.0.0.0" port)
psi.UseShellExecute <- false
Process.Start(psi) |> ignore
