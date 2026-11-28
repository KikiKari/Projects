// abstraction-provenance: {"artifact_sha256": "35d1bfd6d65290e82bf04ea8c3f00a75fbb88cc96cab1bbcb8172541afa3e72d", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "fsharp"}
// sync-local.sh — portiert nach fsharp
// Quelle: shell, Onboarding@main:scripts/sync-local.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.IO
open System.Text.RegularExpressions

let mutable branch = "claude/onboarding-persistent-sandbox-vjfmcx"
let mutable interval = 20
let mutable composeFile = "docker-compose.dev.yml"
let mutable once = false

let args = Environment.GetCommandLineArgs()[1..]
let mutable i = 0
while i < args.Length do
    match args.[i] with
    | "--branch" ->
        branch <- args.[i + 1]
        i <- i + 2
    | "--interval" ->
        interval <- int args.[i + 1]
        i <- i + 2
    | "--once" ->
        once <- true
        i <- i + 1
    | _ ->
        eprintfn "Unbekannte Option: %s" args.[i]
        exit 1

let scriptDir = Path.GetDirectoryName(System.Reflection.Assembly.GetExecutingAssembly().Location)
let rootDir = Path.Combine(scriptDir, "..")
Directory.SetCurrentDirectory(rootDir)

let log fmt = Printf.kprintf (fun s -> printfn "[%s] %s" (DateTime.Now.ToString("HH:mm:ss")) s) fmt

let compose (args: string) =
    let psi = ProcessStartInfo("docker", $"compose -f {composeFile} {args}")
    psi.UseShellExecute <- false
    psi.RedirectStandardError <- true
    let p = Process.Start(psi)
    p.WaitForExit()
    if p.ExitCode <> 0 then
        log "WARNUNG: docker compose %s fehlgeschlagen" args

let runGit args =
    let psi = ProcessStartInfo("git", args)
    psi.UseShellExecute <- false
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    let p = Process.Start(psi)
    p.WaitForExit()
    if p.ExitCode <> 0 then
        failwith $"git {args} failed"
    p.StandardOutput.ReadToEnd().Trim()

let current = runGit "rev-parse --abbrev-ref HEAD"
if current <> branch then
    log "Wechsle von '%s' auf '%s' …" current branch
    runGit $"fetch origin {branch}" |> ignore
    try
        runGit $"switch {branch}" |> ignore
    with _ ->
        runGit $"switch -c {branch} --track origin/{branch}" |> ignore

log "Sync aktiv: origin/%s -> %s (Intervall %ds, Compose: %s)" branch (Directory.GetCurrentDirectory()) interval composeFile

let rec syncLoop () =
    try
        runGit $"fetch origin {branch} --quiet" |> ignore
        let localRev = runGit "rev-parse HEAD"
        let remoteRev = runGit $"rev-parse origin/{branch}"
        if localRev <> remoteRev then
            try
                runGit $"merge-base --is-ancestor {localRev} {remoteRev}" |> ignore
                let changed = runGit $"diff --name-only {localRev}..{remoteRev}"
                runGit $"merge --ff-only {remoteRev} --quiet" |> ignore
                log "Aktualisiert %s -> %s (%d Datei(en))" (localRev.Substring(0, 7)) (remoteRev.Substring(0, 7)) (changed.Split('\n').Length)

                let changedLines = changed.Split('\n') |> Set.ofArray
                let needsNone = ref true

                if changedLines.Contains(composeFile) then
                    log "Compose-Datei geändert — erzeuge Dev-Stack neu …"
                    compose "up -d"
                    needsNone := false

                if changedLines |> Set.exists (fun f -> Regex.IsMatch(f, @"^backend/(Dockerfile|requirements.*\.txt)$")) then
                    log "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …"
                    compose "up -d --build backend"
                    needsNone := false

                if changedLines |> Set.exists (fun f -> Regex.IsMatch(f, @"^(package\.json|package-lock\.json)$")) then
                    log "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …"
                    compose "restart frontend"
                    needsNone := false

                if !needsNone then
                    log "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig."
            with _ ->
                log "ACHTUNG: Lokaler Stand von origin/%s abgewichen — kein automatischer Merge, bitte manuell auflösen." branch
    with ex ->
        log "Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in %ds" interval

    if not once then
        Threading.Thread.Sleep(interval * 1000)
        syncLoop ()

syncLoop ()
