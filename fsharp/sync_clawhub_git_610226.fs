// abstraction-provenance: {"artifact_sha256": "3eb5aef420701db1fe6e35cbca051fb9cb4059e3e2644b882d08340cd8e777f1", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "fsharp"}
// sync_clawhub_git.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

module SyncClawhubGit

open System
open System.IO
open System.Security.Cryptography

// Konfiguration
let clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
let gitDir = "/home/openclaw/.openclaw/workspace/git/skills"
let backupDir = "/home/openclaw/.openclaw/workspace/backups/sync"
let logFile = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"

// Erstelle Verzeichnisse
let ensureDirectories () =
    Directory.CreateDirectory(gitDir) |> ignore
    Directory.CreateDirectory(backupDir) |> ignore
    Directory.CreateDirectory(Path.GetDirectoryName(logFile)) |> ignore

// Logging
let log (message: string) (?level: string) =
    let level = defaultArg level "INFO"
    let timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
    let entry = sprintf "[%s] [%s] %s" timestamp level message
    printfn "%s" entry
    File.AppendAllText(logFile, entry + "\n")

// Validierung
let validateSkill (skillDir: string) : bool =
    (* Prüft Skill-Struktur - SKILL.md required, scripts/ optional *)
    if not (File.Exists(Path.Combine(skillDir, "SKILL.md"))) then
        log (sprintf "Validation failed: %s missing SKILL.md" (Path.GetFileName(Path.TrimEndingDirectorySeparator(skillDir)))) "ERROR"
        false
    else
        true

// Backup
let createBackup (source: string) (skillName: string) : bool =
    (* Erstellt Backup eines Skills *)
    let timestamp = DateTime.Now.ToString("yyyyMMdd_HHmmss")
    let backupPath = Path.Combine(backupDir, sprintf "%s_%s" skillName timestamp)

    // Backup verzeichnis löschen falls es existiert
    let removed =
        if Directory.Exists(backupPath) then
            try
                Directory.Delete(backupPath, true)
                log (sprintf "Removed existing backup: %s" backupPath)
                true
            with e ->
                log (sprintf "Failed to remove existing backup %s: %s" backupPath e.Message) "ERROR"
                false
        else
            true

    if not removed then
        false
    else
        try
            copyTree source backupPath
            log (sprintf "Backup created: %s" backupPath)
            true
        with e ->
            log (sprintf "Backup failed: %s" e.Message) "ERROR"
            false

// Hash-Vergleich
let getFileHash (filePath: string) : string =
    (* SHA256-Hash einer Datei *)
    use stream = File.OpenRead(filePath)
    use hasher = SHA256.Create()
    hasher.ComputeHash(stream)
    |> BitConverter.ToString
    |> fun s -> s.Replace("-", "").ToLowerInvariant()

// Kopiert source nach target, ignoriert ".git" (Verzeichnisse und Dateien)
let rec copyTree (source: string) (target: string) =
    Directory.CreateDirectory(target) |> ignore
    for dir in Directory.GetDirectories(source) do
        if Path.GetFileName(dir) <> ".git" then
            copyTree dir (Path.Combine(target, Path.GetFileName(dir)))
    for file in Directory.GetFiles(source) do
        if Path.GetFileName(file) <> ".git" then
            File.Copy(file, Path.Combine(target, Path.GetFileName(file)), true)

// Liefert alle Dateien unter dir (rekursiv, deterministisch sortiert)
let rec allFiles (dir: string) =
    seq {
        yield! Directory.GetFiles(dir) |> Array.sort
        for sub in Directory.GetDirectories(dir) |> Array.sort do
            yield! allFiles sub
    }

// Gemeinsame Sync-Logik beider Richtungen
let syncSkill (source: string) (target: string) (skillName: string) (dryRun: bool) : bool =
    if not (validateSkill source) then
        false
    else
        // Backup vor Änderungen (nur wenn target existiert)
        if not dryRun && Directory.Exists(target) then
            createBackup target skillName |> ignore

        // Änderungen erkennen
        let changes = ResizeArray<string>()
        for srcFile in allFiles source do
            let relFile = Path.GetRelativePath(source, srcFile)
            let tgtFile = Path.Combine(target, relFile)
            let relDir =
                match Path.GetDirectoryName(relFile) with
                | d when String.IsNullOrEmpty(d) -> "."
                | d -> d
            let label = sprintf "%s/%s" relDir (Path.GetFileName(srcFile))

            if not (File.Exists(tgtFile)) then
                changes.Add(sprintf "ADD %s" label)
