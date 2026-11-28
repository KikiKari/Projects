// abstraction-provenance: {"artifact_sha256": "b2c41580fce783d6f7cf4c5c320dba39bf0e3c04285a03fea95ef66d4cdac844", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "fsharp"}
// pplx-refresh.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.Json
open System.Text.RegularExpressions

let exec cmd args =
    let psi = ProcessStartInfo(cmd, args)
    psi.UseShellExecute <- false
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    let proc = Process.Start(psi)
    let output = proc.StandardOutput.ReadToEnd()
    let error = proc.StandardError.ReadToEnd()
    proc.WaitForExit()
    if proc.ExitCode <> 0 then
        failwith $"Command failed: %s{cmd} %s{args}\n%s{error}"
    output.Trim()

let readFile path = File.ReadAllText(path).Trim()

let getEnvVar pid varName =
    try
        use p = Process.GetProcessById(pid)
        let env = p.StartInfo.EnvironmentVariables
        if env.Contains(varName) then Some(env.[varName]) else None
    with _ -> None

let inline (!!) x = x |> string |> int64

let refreshSession argv =
    let here = Path.GetDirectoryName(System.Reflection.Assembly.GetEntryAssembly().Location)
    let cfg = Environment.GetEnvironmentVariable("PERPLEXITY_CONFIG_DIR") |> Option.ofObj |> Option.defaultValue (Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".perplexity-mcp"))
    let profile = Environment.GetEnvironmentVariable("PERPLEXITY_PROFILE") |> Option.ofObj |> Option.defaultValue "codespace"
    let cookieFile = if Array.length argv > 0 then argv.[0] else Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "pplx-cookies.txt")

    if not (File.Exists(cookieFile)) || FileInfo(cookieFile).Length = 0L then
        eprintfn "✗ Cookie file empty/missing: %s" cookieFile
        eprintfn "  Export __Secure-next-auth.session-token from your local browser"
        eprintfn "  (DevTools → Application → Cookies → www.perplexity.ai) into that file."
        exit 1

    // 1. ensure the extension daemon has a usable browser (idempotent)
    let setupScript = Path.Combine(here, "pplx-setup.sh")
    exec "bash" setupScript |> ignore

    // 2. daemon pid + vault passphrase
    let lockFile = Path.Combine(cfg, "daemon.lock")
    if not (File.Exists(lockFile)) then
        eprintfn "✗ no daemon.lock at %s — is the extension running?" lockFile
        exit 1

    let lockData = JsonDocument.Parse(File.ReadAllText(lockFile)).RootElement
    let pid = lockData.GetProperty("pid").GetInt32()
    
    try
        Process.GetProcessById(pid) |> ignore
    with :? ArgumentException ->
        eprintfn "✗ daemon pid %d not running" pid
        exit 1

    let passOpt = 
        try
            let envBytes = File.ReadAllBytes($"/proc/%d{pid}/environ")
            let envStr = Text.Encoding.UTF8.GetString(envBytes).Replace("\0", "\n")
            envStr.Split('\n')
            |> Array.tryFind (fun line -> line.StartsWith("PERPLEXITY_VAULT_PASSPHRASE="))
            |> Option.map (fun line -> line.Substring("PERPLEXITY_VAULT_PASSPHRASE=".Length))
        with _ -> None

    match passOpt with
    | Some pass when not (String.IsNullOrEmpty(pass)) -> ()
    | _ -> 
        eprintfn "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env"
        exit 1
    let pass = passOpt.Value

    // 3. locate the perplexity-user-mcp dist
    let npmDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".npm", "_npx")
    let mutable dist = ""
    if Directory.Exists(npmDir) then
        try
            let dirs = Directory.GetDirectories(npmDir, "*perplexity-user-mcp*", SearchOption.AllDirectories)
            dist <- dirs |> Array.tryFind (fun d -> d.EndsWith("dist")) |> Option.defaultValue ""
        with _ -> ()

    if String.IsNullOrEmpty(dist) then
        try
            exec "npx" "-y perplexity-user-mcp --version" |> ignore
            let dirs = Directory.GetDirectories(npmDir, "*perplexity-user-mcp*", SearchOption.AllDirectories)
            dist <- dirs |> Array.tryFind (fun d -> d.EndsWith("dist")) |> Option.defaultValue ""
        with _ -> ()

    // 4. inject
    let injectScript = Path.Combine(here, "pplx-inject.mjs")
    let envVars = [
        "PERPLEXITY_VAULT_PASSPHRASE", pass
        "PERPLEXITY_CONFIG_DIR", cfg
        "PERPLEXITY_PROFILE", profile
        "PPLX_DIST", dist
    ]
    let psi = ProcessStartInfo("node", sprintf "\"%s\" \"%s\"" injectScript cookieFile)
    psi.UseShellExecute <- false
    for (k,v) in envVars do
        psi.Environment.[k] <- v
    let proc = Process.Start(psi)
    proc.WaitForExit()
    if proc.ExitCode <> 0 then
        failwith "Injection failed"

    // 5. trigger daemon reinit
    let reinitFile = Path.Combine(cfg, "profiles", profile, ".reinit")
    Directory.CreateDirectory(Path.GetDirectoryName(reinitFile)) |> ignore
    File.WriteAllText(reinitFile, DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString())
    printfn "→ reinit triggered, waiting for daemon..."

    // 6. verify
    let statFile = Path.Combine(cfg, "profiles", profile, "daemon-status.json")
    for i in 1..20 do
        System.Threading.Thread.Sleep(1500)
        try
            if File.Exists(statFile) then
                let statJson = JsonDocument.Parse(File.ReadAllText(statFile)).RootElement
                let auth = statJson.TryGetProperty("authenticated", &_) 
                           |> fun exists -> if exists then statJson.GetProperty("authenticated").GetBoolean() else false
                let tier = statJson.TryGetProperty("tier", &_) 
                           |> fun exists -> if exists then statJson.GetProperty("tier").GetString() else ""
                if auth then 
                    printfn "✅ authenticated — tier: %s" tier
                    exit 0
        with _ -> ()
    eprintfn "⚠️  not authenticated yet. Check: tail -20 %s/daemon.log" cfg
    exit 1

refreshSession <| Array.skip 1 Environment.GetCommandLineArgs()
