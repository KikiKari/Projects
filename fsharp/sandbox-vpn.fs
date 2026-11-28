// abstraction-provenance: {"artifact_sha256": "7e37c2e8f8786ec9e100f9760a6ff80facc8a8bf6d3fb056cbec8549c9b4064c", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "fsharp"}
// sandbox-vpn.sh — portiert nach fsharp
// Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.RegularExpressions
open System.Threading

// Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
// als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
// Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.
//
// Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
// userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
// Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.
//
// Aufruf: scripts/sandbox-vpn.sh   (idempotent; No-op ohne Auth-Key/tailscale)

let log (msg: string) = printfn "[sandbox-vpn] %s" msg

let readAuthKey () =
    let envPath = Path.Combine(Directory.GetCurrentDirectory(), ".env")
    if File.Exists(envPath) then
        let content = File.ReadAllText(envPath)
        let pattern = @"^TAILSCALE_AUTH_KEY=""(.*?)"""
        let m = Regex.Match(content, pattern, RegexOptions.Multiline)
        if m.Success then m.Groups.[1].Value else ""
    else ""

let runCommand (cmd: string) (args: string) =
    let psi = ProcessStartInfo(cmd, args)
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    psi.UseShellExecute <- false
    psi.CreateNoWindow <- true
    
    use proc = Process.Start(psi)
    proc.WaitForExit()
    proc.ExitCode = 0

let runCommandWithOutput (cmd: string) (args: string) =
    let psi = ProcessStartInfo(cmd, args)
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    psi.UseShellExecute <- false
    psi.CreateNoWindow <- true
    
    use proc = Process.Start(psi)
    let output = proc.StandardOutput.ReadToEnd()
    proc.WaitForExit()
    (proc.ExitCode, output)

let isTailscaleRunning () =
    try
        let (exitCode, _) = runCommandWithOutput "tailscale" "status"
        exitCode = 0
    with
    | _ -> false

let isSandboxInTailnet () =
    try
        let (exitCode, output) = runCommandWithOutput "tailscale" "status"
        exitCode = 0 && output.Contains("claude-sandbox")
    with
    | _ -> false

let getTailscaleIP () =
    try
        let (_, output) = runCommandWithOutput "tailscale" "ip -4"
        output.Split('\n') |> Array.tryHead |> Option.defaultValue ""
    with
    | _ -> ""

[<EntryPoint>]
let main _ =
    let key = readAuthKey()
    if String.IsNullOrEmpty(key) then
        log "kein TAILSCALE_AUTH_KEY in .env — überspringe VPN"
        0
    else
        // Prüfe ob tailscale installiert ist
        try
            if not (runCommand "which" "tailscale") then
                log "installiere Tailscale …"
                if not (runCommand "curl" "-fsSL https://tailscale.com/install.sh | sh >/dev/null 2>&1") then
                    log "WARNUNG: Tailscale-Install fehlgeschlagen"
                    0
                else
                    ()
        with
        | _ -> ()

        // tailscaled im userspace-Modus starten (SOCKS5 + HTTP-Proxy für Tailnet-Egress)
        if not (isTailscaleRunning()) then
            log "starte tailscaled (userspace, SOCKS5 localhost:1055) …"
            
            let psi = ProcessStartInfo("tailscaled")
            psi.Arguments <- "--tun=userspace-networking --socks5-server=localhost:1055 --outbound-http-proxy-listen=localhost:1056 --statedir=/var/lib/tailscale"
            psi.UseShellExecute <- false
            psi.RedirectStandardOutput <- true
            psi.RedirectStandardError <- true
            psi.CreateNoWindow <- true
            
            let _ = Process.Start(psi)
            Thread.Sleep(4000)

        // Ins Tailnet, mit Tailscale-SSH aktiviert
        if not (isSandboxInTailnet()) then
            log "tailscale up (hostname=claude-sandbox, --ssh) …"
            let success = runCommand "tailscale" $"up --authkey=\"%s{key}\" --hostname=claude-sandbox --ssh --accept-routes"
            if not success then
                log "WARNUNG: tailscale up fehlgeschlagen"
        else
            let _ = runCommand "tailscale" "set --ssh"
            ()

        if isTailscaleRunning() then
            let ip = getTailscaleIP()
            log $"im Tailnet: claude-sandbox %s{if String.IsNullOrEmpty(ip) then "?" else ip} · SSH aktiv · SOCKS5 localhost:1055"

        0
