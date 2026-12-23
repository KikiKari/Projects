// abstraction-provenance: {"artifact_sha256": "7477b389b288911a7270db717a2e702f502858f210a8c775fa928e8f88ad14f9", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "fsharp"}
// sync_agent_cron.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Diagnostics
open System.Globalization
open System.IO
open System.Text.Json
open System.Text.Json.Nodes
open System.Threading.Tasks

let clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
let gitDir = "/home/openclaw/.openclaw/workspace/git/skills"
let logFile = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"
let stateFile = "/home/openclaw/.openclaw/workspace/db/sync_state.json"

let writeToLog (message: string) (level: string) =
    let timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture)
    let entry = $"[{timestamp}] [{level}] {message}"
    printfn "%s" entry
    File.AppendAllText(logFile, entry + Environment.NewLine)

let log message = writeToLog message "INFO"

let fileMtime (path: string) =
    try
        let files =
            Directory.EnumerateFiles(path, "*", SearchOption.AllDirectories)
            |> Seq.filter (fun file -> file.Contains(".git", StringComparison.Ordinal) |> not)
            |> Seq.toArray

        if files.Length = 0 then
            0.0
        else
            files
            |> Array.map (fun file -> File.GetLastWriteTimeUtc(file).Subtract(DateTime.UnixEpoch).TotalSeconds)
            |> Array.max
    with _ ->
        0.0

let getSkillDirectories (path: string) =
    Directory.EnumerateDirectories(path)
    |> Seq.map Path.GetFileName
    |> Seq.filter (fun name -> not (name.StartsWith(".", StringComparison.Ordinal)))
    |> Set.ofSeq

let pythonScript =
    "import sys,json; " +
    "sys.path.append('/home/openclaw/.openclaw/workspace/scripts'); " +
    "import sync_clawhub_git as s; " +
    "s.log=lambda message, level='INFO': print('['+str(level)+'] '+str(message)); " +
    "op=sys.argv[1]; value=sys.argv[2]; " +
    "result=(s.validate_skill(value) if op=='validate' else " +
    "s.sync_to_git(value,dry_run=False) if op=='sync_to_git' else " +
    "s.sync_to_clawhub(value,dry_run=False)); " +
    "print('__RESULT__'+json.dumps(bool(result)))"

let runPython (operation: string) (value: string) =
    let startInfo = ProcessStartInfo()
    startInfo.FileName <- "python3"
    startInfo.UseShellExecute <- false
    startInfo.RedirectStandardOutput <- true
    startInfo.RedirectStandardError <- true
    startInfo.ArgumentList.Add("-c")
    startInfo.ArgumentList.Add(pythonScript)
    startInfo.ArgumentList.Add(operation)
    startInfo.ArgumentList.Add(value)

    use process = new Process()
    process.StartInfo <- startInfo

    if not (process.Start()) then
        raise (InvalidOperationException("Could not start python3"))

    let outputTask = process.StandardOutput.ReadToEndAsync()
    let errorTask = process.StandardError.ReadToEndAsync()
    process.WaitForExit()
    let output = outputTask.GetAwaiter().GetResult()
    let error = errorTask.GetAwaiter().GetResult()

    for line in output.Split([| "\r\n"; "\n" |], StringSplitOptions.RemoveEmptyEntries) do
        if not (line.StartsWith("__RESULT__", StringComparison.Ordinal)) then
            log line

    if process.ExitCode <> 0 then
        raise (InvalidOperationException(error.Trim()))

    let resultLine =
        output.Split([| "\r\n"; "\n" |], StringSplitOptions.RemoveEmptyEntries)
        |> Array.tryFind (fun line -> line.StartsWith("__RESULT__", StringComparison.Ordinal))

    match resultLine with
    | Some line -> line.Substring("__RESULT__".Length) = "true"
    | None -> raise (InvalidOperationException("Python sync helper returned no result"))

let validateSkill path = runPython "validate" path
let syncToGit skill = runPython "sync_to_git" skill
let syncToClawhub skill = runPython "sync_to_clawhub" skill

let runGit (workingDirectory: string) (arguments: string list) =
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
        let outputTask = process.StandardOutput.ReadToEndAsync()
        let errorTask = process.StandardError.ReadToEndAsync()
        process.WaitForExit()
        outputTask.GetAwaiter().GetResult() |> ignore
        errorTask.GetAwaiter().GetResult() |> ignore

let jsonStringArray (values: seq<string>) =
    let array = JsonArray()
    for value in values do
        array.Add(JsonValue.Create(value))
    array

let addSkillError (errors: ResizeArray<string>) skill suffix =
    errors.Add(if suffix then $"{skill} (invalid)" else skill)

[<EntryPoint>]
let main _ =
    log (String.replicate 70 "=")
    log "CLAWHUB ↔ GIT SYNC AGENT - CRON LAUF"
    log $"Zeitstempel: {DateTime.Now.ToString("yyyy-MM-dd'T'HH:mm:ss.ffffff", CultureInfo.InvariantCulture)}"
    log (String.replicate 70 "=")

    let clawhubSkills = getSkillDirectories clawhubDir
    let gitSkills = getSkillDirectories gitDir

    log "\n[DRY-RUN] Analysiere Änderungen..."

    let newInClawhub = Set.difference clawhubSkills gitSkills |> Seq.sortWith StringComparer.Ordinal.Compare |> Seq.toList
    let newInGit = Set.difference gitSkills clawhubSkills |> Seq.sortWith StringComparer.Ordinal.Compare |> Seq.toList
    let inBoth = Set.intersect clawhubSkills gitSkills |> Seq.sortWith StringComparer.Ordinal.Compare

    let clawhubNewer = ResizeArray<string * float>()
    let gitNewer = ResizeArray<string * float>()
    let synced = ResizeArray<string>()

    for skill in inBoth do
        let clawhubMtime = fileMtime (Path.Combine(clawhubDir, skill))
        let gitMtime = fileMtime (Path.Combine(gitDir, skill))
        let diff = clawhubMtime - gitMtime

        if abs diff > 60.0 then
            if diff > 0.0 then
                clawhubNewer.Add(skill, diff)
            else
                gitNewer.Add(skill, abs diff)
        else
            synced.Add(skill)

    let totalChanges = newInClawhub.Length + newInGit.Length + clawhubNewer.Count + gitNewer.Count

    log $"Neu in ClawHub: {newInClawhub.Length}"
    log $"Neu in Git: {newInGit.Length}"
    log $"ClawHub neuer: {clawhubNewer.Count}"
    log $"Git neuer: {gitNewer.Count}"
    log $"Synchron: {synced.Count}"

    if totalChanges = 0 then
        log "\n✅ Keine Änderungen erkannt. Sync nicht nötig."
        log (String.replicate 70 "=")
        0
    else
        log $"\n🔄 {totalChanges} Änderungen erkannt - starte Synchronisation..."

        let syncedToGit = ResizeArray<string>()
        let syncedToClawhub = ResizeArray<string>()
        let errors = ResizeArray<string>()

        for skill in newInClawhub do
            try
                let skillPath = Path.Combine(clawhubDir, skill)
                if validateSkill skillPath then
                    log $"→ Synchronisiere {skill} zu Git..."
                    if syncToGit skill then
                        let gitPath = Path.Combine(gitDir, skill)
                        runGit gitPath [ "init"; "-q" ]
                        runGit gitPath [ "add"; "."; "-f" ]
                        runGit gitPath [ "commit"; "-m"; $"Initial: {skill}"; "-q" ]
                        syncedToGit.Add(skill)
                        log $"  ✓ {skill} synchronisiert"
                else
                    addSkillError errors skill true
            with ex ->
                writeToLog $"  ✗ ERROR: {skill} - {ex.Message}" "ERROR"
                addSkillError errors skill false

        for skill in newInGit do
            try
                let skillPath = Path.Combine(gitDir, skill)
                if validateSkill skillPath then
                    log $"→ Synchronisiere {skill} zu ClawHub..."
                    if syncToClawhub skill then
                        syncedToClawhub.Add(skill)
                        log $"  ✓ {skill} synchronisiert"
                else
                    addSkillError errors skill true
            with ex ->
                writeToLog $"  ✗ ERROR: {skill} - {ex.Message}" "ERROR"
                addSkillError errors skill false

        for skill, diff in clawhubNewer do
            try
                log $"→ Update {skill} (ClawHub +{diff:F0}s neuer)..."
                if syncToGit skill then
                    let gitPath = Path.Combine(gitDir, skill)
                    runGit gitPath [ "add"; "."; "-f" ]
                    let date = DateTime.Now.ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture)
                    runGit gitPath [ "commit"; "-m"; $"Sync from ClawHub: {date}"; "-q" ]
                    syncedToGit.Add(skill)
                    log $"  ✓ {skill} aktualisiert"
            with ex ->
                writeToLog $"  ✗ ERROR: {skill} - {ex.Message}" "ERROR"
                addSkillError errors skill false

        for skill, diff in gitNewer do
            try
                log $"→ Update {skill} (Git +{diff:F0}s neuer)..."
                if syncToClawhub skill then
                    syncedToClawhub.Add(skill)
                    log $"  ✓ {skill} aktualisiert"
            with ex ->
                writeToLog $"  ✗ ERROR: {skill} - {ex.Message}" "ERROR"
                addSkillError errors skill false

        log ("\n" + String.replicate 70 "=")
        log "SYNCHRONISATION ABGESCHLOSSEN"
        log (String.replicate 70 "=")
        log $"Zu Git synchronisiert:     {syncedToGit.Count}"
        log $"Zu ClawHub synchronisiert: {syncedToClawhub.Count}"
        log $"Bereits aktuell:           {synced.Count}"
        log $"Fehler:                    {errors.Count}"

        if errors.Count > 0 then
            log $"  Fehlerhafte: {String.Join(", ", errors)}"

        log (String.replicate 70 "=")

        let results = JsonObject()
        results["synced_to_git"] <- jsonStringArray syncedToGit
        results["synced_to_clawhub"] <- jsonStringArray syncedToClawhub
        results["up_to_date"] <- jsonStringArray synced
        results["errors"] <- jsonStringArray errors

        let changesDetected = JsonObject()
        changesDetected["new_in_clawhub"] <- JsonValue.Create(newInClawhub.Length)
        changesDetected["new_in_git"] <- JsonValue.Create(newInGit.Length)
        changesDetected["clawhub_newer"] <- JsonValue.Create(clawhubNewer.Count)
        changesDetected["git_newer"] <- JsonValue.Create(gitNewer.Count)
        changesDetected["synced"] <- JsonValue.Create(synced.Count)

        let state = JsonObject()
        state["last_run"] <- JsonValue.Create(DateTime.Now.ToString("yyyy-MM-dd'T'HH:mm:ss.ffffff", CultureInfo.InvariantCulture))
        state["results"] <- results
        state["changes_detected"] <- changesDetected

        Directory.CreateDirectory(Path.GetDirectoryName(stateFile)) |> ignore
        let options = JsonSerializerOptions(WriteIndented = true)
        File.WriteAllText(stateFile, state.ToJsonString(options))
        log $"State gespeichert: {stateFile}"
        0
