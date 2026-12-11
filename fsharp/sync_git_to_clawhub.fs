// abstraction-provenance: {"artifact_sha256": "bc33fba35afb8b5580ccce68e6a46b3b3f644fff3e52f06a7120ed5fe3371f46", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "fsharp"}
// sync_git_to_clawhub.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Diagnostics

let log (message: string) =
    printfn "%s" message

let gitPath = "/home/openclaw/.openclaw/workspace/git"

let syncToClawhub (repo: string) (dryRun: bool) =
    let repoPath = Path.Combine(gitPath, repo)
    if dryRun then
        log (sprintf "[dry-run] Would sync %s to ClawHub" repo)
    else
        let psi = ProcessStartInfo()
        psi.FileName <- "git"
        psi.Arguments <- sprintf "-C \"%s\" push clawhub" repoPath
        psi.RedirectStandardOutput <- true
        psi.RedirectStandardError <- true
        psi.UseShellExecute <- false
        use proc = Process.Start(psi)
        let stdout = proc.StandardOutput.ReadToEnd()
        let stderr = proc.StandardError.ReadToEnd()
        proc.WaitForExit()
        if proc.ExitCode <> 0 then
            log (sprintf "Error syncing %s: %s" repo stderr)
        else
            if not (String.IsNullOrWhiteSpace(stdout)) then log stdout

let gitRepos = [ "sub-agents-utils"; "multi-nodes-utils" ]

for repo in gitRepos do
    let repoPath = Path.Combine(gitPath, repo)
    if Directory.Exists(repoPath) then
        log (sprintf "Syncing %s from Git to ClawHub..." repo)
        syncToClawhub repo false
        log (sprintf "✅ %s synced to ClawHub" repo)
