// abstraction-provenance: {"artifact_sha256": "aed46a7429e22665abd1d8fdd48c4f9a6cfcc590297223c15bd194769796b25d", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "fsharp"}
// setup-xvfb-node3.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Xvfb Setup für Node 3 (xNetX VPS)
// Erstellt: 2026-04-09
// Hinweis: Altes VNC-Setup wird entfernt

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
    proc.ExitCode

let runCommandIgnoreErrors (cmd: string) (args: string) =
    try
        ignore (runCommand cmd args)
    with _ -> ()

let writeFile (path: string) (content: string) =
    use writer = new StreamWriter(path)
    writer.Write(content)

[<EntryPoint>]
let main _ =
    Console.WriteLine("=== Xvfb + Chromium Setup für Node 3 ===")
    Console.WriteLine("=== Entferne altes VNC-Setup ===")

    // Altes VNC stoppen & entfernen (falls vorhanden)
    runCommandIgnoreErrors "sudo" "systemctl stop vncserver@*"
    runCommandIgnoreErrors "sudo" "systemctl disable vncserver@*"
    runCommandIgnoreErrors "sudo" "apt-get remove -y tightvncserver tigervnc-standalone-server"
    runCommandIgnoreErrors "sudo" "rm -rf ~/.vnc /tmp/.X11-unix/X*"

    Console.WriteLine("=== Installiere Xvfb + Chromium ===")

    // Update & Install
    ignore (runCommand "sudo" "apt-get update")
    ignore (runCommand "sudo" """apt-get install -y \
    xvfb \
    chromium \
    chromium-driver \
    fonts-liberation \
    libappindicator3-1 \
    libasound2 \
    libatk-bridge2.0-0 \
    libatk1.0-0 \
    libcups2 \
    libgtk-3-0 \
    libnspr4 \
    libnss3 \
    libxss1 \
    xdg-utils""")

    // Xvfb Systemd Service erstellen
    let serviceContent = """
[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
"""
    
    writeFile "/etc/systemd/system/xvfb.service" serviceContent

    // Service aktivieren
    ignore (runCommand "sudo" "systemctl daemon-reload")
    ignore (runCommand "sudo" "systemctl enable xvfb")
    ignore (runCommand "sudo" "systemctl start xvfb")

    Console.WriteLine("=== Xvfb läuft auf DISPLAY :99 ===")
    Console.WriteLine("Chromium Version:")
    
    try
        ignore (runCommand "chromium" "--version")
    with _ ->
        Console.WriteLine("Chromium nicht gefunden")

    Console.WriteLine("=== Setup abgeschlossen ===")
    Console.WriteLine("=== Altes VNC-Setup wurde entfernt ===")
    
    0
