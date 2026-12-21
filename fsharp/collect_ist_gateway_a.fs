// abstraction-provenance: {"artifact_sha256": "c4e3009653db0d788f1da8db626fab7f166bfdf069adc9a11ed2eeaa1d28e335", "source_sha256": "47064dbc7b32c01d57d42222f8cc3ac7caf9c8d82b98029dc5fc6ecb0d32f2c9", "target_language": "fsharp"}
// collect_ist_gateway_a.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@gateway1:scripts/collect_ist_gateway_a.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text

type CommandResult = {
    ExitCode: int
    Stdout: string
    Stderr: string
}

let run (command: string) (arguments: string list) =
    try
        let startInfo = ProcessStartInfo()
        startInfo.FileName <- command
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        for argument in arguments do
            startInfo.ArgumentList.Add(argument)

        use process = new Process()
        process.StartInfo <- startInfo
        process.Start() |> ignore
        let stdoutTask = process.StandardOutput.ReadToEndAsync()
        let stderrTask = process.StandardError.ReadToEndAsync()
        process.WaitForExit()
        {
            ExitCode = process.ExitCode
            Stdout = stdoutTask.GetAwaiter().GetResult()
            Stderr = stderrTask.GetAwaiter().GetResult()
        }
    with _ ->
        { ExitCode = 127; Stdout = ""; Stderr = "" }

let trimCommandOutput (value: string) =
    value.TrimEnd([| '\r'; '\n' |])

let commandOutput command arguments =
    (run command arguments).Stdout |> trimCommandOutput

let commandOutputOrFallback command arguments fallbackCommand fallbackArguments =
    let result = run command arguments
    if result.ExitCode = 0 then trimCommandOutput result.Stdout
    else commandOutput fallbackCommand fallbackArguments

let appendCommandOutput (builder: StringBuilder) command arguments =
    builder.Append((run command arguments).Stdout) |> ignore

let appendLine (builder: StringBuilder) (value: string) =
    builder.AppendLine(value) |> ignore

let ensureLineBreak (builder: StringBuilder) =
    if builder.Length > 0 && builder.[builder.Length - 1] <> '\n' then
        builder.AppendLine() |> ignore

let home = Environment.GetEnvironmentVariable("HOME")
if String.IsNullOrEmpty(home) then
    invalidOp "HOME is not set."

let baseDir = Path.Combine(home, ".openclaw")
let outDir = Path.Combine(baseDir, "workspace", "vscode")

let nowUtc = commandOutput "date" [ "-u"; "+%Y-%m-%dT%H:%M:%SZ" ]
let nowLocal = commandOutput "date" [ "+%Y-%m-%d %H:%M:%S %Z" ]
let timestamp = commandOutput "date" [ "+%Y%m%d-%H%M%S" ]

Directory.CreateDirectory(outDir) |> ignore

let istFile = Path.Combine(outDir, "IST-ZUSTAND_GATEWAY-A_NODE1.md")
let invFile = Path.Combine(outDir, "ARTEFAKT-INVENTAR_GATEWAY-A_NODE1.md")
let cfgFile = Path.Combine(outDir, "OPENCLAW-CONFIG-SNAPSHOT_GATEWAY-A_NODE1.md")
let envFile = Path.Combine(outDir, "ENV-STATUS_GATEWAY-A_NODE1.md")
let runFile = Path.Combine(outDir, "RUN-" + timestamp + ".md")

let openclawJson = Path.Combine(baseDir, "openclaw.json")
let envDot = Path.Combine(baseDir, ".env")
let envSystemd = Path.Combine(baseDir, "gateway.systemd.env")
let vscodeDir = Path.Combine(baseDir, ".vscode")
let pluginInstalls = Path.Combine(baseDir, "plugins", "installs.json")
let pluginSkills = Path.Combine(baseDir, "plugin-skills")

let hostnameFqdn = commandOutputOrFallback "hostname" [ "-f" ] "hostname" []
let hostnameShort = commandOutput "hostname" []
let architecture = commandOutput "uname" [ "-m" ]
let kernel = commandOutput "uname" [ "-r" ]

let osPretty =
    try
        File.ReadLines("/etc/os-release")
        |> Seq.tryFind (fun line -> line.StartsWith("PRETTY_NAME=", StringComparison.Ordinal))
        |> Option.map (fun line -> line.Substring("PRETTY_NAME=".Length).Replace("\"", ""))
        |> Option.defaultValue ""
    with _ ->
        ""

let ipv4All =
    let result = run "hostname" [ "-I" ]
    if result.ExitCode = 0 then
        result.Stdout.Split([| ' '; '\t'; '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries)
        |> String.concat " "
    else
        ""

let publicIp = commandOutput "curl" [ "-4"; "-s"; "--max-time"; "4"; "ifconfig.me" ]
let tailscaleIp =
    let result = run "tailscale" [ "ip"; "-4" ]
    if result.ExitCode = 0 then
        result.Stdout.Split([| '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries)
        |> Array.tryHead
        |> Option.defaultValue ""
    else
        ""

let openclawVersion = commandOutput "openclaw" [ "--version" ]
let nodeVersion = commandOutput "node" [ "-v" ]

let orNotFound value =
    if String.IsNullOrEmpty(value) then "(nicht ermittelt)" else value

let publicIp = orNotFound publicIp
let tailscaleIp = orNotFound tailscaleIp
let openclawVersion = orNotFound openclawVersion
let nodeVersion = orNotFound nodeVersion

let existsDescription path isDirectory =
    let exists = if isDirectory then Directory.Exists(path) else File.Exists(path)
    if exists then "vorhanden" else "fehlt"

let ist = StringBuilder()
appendLine ist "# IST-Zustand: Gateway A / Node 1"
appendLine ist ""
appendLine ist ("Stand (lokal): " + nowLocal + "  ")
appendLine ist ("Stand (UTC): " + nowUtc)
appendLine ist ""
appendLine ist "## 1) Identitaet & System"
appendLine ist ""
appendLine ist "- Gateway: **A**"
appendLine ist "- Node: **1**"
appendLine ist ("- Hostname (short): `" + hostnameShort + "`")
appendLine ist ("- Hostname (FQDN): `" + hostnameFqdn + "`")
appendLine ist ("- Architektur: `" + architecture + "`")
appendLine ist ("- Kernel: `" + kernel + "`")
appendLine ist ("- OS: `" + osPretty + "`")
appendLine ist ("- IPv4 (lokal): `" + ipv4All + "`")
appendLine ist ("- Public IPv4: `" + publicIp + "`")
appendLine ist ("- Tailscale IPv4: `" + tailscaleIp + "`")
appendLine ist ("- OpenClaw Version: `" + openclawVersion + "`")
appendLine ist ("- Node.js Version: `" + nodeVersion + "`")
appendLine ist ""
appendLine ist "## 2) Arbeitsverzeichnisse"
appendLine ist ""
appendLine ist ("- Basis: `" + baseDir + "`")
appendLine ist ("- Funktionell VSCode: `" + vscodeDir + "`")
appendLine ist ("- Workspace Doku: `" + outDir + "`")
appendLine ist ""
appendLine ist "## 3) Kernartefakte (Existenz)"
appendLine ist ""
appendLine ist ("- `" + openclawJson + "`: " + existsDescription openclawJson false)
appendLine ist ("- `" + envDot + "`: " + existsDescription envDot false)
appendLine ist ("- `" + envSystemd + "`: " + existsDescription envSystemd false)
appendLine ist ("- `" + pluginInstalls + "`: " + existsDescription pluginInstalls false)
appendLine ist ("- `" + pluginSkills + "`: " + existsDescription pluginSkills true)
File.WriteAllText(istFile, ist.ToString(), UTF8Encoding(false))

let inventory = StringBuilder()
appendLine inventory "# Artefakt-Inventar: Gateway A / Node 1"
appendLine inventory ""
appendLine inventory ("Stand: " + nowLocal)
appendLine inventory ""
appendLine inventory "## Top-Level in ~/.openclaw"
appendLine inventory ""
appendLine inventory "```text"
appendCommandOutput inventory "ls" [ "-1"; baseDir ]
appendLine inventory "```"
appendLine inventory ""
appendLine inventory "## ~/.openclaw/.vscode"
appendLine inventory ""
appendLine inventory "```text"
if Directory.Exists(vscodeDir) then
    appendCommandOutput inventory "ls" [ "-la"; vscodeDir ]
else
    appendLine inventory "(nicht vorhanden)"
appendLine inventory "```"
appendLine inventory ""
appendLine inventory "## plugin-skills/"
appendLine inventory ""
appendLine inventory "```text"
if Directory.Exists(pluginSkills) then
    appendCommandOutput inventory "ls" [ "-1"; pluginSkills ]
else
    appendLine inventory "(nicht vorhanden)"
appendLine inventory "```"
appendLine inventory ""
appendLine inventory "## openclaw.json Backups"
appendLine inventory ""
appendLine inventory "```text"
let backups =
    try
        Directory.GetFiles(baseDir, "openclaw.json.bak*")
        |> Array.sort
    with _ ->
        [||]
if backups.Length = 0 then
    appendLine inventory "(keine gefunden)"
else
    appendCommandOutput inventory "ls" (("-1") :: (Array.toList backups))
appendLine inventory "```"
File.WriteAllText(invFile, inventory.ToString(), UTF8Encoding(false))

let config = StringBuilder()
appendLine config "# OpenClaw Config Snapshot: Gateway A / Node 1"
appendLine config ""
appendLine config ("Stand: " + nowLocal)
appendLine config ""
appendLine config "## Schluesselpositionen (grep)"
appendLine config ""
appendLine config "```text"
if File.Exists(openclawJson) then
    let grepPattern = "\"gateway\"|\"session\"|\"dmScope\"|\"auth\"|\"secrets\"|\"tools\"|\"plugins\"|\"profile\"|\"alsoAllow\"|\"denyCommands\""
    appendCommandOutput config "grep" [ "-nE"; grepPattern; openclawJson ]
else
    appendLine config "openclaw.json fehlt"
appendLine config "```"
appendLine config ""
appendLine config "## Ausschnitt gateway/session/auth"
appendLine config ""
appendLine config "```json"
if File.Exists(openclawJson) then
    appendCommandOutput config "sed" [ "-n"; "580,780p"; openclawJson ]
else
    appendLine config "{ \"error\": \"openclaw.json fehlt\" }"
appendLine config "```"
File.WriteAllText(cfgFile, config.ToString(), UTF8Encoding(false))

let environment = StringBuilder()
appendLine environment "# ENV-Status: Gateway A / Node 1"
appendLine environment ""
appendLine environment ("Stand: " + nowLocal)
appendLine environment ""
appendLine environment "## Dateien"
appendLine environment ""
appendLine environment "```text"
appendCommandOutput environment "ls" [ "-la"; envDot; envSystemd ]
appendLine environment "```"
appendLine environment ""
appendLine environment "## .env (vollstaendig)"
appendLine environment ""
appendLine environment "```dotenv"
if File.Exists(envDot) then
    environment.Append(File.ReadAllText(envDot)) |> ignore
else
    appendLine environment "# .env fehlt"
ensureLineBreak environment
appendLine environment "```"
appendLine environment ""
appendLine environment "## gateway.systemd.env (vollstaendig)"
appendLine environment ""
appendLine environment "```dotenv"
if File.Exists(envSystemd) then
    environment.Append(File.ReadAllText(envSystemd)) |> ignore
else
    appendLine environment "# gateway.systemd.env fehlt"
ensureLineBreak environment
appendLine environment "```"
File.WriteAllText(envFile, environment.ToString(), UTF8Encoding(false))

let scriptPath =
    Environment.GetCommandLineArgs()
    |> Array.tryHead
    |> Option.defaultValue ""

let realScriptPath = commandOutput "realpath" [ scriptPath ]

let runLog = StringBuilder()
appendLine runLog "# Laufprotokoll Gateway A / Node 1"
appendLine runLog ""
appendLine runLog ("- Zeit (lokal): " + nowLocal)
appendLine runLog ("- Zeit (UTC): " + nowUtc)
appendLine runLog ("- Script: " + realScriptPath)
appendLine runLog ""
appendLine runLog "## Erzeugte Dateien"
appendLine runLog ""
appendLine runLog ("- " + Path.GetFileName(istFile))
appendLine runLog ("- " + Path.GetFileName(invFile))
appendLine runLog ("- " + Path.GetFileName(cfgFile))
appendLine runLog ("- " + Path.GetFileName(envFile))
File.WriteAllText(runFile, runLog.ToString(), UTF8Encoding(false))

printfn "OK: IST-Zustand erfasst."
let outputListing = run "ls" [ "-1"; outDir ]
for line in outputListing.Stdout.Split([| '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries) do
    printfn "- %s" line
