// abstraction-provenance: {"artifact_sha256": "88bd3b60575642e182fdafdfbb4dba65e728f46d7da08d101d4f14ef055dc768", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "fsharp"}
// pplx-setup.sh — portiert nach fsharp
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// One-time (idempotent): make sure the Perplexity VS Code extension daemon can
// find a Chromium. The daemon uses its OWN bundled patchright, which pins a
// specific chromium revision; install exactly that revision.
open System
open System.IO
open System.Diagnostics

let homeDir = Environment.GetEnvironmentVariable("HOME")
let extDirs = 
    try
        Directory.GetDirectories(
            Path.Combine(homeDir, ".vscode-remote", "extensions"),
            "nskha.perplexity-vscode-*"
        )
    with _ -> [||]

let extPR =
    if extDirs.Length > 0 then
        let patchrightPaths = 
            extDirs
            |> Array.map (fun dir -> Path.Combine(dir, "dist", "node_modules", "patchright"))
            |> Array.filter Directory.Exists
        
        if patchrightPaths.Length > 0 then
            // Sort by version and get the latest
            patchrightPaths
            |> Array.sort
            |> Array.last
            |> Some
        else None
    else None

match extPR with
| None ->
    printfn "[setup] extension patchright not found — is the Perplexity extension installed?"
    exit 0
| Some extPRPath ->
    let getExecutablePath () =
        let startInfo = ProcessStartInfo(
            FileName = "node",
            Arguments = $"-e \"const {{chromium}}=require('%s{extPRPath}');console.log(chromium.executablePath())\"",
            UseShellExecute = false,
            RedirectStandardOutput = true,
            RedirectStandardError = true
        )
        
        use proc = new Process(StartInfo = startInfo)
        proc.Start() |> ignore
        let output = proc.StandardOutput.ReadToEnd().Trim()
        let error = proc.StandardError.ReadToEnd()
        proc.WaitForExit()
        
        if proc.ExitCode = 0 && not(String.IsNullOrEmpty(output)) then
            Some output
        else
            None
    
    match getExecutablePath () with
    | Some exp when File.Exists(exp) && File.GetAttributes(exp).HasFlag(FileAttributes.ReadOnly ||| FileAttributes.Archive) ->
        printfn $"[setup] daemon browser already present: %s{exp}"
        exit 0
    | _ ->
        printfn $"[setup] installing matching chromium for the extension daemon (expected: unknown)..."
        
        let startInfo = ProcessStartInfo(
            FileName = "node",
            Arguments = $"\"%s{extPRPath}/cli.js\" install chromium",
            UseShellExecute = false
        )
        
        use proc = new Process(StartInfo = startInfo)
        proc.Start() |> ignore
        proc.WaitForExit()
        
        if proc.ExitCode = 0 then
            printfn "[setup] done."
        else
            exit 1
