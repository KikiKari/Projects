// abstraction-provenance: {"artifact_sha256": "a65a68506f801915a703ff126ed33b2385a2a2c21fd6aa7cd8bbbd41e119bc32", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "fsharp"}
// sync_agent_run.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.Globalization
open System.IO
open System.Text
open System.Text.Json

module SyncAgentRun =
    let clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
    let gitDir = "/home/openclaw/.openclaw/workspace/git/skills"
    let stateFile = "/home/openclaw/.openclaw/workspace/db/sync_state.json"

    let log (message: string) (_level: string) =
        Console.WriteLine(message)

    let logMessage message =
        log message "INFO"

    let isoTimestamp () =
        DateTime.Now.ToString("yyyy-MM-dd'T'HH:mm:ss.ffffff", CultureInfo.InvariantCulture)

    let fileMtime (path: string) =
        try
            Directory.EnumerateFiles(path, "*", SearchOption.AllDirectories)
            |> Seq.filter (fun file -> not (file.Contains(".git", StringComparison.Ordinal)))
            |> Seq.map (fun file -> File.GetLastWriteTimeUtc(file).Subtract(DateTime.UnixEpoch).TotalSeconds)
            |> Seq.fold max 0.0
        with _ ->
            0.0

    let invokePython (operation: string) (argument: string) =
        let pythonCode =
            """
import json
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
try:
    from sync_clawhub_git import sync_to_git, sync_to_clawhub, validate_skill
    operation = sys.argv[1]
    argument = sys.argv[2]
    if operation == "validate":
        result = validate_skill(argument)
    elif operation == "sync_to_git":
        result = sync_to_git(argument, dry_run=False)
    elif operation == "sync_to_clawhub":
        result = sync_to_clawhub(argument, dry_run=False)
    else:
        raise ValueError("Unknown operation: " + operation)
    print("__SYNC_RESULT__" + json.dumps({"ok": True, "value": bool(result)}))
except Exception as error:
    print("__SYNC_RESULT__" + json.dumps({"ok": False, "error": str(error)}))
"""

        let startInfo = ProcessStartInfo()
        startInfo.FileName <- "python3"
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        startInfo.ArgumentList.Add("-c")
        startInfo.ArgumentList.Add(pythonCode)
        startInfo.ArgumentList.Add(operation)
        startInfo.ArgumentList.Add(argument)

        use process = new Process()
        process.StartInfo <- startInfo

        if not (process.Start()) then
            raise (InvalidOperationException("Could not start python3"))

        let stdoutTask = process.StandardOutput.ReadToEndAsync()
        let stderrTask = process.StandardError.ReadToEndAsync()
        process.WaitForExit()
        let stdout = stdoutTask.GetAwaiter().GetResult()
        let stderr = stderrTask.GetAwaiter().GetResult()

        let resultLine =
            stdout.Split([| '\r'; '\n' |], StringSplitOptions.RemoveEmptyEntries)
            |> Array.tryFindBack (fun line -> line.StartsWith("__SYNC_RESULT__", StringComparison.Ordinal))

        match resultLine with
        | None ->
            raise (InvalidOperationException(sprintf "Python bridge failed: %s%s" stdout stderr))
        | Some line ->
            use document = JsonDocument.Parse(line.Substring("__SYNC_RESULT__".Length))
            let root = document.RootElement

            if not (root.GetProperty("ok").GetBoolean()) then
                raise (InvalidOperationException(root.GetProperty("error").GetString()))

            root.GetProperty("value").GetBoolean()

    let runGitCommand (workingDirectory: string) (arguments: string list) =
        try
            let startInfo = ProcessStartInfo()
            startInfo.FileName <- "git"
            startInfo.WorkingDirectory <- workingDirectory
            startInfo.UseShellExecute <- false
            startInfo.RedirectStandardOutput <- true
            startInfo.RedirectStandardError <- true

            for argument in arguments do
                startInfo.ArgumentList.Add(argument)

            use process = new Process()
            process.StartInfo <- startInfo

            if process.Start() then
                let stdoutTask = process.StandardOutput.ReadToEndAsync()
                let stderrTask = process.StandardError.ReadToEndAsync()
                process.WaitForExit()
                stdoutTask.GetAwaiter().GetResult() |> ignore
                stderrTask.GetAwaiter().GetResult() |> ignore
        with _ ->
            ()

    let directoryNames (path: string) =
        Directory.EnumerateDirectories(path)
        |> Seq.map Path.GetFileName
        |> Seq.filter (fun name -> not (name.StartsWith(".", StringComparison.Ordinal)))
        |> Set.ofSeq

    let run () =
        logMessage (String.replicate 70 "=")
        logMessage "CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF"
        logMessage (sprintf "Zeitstempel: %s" (isoTimestamp ()))
        logMessage (String.replicate 70 "=")

        let clawhubSkills = directoryNames clawhubDir
        let gitSkills = directoryNames gitDir

        let results =
            {| synced_to_git = ResizeArray<string>()
               synced_to_clawhub = ResizeArray<string>()
               up_to_date = ResizeArray<string>()
               errors = ResizeArray<string>() |}

        logMessage "\n[PHASE 1] ClawHub → Git Synchronisation"
        logMessage (String.replicate 40 "-")

        let newInClawhub =
            Set.difference clawhubSkills gitSkills
            |> Seq.sortWith String.CompareOrdinal

        for skill in newInClawhub do
            try
                if invokePython "validate" (Path.Combine(clawhubDir, skill)) then
                    logMessage (sprintf "→ Synchronisiere %s zu Git..." skill)

                    if invokePython "sync_to_git" skill then
                        let gitPath = Path.Combine(gitDir, skill)
                        runGitCommand gitPath [ "init"; "-q" ]
                        runGitCommand gitPath [ "add"; "."; "-f" ]
                        let _dt = DateTime.Now.ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture)
                        runGitCommand gitPath [ "commit"; "-m"; sprintf "Initial: %s" skill; "-q" ]
                        results.synced_to_git.Add(skill)
                        logMessage (sprintf "  ✓ %s synchronisiert & Git initialisiert" skill)
                    else
                        results.errors.Add(sprintf "%s (sync failed)" skill)
                else
                    results.errors.Add(sprintf "%s (invalid)" skill)
            with error ->
                log (sprintf "  ✗ ERROR: %s - %s" skill error.Message) "ERROR"
                results.errors.Add(sprintf "%s (exception)" skill)

        logMessage "\n[PHASE 2] Prüfe existierende Skills auf Änderungen"
        logMessage (String.replicate 40 "-")

        let inBoth =
            Set.intersect clawhubSkills gitSkills
            |> Seq.sortWith String.CompareOrdinal

        for skill in inBoth do
            try
                let cMtime = fileMtime (Path.Combine(clawhubDir, skill))
                let gMtime = fileMtime (Path.Combine(gitDir, skill))
                let diff = cMtime - gMtime

                if abs diff > 60.0 then
                    if diff > 0.0 then
                        logMessage (sprintf "→ %s: ClawHub neuer (+%.0fs) → sync zu Git" skill diff)

                        if invokePython "sync_to_git" skill then
                            let gitPath = Path.Combine(gitDir, skill)
                            runGitCommand gitPath [ "add"; "."; "-f" ]
                            let dt = DateTime.Now.ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture)
                            runGitCommand gitPath [ "commit"; "-m"; sprintf "Sync from ClawHub: %s" dt; "-q" ]
                            results.synced_to_git.Add(skill)
                        else
                            results.errors.Add(sprintf "%s (update failed)" skill)
                    else
                        logMessage (sprintf "→ %s: Git neuer (+%.0fs) → sync zu ClawHub" skill (abs diff))

                        if invokePython "sync_to_clawhub" skill then
                            results.synced_to_clawhub.Add(skill)
                        else
                            results.errors.Add(sprintf "%s (update failed)" skill)
                else
                    results.up_to_date.Add(skill)
            with error ->
                log (sprintf "  ✗ ERROR: %s - %s" skill error.Message) "ERROR"
                results.errors.Add(sprintf "%s (exception)" skill)

        logMessage ("\n" + String.replicate 70 "=")
        logMessage "SYNCHRONISATION ABGESCHLOSSEN"
        logMessage (String.replicate 70 "=")
        logMessage (sprintf "Zu Git synchronisiert:     %d" results.synced_to_git.Count)

        if results.synced_to_git.Count > 0 then
            logMessage (sprintf "  %s" (String.Join(", ", results.synced_to_git)))

        logMessage (sprintf "Zu ClawHub synchronisiert: %d" results.synced_to_clawhub.Count)

        if results.synced_to_clawhub.Count > 0 then
            logMessage (sprintf "  %s" (String.Join(", ", results.synced_to_clawhub)))

        logMessage (sprintf "Bereits aktuell:           %d" results.up_to_date.Count)
        logMessage (sprintf "Fehler:                    %d" results.errors.Count)

        if results.errors.Count > 0 then
            logMessage (sprintf "  %s" (String.Join(", ", results.errors)))

        logMessage (String.replicate 70 "=")

        Directory.CreateDirectory(Path.GetDirectoryName(stateFile)) |> ignore

        let state =
            {| last_run = isoTimestamp ()
               results = results |}

        let options = JsonSerializerOptions(WriteIndented = true)
        let json = JsonSerializer.Serialize(state, options)
        File.WriteAllText(stateFile, json, UTF8Encoding(false))
        logMessage (sprintf "State gespeichert: %s" stateFile)

    do run ()
