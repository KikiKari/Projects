// abstraction-provenance: {"artifact_sha256": "7db095b6bdf5d19c90203019f2c75fb024269c202f9e0b885a0ee6f6e91c0c34", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "fsharp"}
// sync-local.ps1 — portiert nach fsharp
// Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// SYNOPSIS
//   Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.
//
// DESCRIPTION
//   Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
//   der Diff, was nötig ist:
//     - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
//     - package.json / package-lock.json  -> Frontend-Container neu starten
//                                            (Entrypoint installiert Dependencies nur
//                                            bei geändertem Lockfile-Hash nach)
//     - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
//     - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
//   Es wird nie „blind" der ganze Branch neu gebaut.

open System
open System.Diagnostics
open System.IO
open System.Text.RegularExpressions

let mutable branch = "claude/onboarding-persistent-sandbox-vjfmcx"
let mutable intervalSeconds = 20
let mutable composeFile = "docker-compose.dev.yml"
let mutable once = false

let args = Environment.GetCommandLineArgs()
for i = 0 to args.Length - 1 do
    match args.[i] with
    | "-Branch" when i + 1 < args.Length -> branch <- args.[i + 1]
    | "-IntervalSeconds" when i + 1 < args.Length -> intervalSeconds <- int args.[i + 1]
    | "-ComposeFile" when i + 1 < args.Length -> composeFile <- args.[i + 1]
    | "-Once" -> once <- true
    | _ -> ()

let repoRoot = Path.GetDirectoryName(Path.GetDirectoryName(System.Reflection.Assembly.GetEntryAssembly().Location))
Directory.SetCurrentDirectory(repoRoot)

let log msg =
    printfn "[%s] %s" (DateTime.Now.ToString("HH:mm:ss")) msg

let invokeCompose (composeArgs: string[]) =
    let startInfo = ProcessStartInfo("docker", $"compose -f {composeFile} {String.Join(" ", composeArgs)}")
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    
    use proc = Process.Start(startInfo)
    proc.WaitForExit()
    
    if proc.ExitCode <> 0 then 
        log $"WARNUNG: docker compose {String.Join(" ", composeArgs)} fehlgeschlagen (Exit {proc.ExitCode})"

// Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
let getCurrentBranch() =
    let startInfo = ProcessStartInfo("git", "rev-parse --abbrev-ref HEAD")
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    
    use proc = Process.Start(startInfo)
    proc.WaitForExit()
    proc.StandardOutput.ReadToEnd().Trim()

let current = getCurrentBranch()
if current <> branch then
    log $"Wechsle von '{current}' auf '{branch}' …"
    
    let fetchInfo = ProcessStartInfo("git", $"fetch origin {branch}")
    fetchInfo.UseShellExecute <- false
    use fetchProc = Process.Start(fetchInfo)
    fetchProc.WaitForExit()
    
    let switchInfo = ProcessStartInfo("git", $"switch {branch}")
    switchInfo.UseShellExecute <- false
    switchInfo.RedirectStandardOutput <- true
    switchInfo.RedirectStandardError <- true
    
    use switchProc = Process.Start(switchInfo)
    switchProc.WaitForExit()
    
    if switchProc.ExitCode <> 0 then
        let createInfo = ProcessStartInfo("git", $"switch -c {branch} --track \"origin/{branch}\"")
        createInfo.UseShellExecute <- false
        use createProc = Process.Start(createInfo)
        createProc.WaitForExit()
        
        if createProc.ExitCode <> 0 then
            failwith $"Branch '{branch}' konnte nicht ausgecheckt werden."

log $"Sync aktiv: origin/{branch} -> {repoRoot} (Intervall {intervalSeconds}s, Compose: {composeFile})"

let rec syncLoop() =
    async {
        let fetchInfo = ProcessStartInfo("git", $"fetch origin {branch} --quiet")
        fetchInfo.UseShellExecute <- false
        fetchInfo.RedirectStandardOutput <- true
        fetchInfo.RedirectStandardError <- true
        
        use fetchProc = Process.Start(fetchInfo)
        fetchProc.WaitForExit()
        
        if fetchProc.ExitCode <> 0 then
            log $"Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in {intervalSeconds}s"
        else
            // Get local and remote commit hashes
            let getCommitHash cmd =
                let startInfo = ProcessStartInfo("git", cmd)
                startInfo.UseShellExecute <- false
                startInfo.RedirectStandardOutput <- true
                startInfo.RedirectStandardError <- true
                
                use proc = Process.Start(startInfo)
                proc.WaitForExit()
                proc.StandardOutput.ReadToEnd().Trim()
            
            let local = getCommitHash "rev-parse HEAD"
            let remote = getCommitHash $"rev-parse \"origin/{branch}\""
            
            if local <> remote then
                let mergeBaseInfo = ProcessStartInfo("git", $"merge-base --is-ancestor {local} {remote}")
                mergeBaseInfo.UseShellExecute <- false
                use mergeBaseProc = Process.Start(mergeBaseInfo)
                mergeBaseProc.WaitForExit()
                
                if mergeBaseProc.ExitCode <> 0 then
                    log "ACHTUNG: Lokaler Stand ist von origin/{branch} abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen."
                else
                    let diffInfo = ProcessStartInfo("git", $"diff --name-only \"{local}..{remote}\"")
                    diffInfo.UseShellExecute <- false
                    diffInfo.RedirectStandardOutput <- true
                    diffInfo.RedirectStandardError <- true
                    
                    use diffProc = Process.Start(diffInfo)
                    let changedFiles = diffProc.StandardOutput.ReadToEnd().Split('\n') |> Array.map (fun s -> s.Trim()) |> Array.filter (fun s -> not (String.IsNullOrEmpty s))
                    diffProc.WaitForExit()
                    
                    let mergeInfo = ProcessStartInfo("git", $"merge --ff-only {remote} --quiet")
                    mergeInfo.UseShellExecute <- false
                    use mergeProc = Process.Start(mergeInfo)
                    mergeProc.WaitForExit()
                    
                    log $"Aktualisiert {local.Substring(0, 7)} -> {remote.Substring(0, 7)} ({changedFiles.Length} Datei(en))"
                    
                    let frontendDeps = changedFiles |> Array.exists (fun f -> f = "package.json" || f = "package-lock.json")
                    let backendImage = changedFiles |> Array.exists (fun f -> Regex.IsMatch(f, @"^backend/(Dockerfile|requirements.*\.txt)$"))
                    let composeChanged = changedFiles |> Array.contains composeFile
                    
                    if composeChanged then
                        log "Compose-Datei geändert — erzeuge Dev-Stack neu …"
                        invokeCompose [| "up"; "-d" |]
                    
                    if backendImage then
                        log "Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …"
                        invokeCompose [| "up"; "-d"; "--build"; "backend" |]
                    
                    if frontendDeps then
                        log "Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …"
                        invokeCompose [| "restart"; "frontend" |]
                    
                    if not (composeChanged || backendImage || frontendDeps) then
                        log "Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig."
        
        if not once then
            do! Async.Sleep(intervalSeconds * 1000)
            return! syncLoop()
    }

Async.RunSynchronously(syncLoop())
