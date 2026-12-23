// abstraction-provenance: {"artifact_sha256": "3a2cbeb545527a18ec301870fb398e518873cc0dc16cde9fbdad4dc2c08c0cec", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "fsharp"}
// sync_bulk.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Threading.Tasks

let clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
let gitDir = "/home/openclaw/.openclaw/workspace/git/skills"
let pythonImportPath = "/home/openclaw/.openclaw/workspace/scripts"

let invokeSyncPython operation (arguments: string list) =
    let pythonCode =
        """
import sys
from pathlib import Path
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import sync_to_git, sync_to_clawhub, log, validate_skill

try:
    op = sys.argv[1]
    if op == "log":
        if len(sys.argv) > 3:
            log(sys.argv[2], sys.argv[3])
        else:
            log(sys.argv[2])
        result = "OK"
    elif op == "validate":
        result = "1" if validate_skill(Path(sys.argv[2])) else "0"
    elif op == "sync_to_git":
        result = "1" if sync_to_git(sys.argv[2], sys.argv[3] == "1") else "0"
    elif op == "sync_to_clawhub":
        result = "1" if sync_to_clawhub(sys.argv[2], sys.argv[3] == "1") else "0"
    else:
        raise ValueError("Unknown operation: " + op)
    print("__SYNC_RESULT__:" + result)
except Exception as e:
    print("__SYNC_ERROR__:" + str(e))
"""

    let startInfo = ProcessStartInfo()
    startInfo.FileName <- "python3"
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    startInfo.ArgumentList.Add("-c")
    startInfo.ArgumentList.Add(pythonCode)
    startInfo.ArgumentList.Add(operation)

    for argument in arguments do
        startInfo.ArgumentList.Add(argument)

    use process = new Process()
    process.StartInfo <- startInfo

    if not (process.Start()) then
        raise (InvalidOperationException("Could not start python3"))

    let stdoutTask = process.StandardOutput.ReadToEndAsync()
    let stderrTask = process.StandardError.ReadToEndAsync()
    process.WaitForExit()
    Task.WaitAll([| stdoutTask :> Task; stderrTask :> Task |])

    let stdout = stdoutTask.Result
    let stderr = stderrTask.Result

    let outputLines =
        stdout.Split([| '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries)

    let resultLine =
        outputLines
        |> Array.tryFindBack (fun line ->
            line.StartsWith("__SYNC_RESULT__:", StringComparison.Ordinal)
            || line.StartsWith("__SYNC_ERROR__:", StringComparison.Ordinal))

    for line in outputLines do
        if not (
            line.StartsWith("__SYNC_RESULT__:", StringComparison.Ordinal)
            || line.StartsWith("__SYNC_ERROR__:", StringComparison.Ordinal)
        ) then
            Console.Out.WriteLine(line)

    if not (String.IsNullOrEmpty(stderr)) then
        Console.Error.Write(stderr)

    if process.ExitCode <> 0 then
        raise (InvalidOperationException(if String.IsNullOrWhiteSpace(stderr) then stdout else stderr))

    match resultLine with
    | None -> raise (InvalidOperationException("Python sync command returned no result"))
    | Some line when line.StartsWith("__SYNC_ERROR__:", StringComparison.Ordinal) ->
        raise (Exception(line.Substring("__SYNC_ERROR__:".Length)))
    | Some line -> line.Substring("__SYNC_RESULT__:".Length)

let log message level =
    match level with
    | Some value -> invokeSyncPython "log" [ message; value ] |> ignore
    | None -> invokeSyncPython "log" [ message ] |> ignore

let validateSkill path =
    invokeSyncPython "validate" [ path ] = "1"

let syncToGit skill dryRun =
    invokeSyncPython "sync_to_git" [ skill; if dryRun then "1" else "0" ] = "1"

let syncToClawhub skill dryRun =
    invokeSyncPython "sync_to_clawhub" [ skill; if dryRun then "1" else "0" ] = "1"

let pathExists path =
    Directory.Exists(path) || File.Exists(path)

let latestFileModification path excludeGit =
    let files =
        Directory.EnumerateFiles(path, "*", SearchOption.AllDirectories)
        |> Seq.filter (fun file ->
            not excludeGit
            || not (file.Contains(".git", StringComparison.Ordinal)))
        |> Seq.toArray

    if files.Length = 0 then
        raise (InvalidOperationException("max() arg is an empty sequence"))

    files
    |> Array.map (fun file -> File.GetLastWriteTimeUtc(file).ToUnixTimeMilliseconds() |> float |> fun ms -> ms / 1000.0)
    |> Array.max

let syncAllSkills dryRun =
    let allSkills = HashSet<string>(StringComparer.Ordinal)

    if Directory.Exists(clawhubDir) then
        for directory in Directory.EnumerateDirectories(clawhubDir) do
            let name = Path.GetFileName(directory)
            if not (name.StartsWith(".", StringComparison.Ordinal)) then
                allSkills.Add(name) |> ignore

    if Directory.Exists(gitDir) then
        for directory in Directory.EnumerateDirectories(gitDir) do
            let name = Path.GetFileName(directory)
            if not (name.StartsWith(".", StringComparison.Ordinal)) then
                allSkills.Add(name) |> ignore

    log (sprintf "Bulk Sync: %d Skills gefunden" allSkills.Count) None

    let synced = ResizeArray<string>()
    let skipped = ResizeArray<string>()
    let failed = ResizeArray<string>()

    for skill in allSkills |> Seq.sortWith String.CompareOrdinal do
        let clawhubPath = Path.Combine(clawhubDir, skill)
        let gitPath = Path.Combine(gitDir, skill)

        try
            let clawhubExists = pathExists clawhubPath
            let gitExists = pathExists gitPath

            if clawhubExists && not gitExists then
                if validateSkill clawhubPath then
                    log (sprintf "Syncing %s to Git..." skill) None
                    if syncToGit skill dryRun then
                        synced.Add(sprintf "%s → Git" skill)
                    else
                        failed.Add(skill)
                else
                    skipped.Add(sprintf "%s (validation failed)" skill)

            elif gitExists && not clawhubExists then
                if validateSkill gitPath then
                    log (sprintf "Syncing %s to ClawHub..." skill) None
                    if syncToClawhub skill dryRun then
                        synced.Add(sprintf "%s → ClawHub" skill)
                    else
                        failed.Add(skill)
                else
                    skipped.Add(sprintf "%s (validation failed)" skill)

            elif clawhubExists && gitExists then
                let clawhubMtime = latestFileModification clawhubPath false
                let gitMtime = latestFileModification gitPath true

                if abs (clawhubMtime - gitMtime) > 60.0 then
                    if clawhubMtime > gitMtime then
                        log (sprintf "Updating %s in Git..." skill) None
                        if syncToGit skill dryRun then
                            synced.Add(sprintf "%s → Git (update)" skill)
                        else
                            failed.Add(skill)
                    else
                        log (sprintf "Updating %s in ClawHub..." skill) None
                        if syncToClawhub skill dryRun then
                            synced.Add(sprintf "%s → ClawHub (update)" skill)
                        else
                            failed.Add(skill)
                else
                    skipped.Add(sprintf "%s (already synced)" skill)
        with error ->
            log (sprintf "Error processing %s: %s" skill error.Message) (Some "ERROR")
            failed.Add(skill)

    Console.WriteLine()
    Console.WriteLine(String.replicate 60 "=")
    Console.WriteLine(sprintf "Bulk Sync %s - Zusammenfassung" (if dryRun then "DRY-RUN" else "EXECUTED"))
    Console.WriteLine(String.replicate 60 "=")
    Console.WriteLine(sprintf "✅ Synchronisiert: %d" synced.Count)

    for item in synced do
        Console.WriteLine(sprintf "   - %s" item)

    Console.WriteLine()
    Console.WriteLine(sprintf "⏭️  Übersprungen: %d" skipped.Count)

    if skipped.Count <= 10 then
        for item in skipped do
            Console.WriteLine(sprintf "   - %s" item)
    else
        Console.WriteLine(sprintf "   - %d Skills (bereits synchron oder Validierung fehlgeschlagen)" skipped.Count)

    Console.WriteLine()
    Console.WriteLine(sprintf "❌ Fehlgeschlagen: %d" failed.Count)

    for item in failed do
        Console.WriteLine(sprintf "   - %s" item)

    Console.WriteLine(String.replicate 60 "=")

let main (arguments: string array) =
    let mutable dryRun = false
    let mutable execute = false
    let mutable showHelp = false
    let mutable invalidArgument: string option = None

    for argument in arguments do
        match argument with
        | "--dry-run" -> dryRun <- true
        | "--execute" -> execute <- true
        | "-h"
        | "--help" -> showHelp <- true
        | value -> invalidArgument <- Some value

    if showHelp then
        Console.WriteLine("usage: sync_bulk.py [-h] [--dry-run] [--execute]")
        Console.WriteLine()
        Console.WriteLine("Bulk Sync für alle Skills")
        Console.WriteLine()
        Console.WriteLine("options:")
        Console.WriteLine("  -h, --help  show this help message and exit")
        Console.WriteLine("  --dry-run   Nur Änderungen anzeigen")
        Console.WriteLine("  --execute   Sync ausführen")
        0
    elif invalidArgument.IsSome then
        Console.Error.WriteLine(sprintf "unrecognized arguments: %s" invalidArgument.Value)
        2
    elif not dryRun && not execute then
        Console.WriteLine("Bitte --dry-run oder --execute angeben")
        1
    else
        syncAllSkills dryRun
        0

Environment.ExitCode <- main (Environment.GetCommandLineArgs() |> Array.skip 1)
