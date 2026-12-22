// abstraction-provenance: {"artifact_sha256": "f31760e7063b4161549a0ae8380ab2e41c4e94a03ee78cc551e64ac162ec79cf", "source_sha256": "8cb73cb9ea3a2ccee09205fcea5d8d2e1f29c369b21a3dfcf948b8029436a339", "target_language": "fsharp"}
// node_health.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/node-health-monitor/scripts/node_health.py
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.Globalization
open System.IO

type NodeConfig =
    { Name: string
      Host: string
      User: string
      Critical: bool
      Optional: bool
      DiskWarning: int option
      SshKey: string option }

type Metrics =
    { Timestamp: string
      mutable Available: bool
      mutable Cpu: float option
      mutable Ram: float option
      mutable Disk: int option
      mutable Load: float option
      mutable GatewayStatus: string option }

type Alert =
    { Level: string
      Message: string }

type ProcessResult =
    { ExitCode: int
      Stdout: string
      Stderr: string }

let workspace = "/home/openclaw/.openclaw/workspace"
let logFile = Path.Combine(workspace, "logs/node-health.log")

let nodes =
    [ "node1",
      { Name = "Gateway"; Host = "localhost"; User = "openclaw"; Critical = true
        Optional = false; DiskWarning = None; SshKey = None }
      "node2",
      { Name = "Worker"; Host = "100.92.155.34"; User = "root"; Critical = false
        Optional = false; DiskWarning = None; SshKey = Some "~/.ssh/id_rsa" }
      "node3",
      { Name = "Relay"; Host = "185.242.xxx.xxx"; User = "root"; Critical = false
        Optional = false; DiskWarning = Some 85; SshKey = None }
      "node5",
      { Name = "Redmi"; Host = "192.168.1.x"; User = "openclaw"; Critical = false
        Optional = true; DiskWarning = None; SshKey = None } ]
    |> Map.ofList

let log message level =
    let timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture)
    let entry = $"[{timestamp}] [{level}] {message}"
    printfn "%s" entry
    Directory.CreateDirectory(Path.GetDirectoryName(logFile)) |> ignore
    File.AppendAllText(logFile, entry + Environment.NewLine)

let runProcess executable arguments timeoutMilliseconds =
    let startInfo = ProcessStartInfo()
    startInfo.FileName <- executable
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    startInfo.CreateNoWindow <- true

    for argument in arguments do
        startInfo.ArgumentList.Add(argument)

    use process = new Process()
    process.StartInfo <- startInfo

    if not (process.Start()) then
        failwith $"Could not start process: {executable}"

    let stdoutTask = process.StandardOutput.ReadToEndAsync()
    let stderrTask = process.StandardError.ReadToEndAsync()

    if timeoutMilliseconds > 0 && not (process.WaitForExit(timeoutMilliseconds)) then
        try
            process.Kill(true)
        with _ ->
            ()
        process.WaitForExit()
        raise (TimeoutException($"Process timed out: {executable}"))

    process.WaitForExit()

    { ExitCode = process.ExitCode
      Stdout = stdoutTask.GetAwaiter().GetResult()
      Stderr = stderrTask.GetAwaiter().GetResult() }

let checkPing host timeout =
    try
        let result =
            runProcess "ping" [ "-c"; "1"; "-W"; string timeout; host ] 0
        result.ExitCode = 0
    with _ ->
        false

let checkSsh nodeConfig =
    try
        let result =
            runProcess "ssh"
                [ "-o"; "ConnectTimeout=10"
                  "-o"; "BatchMode=yes"
                  $"{nodeConfig.User}@{nodeConfig.Host}"
                  "echo \"OK\"" ]
                0
        result.ExitCode = 0 && result.Stdout.Contains("OK")
    with _ ->
        false

let parseFloat value =
    Double.Parse(value, NumberStyles.Float, CultureInfo.InvariantCulture)

let getNodeMetrics nodeConfig =
    let timestamp =
        let now = DateTime.Now
        now.ToString("yyyy-MM-dd'T'HH:mm:ss.ffffff", CultureInfo.InvariantCulture)
            .TrimEnd('0')
            .TrimEnd('.')

    let metrics =
        { Timestamp = timestamp
          Available = false
          Cpu = None
          Ram = None
          Disk = None
          Load = None
          GatewayStatus = None }

    let remoteCommand =
        """        # CPU
        echo "CPU:$(top -bn1 | grep "Cpu(s)" | awk "{print \$2}" | cut -d"%" -f1)"

        # RAM
        echo "RAM:$(free | grep Mem | awk "{print (\$3/\$2) * 100.0}")"

        # Disk
        echo "DISK:$(df -h / | tail -1 | awk "{print \$5}" | tr -d "%")"

        # Load
        echo "LOAD:$(uptime | awk -F"load average:" "{print \$2}" | awk "{print \$1}" | tr -d ",")"

        # Gateway Status
        if command -v openclaw >/dev/null 2>&1; then
            systemctl is-active openclaw-gateway 2>/dev/null || echo "GATEWAY:inactive"
        fi"""

    try
        let result =
            runProcess "ssh"
                [ "-o"; "ConnectTimeout=10"
                  $"{nodeConfig.User}@{nodeConfig.Host}"
                  remoteCommand ]
                15000

        if result.ExitCode = 0 then
            metrics.Available <- true

            for line in result.Stdout.Trim().Split('\n') do
                let line = line.TrimEnd('\r')
                let separator = line.IndexOf(':')

                if separator >= 0 then
                    let key = line.Substring(0, separator)
                    let value = line.Substring(separator + 1)

                    match key with
                    | "CPU" -> metrics.Cpu <- Some(parseFloat value)
                    | "RAM" -> metrics.Ram <- Some(parseFloat value)
                    | "DISK" ->
                        metrics.Disk <- Some(Int32.Parse(value, CultureInfo.InvariantCulture))
                    | "LOAD" -> metrics.Load <- Some(parseFloat value)
                    | "GATEWAY" -> metrics.GatewayStatus <- Some value
                    | _ -> ()
    with
    | :? TimeoutException ->
        log $"SSH timeout for {nodeConfig.Name}" "WARN"
    | ex ->
        log $"Error checking {nodeConfig.Name}: {ex.Message}" "ERROR"

    metrics

let checkAlerts nodeConfig metrics =
    let alerts = ResizeArray<Alert>()

    if not metrics.Available then
        if not nodeConfig.Optional then
            alerts.Add(
                { Level = "CRITICAL"
                  Message = $"Node {nodeConfig.Name} nicht erreichbar!" }
            )
    else
        match metrics.Cpu with
        | Some cpu when cpu <> 0.0 && cpu > 90.0 ->
            alerts.Add(
                { Level = "WARNING"
                  Message = $"Node {nodeConfig.Name}: CPU bei {cpu.ToString("F1", CultureInfo.InvariantCulture)}%" }
            )
        | _ -> ()

        match metrics.Ram with
        | Some ram when ram <> 0.0 && ram > 90.0 ->
            alerts.Add(
                { Level = "WARNING"
                  Message = $"Node {nodeConfig.Name}: RAM bei {ram.ToString("F1", CultureInfo.InvariantCulture)}%" }
            )
        | _ -> ()

        match metrics.Disk with
        | Some disk when disk <> 0 && disk > (defaultArg nodeConfig.DiskWarning 85) ->
            let level = if disk > 95 then "CRITICAL" else "WARNING"
            alerts.Add(
                { Level = level
                  Message = $"Node {nodeConfig.Name}: Disk bei {disk}%" }
            )
        | _ -> ()

        if nodeConfig.Critical && metrics.GatewayStatus = Some "inactive" then
            alerts.Add(
                { Level = "CRITICAL"
                  Message = $"Node {nodeConfig.Name}: OpenClaw Gateway nicht aktiv!" }
            )

    alerts |> Seq.toList

let sendAlert alert =
    try
        let scriptPath =
            Path.Combine(workspace, "skills/channel-status-agent/scripts/channel_status.py")

        runProcess "python3"
            [ scriptPath
              "--type"; "alert"
              "--message"; $"{alert.Level}: {alert.Message}" ]
            0
        |> ignore

        log $"Alert sent: {alert.Message}" "INFO"
    with ex ->
        log $"Failed to send alert: {ex.Message}" "ERROR"

type Arguments =
    { Node: string
      Check: string
      Alert: bool }

let printUsage () =
    printfn "usage: node_health [--node NODE] [--check {ping,ssh,metrics,all}] [--alert]"
    printfn "Node Health Monitor"
    printfn "  --node NODE   Node ID oder \"all\""
    printfn "  --check CHECK"
    printfn "  --alert       Sende Alerts"
    printfn "  --help        Zeige diese Hilfe"

let parseArguments (argv: string array) =
    let mutable node = "all"
    let mutable check = "all"
    let mutable alert = false
    let mutable index = 0
    let mutable help = false

    while index < argv.Length do
        let argument = argv[index]

        let readValue optionName =
            if index + 1 >= argv.Length then
                raise (ArgumentException($"argument {optionName}: expected one argument"))
            index <- index + 1
            argv[index]

        if argument = "--help" || argument = "-h" then
            help <- true
        elif argument = "--alert" then
            alert <- true
        elif argument = "--node" then
            node <- readValue "--node"
        elif argument.StartsWith("--node=", StringComparison.Ordinal) then
            node <- argument.Substring("--node=".Length)
        elif argument = "--check" then
            check <- readValue "--check"
        elif argument.StartsWith("--check=", StringComparison.Ordinal) then
            check <- argument.Substring("--check=".Length)
        else
            raise (ArgumentException($"unrecognized arguments: {argument}"))

        index <- index + 1

    if not (Set.ofList [ "ping"; "ssh"; "metrics"; "all" ]).Contains(check) then
        raise (ArgumentException($"argument --check: invalid choice: '{check}' (choose from 'ping', 'ssh', 'metrics', 'all')"))

    (help, { Node = node; Check = check; Alert = alert })

[<EntryPoint>]
let main argv =
    try
        let help, args = parseArguments argv

        if help then
            printUsage()
            0
        else
            let nodesToCheck =
                if args.Node = "all" then
                    nodes |> Map.toList
                else
                    match Map.tryFind args.Node nodes with
                    | Some config -> [ args.Node, config ]
                    | None ->
                        log $"Unknown node: {args.Node}" "ERROR"
                        []

            if args.Node <> "all" && not (Map.containsKey args.Node nodes) then
                1
            else
                let allAlerts = ResizeArray<Alert>()

                for nodeId, nodeConfig in nodesToCheck do
                    log $"Checking {nodeConfig.Name} ({nodeId})" "INFO"

                    if args.Check = "ping" || args.Check = "all" then
                        if nodeConfig.Host <> "localhost" then
                            let pingOk = checkPing nodeConfig.Host 5
                            log $"  Ping: {(if pingOk then "OK" else "FAILED")}" "INFO"

                    if args.Check = "ssh" || args.Check = "all" then
                        let sshOk = checkSsh nodeConfig
                        log $"  SSH: {(if sshOk then "OK" else "FAILED")}" "INFO"

                    if args.Check = "metrics" || args.Check = "all" then
                        let metrics = getNodeMetrics nodeConfig

                        if metrics.Available then
                            let displayOptionalFloat label value =
                                match value with
                                | Some number when number <> 0.0 ->
                                    log $"  {label}: {number.ToString("F1", CultureInfo.InvariantCulture)}%" "INFO"
                                | _ -> log $"  {label}: N/A" "INFO"

                            displayOptionalFloat "CPU" metrics.Cpu
                            displayOptionalFloat "RAM" metrics.Ram

                            match metrics.Disk with
                            | Some disk when disk <> 0 -> log $"  Disk: {disk}%" "INFO"
                            | _ -> log "  Disk: N/A" "INFO"

                            match metrics.Load with
                            | Some load when load <> 0.0 ->
                                log $"  Load: {load.ToString(CultureInfo.InvariantCulture)}" "INFO"
                            | _ -> log "  Load: N/A" "INFO"
                        else
                            log "  Metrics: UNAVAILABLE" "INFO"

                        checkAlerts nodeConfig metrics |> List.iter allAlerts.Add

                if args.Alert && allAlerts.Count > 0 then
                    log $"\nSending {allAlerts.Count} alerts..." "INFO"
                    allAlerts |> Seq.iter sendAlert
                elif allAlerts.Count > 0 then
                    log $"\n{allAlerts.Count} alerts found (use --alert to send)" "INFO"
                else
                    log "\nAll nodes healthy!" "INFO"

                0
    with :? ArgumentException as ex ->
        eprintfn "node_health: error: %s" ex.Message
        eprintfn "Try 'node_health --help' for more information."
        2
