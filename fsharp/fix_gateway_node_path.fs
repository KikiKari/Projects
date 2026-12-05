// abstraction-provenance: {"artifact_sha256": "78140e344229521641f53e0bb0a2a47bac13756e068a0add50571dcd5e79a080", "source_sha256": "04518825207cd6ef771c2d840daf0a025f3144f4e384f1d13b46e016570f59df", "target_language": "fsharp"}
// fix_gateway_node_path.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/fix_gateway_node_path.sh
// auch in: OpenClaw@gateway2:scripts/fix_gateway_node_path.sh
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Diagnostics

let servicePath = "/etc/systemd/system/openclaw-gateway.service"

// Backup der originalen Service-Datei
let timestamp = DateTime.Now.ToString("yyyyMMdd_HHmmss")
let backupPath = sprintf "%s.backup-%s" servicePath timestamp
File.Copy(servicePath, backupPath)

// Korrektur des Node.js Pfads in der Service-Datei
// Annahme: Node.js ist unter /usr/bin/node verfügbar (wie von 'which node' gezeigt)
let oldNodePath = "/home/openclaw/.nvm/versions/node/v22.22.2/bin/node"
let newNodePath = "/usr/bin/node"
let content = File.ReadAllText(servicePath)
let corrected = content.Replace(oldNodePath, newNodePath)
File.WriteAllText(servicePath, corrected)

// Hilfsfunktion zum Ausführen von Befehlen
let run (command: string) (args: string) =
    let psi = ProcessStartInfo(command, args)
    psi.UseShellExecute <- false
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    use p = Process.Start(psi)
    let stdout = p.StandardOutput.ReadToEnd()
    let stderr = p.StandardError.ReadToEnd()
    p.WaitForExit()
    stdout, stderr, p.ExitCode

// Service neu laden und neu starten
run "systemctl" "daemon-reload" |> ignore
run "systemctl" "restart openclaw-gateway" |> ignore

// Status prüfen
let statusOut, statusErr, _ = run "systemctl" "status openclaw-gateway --no-pager"
Console.Out.Write(statusOut)
if not (String.IsNullOrEmpty(statusErr)) then
    Console.Error.Write(statusErr)
