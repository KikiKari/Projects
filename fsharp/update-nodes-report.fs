// abstraction-provenance: {"artifact_sha256": "13a9b991a746a59f6f6a8c28aeef68bf2d01a326670a715a122c0076c097991f", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "fsharp"}
// update-nodes-report.js — portiert nach fsharp
// Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.Globalization
open System.IO
open System.Text.Json

// Pfade
let dashboardPath =
    Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, "../dashboards/nodes-overview.md"))

// Farbcodes für Konsole
let green = "\u001b[32m"
let yellow = "\u001b[33m"
let red = "\u001b[31m"
let blue = "\u001b[34m"
let reset = "\u001b[0m"

let getNodeStatus () =
    try
        use process = new Process()
        process.StartInfo.FileName <- "openclaw"
        process.StartInfo.UseShellExecute <- false
        process.StartInfo.RedirectStandardOutput <- true
        process.StartInfo.RedirectStandardError <- true
        process.StartInfo.ArgumentList.Add("nodes")
        process.StartInfo.ArgumentList.Add("status")
        process.StartInfo.ArgumentList.Add("--json")

        if not (process.Start()) then
            failwith "Der OpenClaw-Prozess konnte nicht gestartet werden."

        let outputTask = process.StandardOutput.ReadToEndAsync()
        let errorTask = process.StandardError.ReadToEndAsync()
        process.WaitForExit()

        let output = outputTask.Result
        let errorOutput = errorTask.Result

        if process.ExitCode <> 0 then
            failwith (sprintf "Command failed: openclaw nodes status --json\n%s" errorOutput)

        use document = JsonDocument.Parse(output)
        document.RootElement.Clone()
    with error ->
        Console.Error.WriteLine("{0}❌ Fehler beim Abrufen des Node-Status:{1} {2}", red, reset, error.Message)
        use document = JsonDocument.Parse("[]")
        document.RootElement.Clone()

type NodeConfig =
    {
        Id: string
        Name: string
        Os: string
        Ip: string
        Wg: string
        Tunnel: string
        Mode: string
    }

let nodeConfig =
    [
        { Id = "1"; Name = "Gateway"; Os = "Ubuntu 22.04"; Ip = "152.53.145.65"; Wg = "10.10.0.1"; Tunnel = "–"; Mode = "Gateway" }
        { Id = "2"; Name = "Netcup Server"; Os = "Ubuntu 22.04"; Ip = "78.46.123.10"; Wg = "10.10.0.2"; Tunnel = "–"; Mode = "Node" }
        { Id = "3"; Name = "xNetX VPS"; Os = "Debian 11"; Ip = "5.45.105.20"; Wg = "–"; Tunnel = "Port 18794"; Mode = "Node" }
        { Id = "4"; Name = "Webhosting"; Os = "Shared Linux"; Ip = "–"; Wg = "–"; Tunnel = "–"; Mode = "–" }
        { Id = "5"; Name = "Redmi Note 11"; Os = "Android"; Ip = "–"; Wg = "10.10.0.5"; Tunnel = "–"; Mode = "Node" }
        { Id = "6"; Name = "Lenovo (Win)"; Os = "Windows 11"; Ip = "–"; Wg = "–"; Tunnel = "–"; Mode = "Node" }
    ]

let tryGetProperty (element: JsonElement) (name: string) =
    if element.ValueKind = JsonValueKind.Object then
        let mutable value = Unchecked.defaultof<JsonElement>
        if element.TryGetProperty(name, &value) then Some value else None
    else
        None

let tryGetString = function
    | Some value when value.ValueKind = JsonValueKind.String -> Some(value.GetString())
    | _ -> None

let jsNumber = function
    | Some value ->
        match value.ValueKind with
        | JsonValueKind.Number ->
            let mutable number = 0.0
            if value.TryGetDouble(&number) then number else Double.NaN
        | JsonValueKind.String ->
            let text = value.GetString()
            if String.IsNullOrWhiteSpace(text) then
                0.0
            else
                let mutable number = 0.0
                if Double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, &number) then number
                else Double.NaN
        | JsonValueKind.True -> 1.0
        | JsonValueKind.False
        | JsonValueKind.Null -> 0.0
        | _ -> Double.NaN
    | None -> Double.NaN

let formatLastSeen (node: JsonElement) =
    let seconds = jsNumber (tryGetProperty node "lastSeen")
    let milliseconds = seconds * 1000.0

    if Double.IsNaN(milliseconds) || Double.IsInfinity(milliseconds) then
        "Invalid Date"
    else
        try
            let timestamp = int64 (Math.Truncate(milliseconds))
            DateTimeOffset
                .FromUnixTimeMilliseconds(timestamp)
                .ToLocalTime()
                .ToString("dd.MM.yyyy, HH:mm:ss", CultureInfo.GetCultureInfo("de-DE"))
        with _ ->
            "Invalid Date"

let updateDashboard (nodes: JsonElement) =
    let berlin = TimeZoneInfo.FindSystemTimeZoneById("Europe/Berlin")
    let now =
        TimeZoneInfo.ConvertTime(DateTimeOffset.UtcNow, berlin)
            .ToString("dd.MM.yyyy, HH:mm:ss", CultureInfo.GetCultureInfo("de-DE"))

    let rows =
        nodeConfig
        |> List.map (fun cfg ->
            let firstNamePart = cfg.Name.Split(' ')[0]

            let node =
                nodes.EnumerateArray()
                |> Seq.tryFind (fun candidate ->
                    let nodeId = tryGetString (tryGetProperty candidate "nodeId")
                    let name = tryGetString (tryGetProperty candidate "name")
                    nodeId = Some cfg.Id
                    || (name |> Option.exists (fun value -> value.Contains(firstNamePart))))

            let statusVpn =
                match node with
                | Some candidate when tryGetString (tryGetProperty candidate "status") = Some "paired" -> "✅"
                | Some _ -> "🔴"
                | None -> "⚠️"

            let statusSsh = if cfg.Tunnel <> "–" then "✅" else "❌"

            let sshKey =
                if cfg.Id = "2" || cfg.Id = "3" then "❌ (Pending)"
                elif cfg.Id = "1" then "Local (id_ed25519)"
                else "❌"

            let lastCheck =
                match node with
                | Some candidate -> formatLastSeen candidate
                | None -> "–"

            sprintf
                "| %s    | %s | %s | %s | %s       | %s             | %s | %s | %s | %s | %s |"
                cfg.Id cfg.Name cfg.Os cfg.Ip cfg.Mode cfg.Wg cfg.Tunnel statusVpn statusSsh sshKey lastCheck)

    let content =
        sprintf
            """# Nodes Overview (Network Status)

| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |
|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|
%s

> 💡 **Legende:** 
> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes
> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)
> - **StatusVPN**: Verbunden über OpenClaw/WireGuard
> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv
> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist
> - Letzter Stand: **%s CET**

*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*"""
            (String.concat "\n" rows)
            now

    try
        File.WriteAllText(dashboardPath, content)
        Console.WriteLine("{0}✅ Dashboard aktualisiert:{1} {2}", green, reset, dashboardPath)
    with error ->
        Console.Error.WriteLine("{0}❌ Fehler beim Schreiben der Datei:{1} {2}", red, reset, error.Message)

[<EntryPoint>]
let main _ =
    Console.WriteLine("{0}🔄 Aktualisiere Nodes-Übersicht...{1}", blue, reset)
    let nodes = getNodeStatus ()
    updateDashboard nodes
    0
