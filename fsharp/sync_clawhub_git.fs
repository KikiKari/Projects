// abstraction-provenance: {"artifact_sha256": "1d0e0d09673e211da02d3153290e6b686d8da5a0962eeb1d3bb5badae1ebc724", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "fsharp"}
// sync_clawhub_git.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
// auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Security.Cryptography
open System.Text
open System.Collections.Generic

// Konfiguration
let workspaceRoot = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
let clawHubDir = Path.Combine(workspaceRoot, "skills")
let gitDir = Path.Combine(workspaceRoot, "git", "skills")
let backupDir = Path.Combine(workspaceRoot, "backups", "sync")
let logFile = Path.Combine(workspaceRoot, "logs", "sync-agent.log")
let ignoredNames = set [".git"; ".clawhub"; "node_modules"; "__pycache__"; ".pytest_cache"]
let reservedSkillNames = set ["github-clones"; "skills"; "backups"; ".restore"; "git"; "Abstraktionen"]
let preservedTargetNames = ignoredNames

// Erstelle Verzeichnisse
Directory.CreateDirectory(gitDir) |> ignore
Directory.CreateDirectory(backupDir) |> ignore
Directory.CreateDirectory(Path.GetDirectoryName(logFile)) |> ignore

// Logging
let log (message: string) (level: string) =
    let timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
    let entry = $"[{timestamp}] [{level}] {message}"
    printfn "%s" entry
    use writer = new StreamWriter(logFile, true)
    writer.WriteLine(entry)

// Validierung
let validateSkill (skillDir: string) : bool =
    let skillName = Path.GetFileName(skillDir)
    if reservedSkillNames.Contains(skillName) then
        log $"Validation failed: {skillName} is reserved and must not be synced as a skill" "ERROR"
        false
    elif not (File.Exists(Path.Combine(skillDir, "SKILL.md"))) then
        log $"Validation failed: {skillName} missing SKILL.md" "ERROR"
        false
    else
        true

let isIgnoredPath (path: string) : bool =
    let parts = path.Split(Path.DirectorySeparatorChar)
    Array.exists (fun part -> ignoredNames.Contains(part) || part.EndsWith(".pyc")) parts

let isGeneratedDuplicatePath (root: string) (relPath: string) : bool =
    let parts = relPath.Split(Path.DirectorySeparatorChar)
    if parts.Length = 0 then false
    elif parts.[0] = Path.GetFileName(root) then true
    else
        let rec check i =
            if i >= parts.Length then false
            elif parts.[i] = parts.[i-1] then true
            else check (i+1)
        if parts.Length > 1 then check 1 else false

let iterSyncFiles (root: string) : seq<string * string> =
    seq {
        let rec walk currentRoot =
            let dirs = Directory.GetDirectories(currentRoot)
            let files = Directory.GetFiles(currentRoot)
            
            // Filter directories
            let keptDirs = 
                dirs
                |> Array.filter (fun dir ->
                    let dirName = Path.GetFileName(dir)
                    not (ignoredNames.Contains(dirName) || dirName.StartsWith("__pycache__")) &&
                    not (isGeneratedDuplicatePath root (Path.GetRelativePath(root, dir)))
                )
            
            // Yield files
            for file in files do
                let fileName = Path.GetFileName(file)
                if not (ignoredNames.Contains(fileName) || fileName.EndsWith(".pyc")) then
                    let relPath = Path.GetRelativePath(root, file)
                    if not (isIgnoredPath relPath) &&
                       not (isGeneratedDuplicatePath root relPath) &&
                       not (fileName = "SKILL.md" && relPath <> "SKILL.md") then
                        yield file, relPath
            
            // Recurse into subdirectories
            for dir in keptDirs do
                if not (isIgnoredPath (Path.GetRelativePath(root, dir))) then
                    walk dir
                    
        walk root
    }

let resetSyncTarget (target: string) =
    Directory.CreateDirectory(target) |> ignore
    for child in Directory.GetFileSystemEntries(target) do
        let childName = Path.GetFileName(child)
        if not (preservedTargetNames.Contains(childName)) then
            if Directory.Exists(child) && not (File.GetAttributes(child).HasFlag(FileAttributes.ReparsePoint)) then
                Directory.Delete(child, true)
            else
                File.Delete(child)

let copySyncFiles (source: string) (target: string) =
    resetSyncTarget target
    for srcFile, relPath in iterSyncFiles source do
        let destFile = Path.Combine(target, relPath)
        Directory.CreateDirectory(Path.GetDirectoryName(destFile)) |> ignore
        File.Copy(srcFile, destFile, true)

// Backup
let createBackup (source: string) (skillName: string) : bool =
    let timestamp = DateTime.Now.ToString("yyyyMMdd_HHmmss")
    let backupPath = Path.Combine(backupDir, $"{skillName}_{timestamp}")
    
    // Backup verzeichnis löschen falls es existiert
    if Directory.Exists(backupPath) then
        try
            Directory.Delete(backupPath, true)
            log $"Removed existing backup: {backupPath}" "INFO"
        with ex ->
            log $"Failed to remove existing backup {backupPath}: {ex.Message}" "ERROR"
            false
    
    try
        let rec copyRecursively (src: string) (dst: string) =
            if Directory.Exists(src) then
                Directory.CreateDirectory(dst) |> ignore
                for file in Directory.GetFiles(src) do
                    let fileName = Path.GetFileName(file)
                    if not (ignoredNames.Contains(fileName) || fileName.EndsWith(".pyc")) then
                        File.Copy(file, Path.Combine(dst, fileName))
                for dir in Directory.GetDirectories(src) do
                    let dirName = Path.GetFileName(dir)
                    if not (ignoredNames.Contains(dirName) || dirName.EndsWith(".pyc")) then
                        copyRecursively dir (Path.Combine(dst, dirName))
        
        copyRecursively source backupPath
        log $"Backup created: {backupPath}" "INFO"
        true
    with ex ->
        log $"Backup failed: {ex.Message}" "ERROR"
        false

// Hash-Vergleich
let getFileHash (filePath: string) : string =
    if not (File.Exists(filePath)) then ""
    else
        use sha256 = SHA256.Create()
        use stream = File.OpenRead(filePath)
        let hash = sha256.ComputeHash(stream)
        let sb = StringBuilder()
        for b in hash do
            sb.Append(b.ToString("x2")) |> ignore
        sb.ToString()

// Sync Richtung ClawHub → Git
let syncToGit (skillName: string) (dryRun: bool) : bool =
    let source = Path.Combine(clawHubDir, skillName)
    let target = Path.Combine(gitDir, skillName)
    
    if not (validateSkill source) then
        false
    else
        // Backup vor Änderungen (nur wenn target existiert)
        if not dryRun && Directory.Exists(target) then
            createBackup target skillName |> ignore
        
        // Änderungen erkennen
        let changes = ResizeArray<string>()
        for srcFile, relPath in iterSyncFiles source do
            let tgtFile = Path.Combine(target, relPath)
            if not (File.Exists(tgtFile)) then
                changes.Add($"ADD {relPath}")
            elif getFileHash srcFile <> getFileHash tgtFile then
                changes.Add($"UPDATE {relPath}")
        
        // Dry-Run Report
        if dryRun then
            log $"DRY-RUN: {skillName} - {changes.Count} changes" "INFO"
            for change in changes do
                log $"  {change}" "INFO"
            true
        else
            // Echte Synchronisation
            log $"SYNC: {skillName} - Applying {changes.Count} changes" "INFO"
            copySyncFiles source target
            log $"SYNC: {skillName} - Complete" "INFO"
            true

// Sync Richtung Git → ClawHub
let syncToClawhub (skillName: string) (dryRun: bool) : bool =
    let source = Path.Combine(gitDir, skillName)
    let target = Path.Combine(clawHubDir, skillName)
    
    if not (validateSkill source) then
        false
    else
        // Backup vor Änderungen (nur wenn target existiert)
        if not dryRun && Directory.Exists(target) then
            createBackup target skillName |> ignore

        // Änderungen erkennen (gleiche Logik wie oben)
        let changes = ResizeArray<string>()
        for srcFile, relPath in iterSyncFiles source do
            let tgtFile = Path.Combine(target, relPath)
            if not (File.Exists(tgtFile)) then
                changes.Add($"ADD {relPath}")
            elif getFileHash srcFile <> getFileHash tgtFile then
                changes.Add($"UPDATE {relPath}")

        // Dry-Run Report
        if dryRun then
            log $"DRY-RUN: {skillName} - {changes.Count} changes" "INFO"
            for change in changes do
                log $"  {change}" "INFO"
            true
        else
            // Echte Synchronisation
            log $"SYNC: {skillName} - Applying {changes.Count} changes" "INFO"
            copySyncFiles source target
            log $"SYNC: {skillName} - Complete" "INFO"
            true

// Hauptfunktion
[<EntryPoint>]
let main argv =
    let args = argv |> List.ofArray
    
    let skillName = 
        match args |> List.tryFindIndex (fun x -> x = "--skill") with
        | Some i when i + 1 < args.Length -> args.[i + 1]
        | _ -> failwith "Missing --skill argument"
    
    let direction = 
        match args |> List.tryFindIndex (fun x -> x = "--direction") with
        | Some i when i + 1 < args.Length -> args.[i + 1]
        | _ -> failwith "Missing --direction argument"
    
    let dryRun = args |> List.contains "--dry-run"
    
    log $"Starting sync: {skillName} ({direction})" "INFO"
    
    let success = 
        if direction = "to-git" then
            syncToGit skillName dryRun
        else
            syncToClawhub skillName dryRun
    
    if not success then
        log "Sync failed" "ERROR"
        1
    else
        log "Sync completed" "INFO"
        0
