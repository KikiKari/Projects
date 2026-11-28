// abstraction-provenance: {"artifact_sha256": "155e616100ea4ea9c48db7f8cbb442e150b1421bf412f92dce461b9344658764", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "fsharp"}
// setup-xvfb-node2.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Xvfb Setup für Node 2 (Netcup VPS)
// Erstellt: 2026-04-09

open System
open System.Diagnostics
open System.IO

let runCommand (cmd: string) (args: string) =
    let psi = ProcessStartInfo(cmd, args)
    psi.UseShellExecute <- false
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    use proc = Process.Start(psi)
    proc.WaitForExit()
    let output = proc.StandardOutput.ReadToEnd()
    let error = proc.StandardError.ReadToEnd()
    if proc.ExitCode <> 0 then
        failwith $"Command failed: {cmd} {args}\nError: {error}"
    output

let writeServiceFile () =
    let serviceContent = """
[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=openclaw
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
"""
    
    let fileName = "/etc/systemd/system/xvfb.service"
    use writer = new StreamWriter(fileName)
    writer.Write(serviceContent)

[<EntryPoint>]
let main _ =
    try
        printfn "=== Xvfb + Chromium Setup für Node 2 ==="
        
        // Update & Install
        runCommand "sudo" "apt-get update"
        runCommand "sudo" "apt-get install -y xvfb chromium-browser chromium-chromedriver fonts-liberation libappindicator3-1 libasound2 libatk-bridge2.0-0 libatk1.0-0 libcups2 libgtk-3-0 libnspr4 libnss3 libxss1 xdg-utils"
        
        // Xvfb Systemd Service erstellen
        writeServiceFile()
        
        // Service aktivieren
        runCommand "sudo" "systemctl daemon-reload"
        runCommand "sudo" "systemctl enable xvfb"
        runCommand "sudo" "systemctl start xvfb"
        
        printfn "=== Xvfb läuft auf DISPLAY :99 ==="
        printfn "Chromium Version:"
        
        try
            let version = runCommand "chromium-browser" "--version"
            printfn "%s" version
        with
        | _ -> printfn "Chromium nicht gefunden"
        
        printfn "=== Setup abgeschlossen ==="
        0
    with
    | ex ->
        eprintfn "Fehler beim Setup: %s" ex.Message
        1
