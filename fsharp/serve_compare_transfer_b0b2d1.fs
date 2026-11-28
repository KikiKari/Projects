// abstraction-provenance: {"artifact_sha256": "bfa1b7d28c7f315b4d36db113f0bca28f21239705afa1bb578ed1b18a8acb794", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "fsharp"}
// serve_compare_transfer.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Diagnostics
open System.Net

let COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare"
let TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
let HOST_IP = "89.58.15.220"
let PORT = "80"
let SELF_PATH = Path.GetFullPath(System.Reflection.Assembly.GetEntryAssembly().Location)

let getFiles () =
    Directory.GetFiles(COMPARE_DIR, "*", SearchOption.TopDirectoryOnly)
    |> Array.filter (fun file -> file <> SELF_PATH)
    |> Array.sort

let files = getFiles ()

if Array.length files = 0 then
    printfn $"Keine Dateien in {COMPARE_DIR} gefunden."
    Environment.Exit 1

printfn ""
printfn $"Bereitgestellte Dateien aus {COMPARE_DIR}:"
for src in files do
    printfn $"- {Path.GetFileName(src)}"

printfn ""
printfn "Copy/Paste auf anderem Gateway (Download nach {TRANSFER_DIR}):"
for src in files do
    let file = Path.GetFileName(src)
    printfn $"curl -fL --retry 3 --connect-timeout 10 -o {TRANSFER_DIR}/{file} http://{HOST_IP}:{PORT}/{file}"

printfn ""
printfn $"Server auf Port {PORT} aktiv. Beenden mit STRG+C."
printfn ""

// Start HTTP server
let listener = new HttpListener()
listener.Prefixes.Add($"http://0.0.0.0:{PORT}/")
listener.Start()

printfn "Server gestartet. Drücken Sie STRG+C zum Beenden."

try
    while true do
        let context = listener.GetContext()
        let request = context.Request
        let response = context.Response
        
        try
            let filePath = Path.Combine(COMPARE_DIR, Uri.UnescapeDataString(request.Url.AbsolutePath.Substring(1)))
            
            if File.Exists(filePath) && filePath.StartsWith(COMPARE_DIR) then
                use fileStream = new FileStream(filePath, FileMode.Open, FileAccess.Read)
                response.ContentType = "application/octet-stream"
                response.ContentLength64 <- fileStream.Length
                fileStream.CopyTo(response.OutputStream)
            else
                response.StatusCode <- 404
        with
        | ex ->
            response.StatusCode <- 500
            printfn $"Fehler: {ex.Message}"
        finally
            response.Close()
with
| :? ThreadInterruptedException -> 
    listener.Stop()
    printfn "Server beendet."
| ex ->
    listener.Stop()
    printfn $"Unerwarteter Fehler: {ex.Message}"
