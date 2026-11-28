// abstraction-provenance: {"artifact_sha256": "35cc8ca3691c2f6c4238e246fa7a1469ee21206e6d6a31d5990079691cc66d2f", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "fsharp"}
// sync_agent.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

/// <summary>
/// Permanenter ClawHub ↔ Git Sync Agent
/// Multi-Node fähig, stündliche Ausführung
/// </summary>

open System
open System.IO
open System.Text.Json
open System.Diagnostics
open System.Collections.Generic

// Import sync functions
#load "/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.fsx"
open SyncClawHubGit

let CLAWHUB_DIR = Path.Combine("/home/openclaw/.openclaw/workspace/skills")
let GIT_DIR = Path.Combine("/home/openclaw/.openclaw/workspace/git/skills")
let STATE_FILE = Path.Combine("/home/openclaw/.openclaw/workspace/db/sync_state.json")

// Root directory for backups
let BACKUP_ROOT = Path.Combine("/home/openclaw/.openclaw/workspace/backups/sync_agent")

type SyncState = {
    sync_history: list<obj>
    pending: list<string>
}

type SyncResult =
    | SyncedToGit
    | SyncedToClawHub
    | UpdatedGit
    | UpdatedClawHub
    | NoChange
    | Error

let load_state () : SyncState =
    /// Lädt den Sync-State
    if File.Exists(STATE_FILE) then
        let json = File.ReadAllText(STATE_FILE)
        JsonSerializer.Deserialize<SyncState>(json)
    else
        { sync_history = []; pending = [] }

let save_state (state: SyncState) =
    /// Speichert den Sync-State
    Directory.CreateDirectory(Path.GetDirectoryName(STATE_FILE)) |> ignore
    let json = JsonSerializer.Serialize(state, options=JsonSerializerOptions(WriteIndented=true))
    File.WriteAllText(STATE_FILE, json)

let get_all_skills () : Set<string> =
    /// Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen.
    let isValidSkillDir (dirInfo: DirectoryInfo) =
        not dirInfo.Name.StartsWith(".") && 
        not dirInfo.Name.StartsWith("_") && 
        File.Exists(Path.Combine(dirInfo.FullName, "SKILL.md"))
    
    let clawhub_skills = 
        Directory.GetDirectories(CLAWHUB_DIR)
        |> Array.map (fun path -> DirectoryInfo(path))
        |> Array.filter isValidSkillDir
        |> Array.map (fun di -> di.Name)
        |> set
    
    let git_skills = 
        Directory.GetDirectories(GIT_DIR)
        |> Array.map (fun path -> DirectoryInfo(path))
        |> Array.filter isValidSkillDir
        |> Array.map (fun di -> di.Name)
        |> set
    
    Set.union clawhub_skills git_skills

let init_git_repo (skill_path: string) (skill_name: string) =
    /// Initialisiert Git-Repo wenn nötig
    let git_dir = Path.Combine(skill_path, ".git")
    if not (Directory.Exists(git_dir)) then
        Environment.CurrentDirectory <- skill_path
        let startInfo = ProcessStartInfo("git", "init")
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        use proc = Process.Start(startInfo)
        proc.WaitForExit()
        
        let startInfo2 = ProcessStartInfo("git", "add .")
        startInfo2.UseShellExecute <- false
        startInfo2.RedirectStandardOutput <- true
        startInfo2.RedirectStandardError <- true
        use proc2 = Process.Start(startInfo2)
        proc2.WaitForExit()
        
        let startInfo3 = ProcessStartInfo("git", $"commit -m \"Initial commit: {skill_name} skill\"")
        startInfo3.UseShellExecute <- false
        startInfo3.RedirectStandardOutput <- true
        startInfo3.RedirectStandardError <- true
        use proc3 = Process.Start(startInfo3)
        proc3.WaitForExit()
        
        log $"Git initialized for {skill_name}"

let backup_skill_dir (skill_path: string) (skill_name: string) =
    /// Creates a timestamped tar.gz backup of a skill directory.
    if Directory.Exists(skill_path) then
        let timestamp = DateTime.Now.ToString("yyyyMMddHHmmss")
        let backup_dir = Path.Combine(BACKUP_ROOT, timestamp)
        Directory.CreateDirectory(backup_dir) |> ignore
        let archive_name = $"{skill_name}_{timestamp}.tar.gz"
        let archive_path = Path.Combine(backup_dir, archive_name)
        // Note: F# doesn't have built-in tar support, so we'll use shell command
        let startInfo = ProcessStartInfo("tar", $"-czf \"{archive_path}\" -C \"{skill_path}\" .")
        startInfo.UseShellExecute <- false
        use proc = Process.Start(startInfo)
        proc.WaitForExit()
        log $"Backup created for {skill_name} at {archive_path}"

let get_hashes (skill_dir: string) : Map<string, string> =
    /// Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner.
    let rec walk_directory (current_dir: string) (acc: Map<string, string>) : Map<string, string> =
        let dir_info = DirectoryInfo(current_dir)
        let files = dir_info.GetFiles()
        let new_acc = 
            files 
            |> Array.fold (fun map file ->
                if not (file.FullName.Contains(".git")) then
                    let relative_path = file.FullName.Substring(skill_dir.Length + 1)
                    map.Add(relative_path, get_file_hash file.FullName)
                else
                    map
            ) acc
        
        dir_info.GetDirectories()
        |> Array.fold (fun map sub_dir ->
            if not (sub_dir.Name = ".git") then
                walk_directory sub_dir.FullName map
            else
                map
        ) new_acc
    
    walk_directory skill_dir Map.empty

let sync_skill_bidirectional (skill_name: string) (dry_run: bool) : SyncResult =
    /// Bidirektionale Synchronisation eines Skills
    let clawhub_path = Path.Combine(CLAWHUB_DIR, skill_name)
    let git_path = Path.Combine(GIT_DIR, skill_name)

    // Fall 1: Nur in ClawHub → zu Git
    if Directory.Exists(clawhub_path) && not (Directory.Exists(git_path)) then
        log $"NEW in ClawHub: {skill_name} → syncing to Git"
        if not dry_run then
            backup_skill_dir clawhub_path $"{skill_name}_clawhub"
        if sync_to_git skill_name dry_run then
            if not dry_run then
                init_git_repo git_path skill_name
            SyncedToGit

    // Fall 2: Nur in Git → zu ClawHub
    elif Directory.Exists(git_path) && not (Directory.Exists(clawhub_path)) then
        log $"NEW in Git: {skill_name} → syncing to ClawHub"
        if not dry_run then
            backup_skill_dir git_path $"{skill_name}_git"
        if sync_to_clawhub skill_name dry_run then
            SyncedToClawHub
        else
            Error

    // Fall 3: In beiden vorhanden → Vergleiche Timestamps
    elif Directory.Exists(clawhub_path) && Directory.Exists(git_path) then
        // --- MODIFIZIERTE LOGIK: Robusterer Datei-Hash-Vergleich ---
        
        // Stelle sicher, dass beide als gültige Skills validiert werden
        if not (validate_skill clawhub_path) then
            log $"Validation failed for ClawHub skill: {skill_name}" "ERROR"
            Error
        elif not (validate_skill git_path) then
            log $"Validation failed for Git skill: {skill_name}" "ERROR"
            Error
        else
            // Berechne Hashes für clawhub und git
            let clawhub_hashes = get_hashes clawhub_path
            let git_hashes = get_hashes git_path
            
            if clawhub_hashes <> git_hashes then
                log $"Content difference detected for: {skill_name}"
                
                // Einfache (aber oft ausreichende) Logik: Wenn clawhub neuer ist, lade hoch.
                // Eine detailliertere Strategie (z.B. welche Version von Git übernehmen)
                // könnte hier implementiert werden, falls nötig.
                // Für jetzt: Wenn sie sich unterscheiden, priorisieren wir ClawHub > Git
                // und aktualisieren Git.
                
                let clawhub_time = FileInfo(clawhub_path).LastWriteTime
                let git_time = FileInfo(git_path).LastWriteTime
                let direction = if clawhub_time >= git_time then "to-git" else "to-clawhub"
                log $"UPDATE: {skill_name} → syncing {direction}"
                if not dry_run then
                    backup_skill_dir clawhub_path $"{skill_name}_clawhub"
                    backup_skill_dir git_path $"{skill_name}_git"
                let sync_func = if direction = "to-git" then sync_to_git else sync_to_clawhub
                if sync_func skill_name dry_run then
                    if not dry_run && direction = "to-git" then
                        Environment.CurrentDirectory <- git_path
                        let startInfo = ProcessStartInfo("git", "add .")
                        startInfo.UseShellExecute <- false
                        startInfo.RedirectStandardOutput <- true
                        use proc = Process.Start(startInfo)
                        proc.WaitForExit()
                        
                        let startInfo2 = ProcessStartInfo("git", $"commit -m \"Sync from ClawHub content diff: {DateTime.Now.ToString("yyyy-MM-dd HH:mm")}\"")
                        startInfo2.UseShellExecute <- false
                        startInfo2.RedirectStandardOutput <- true
                        use proc2 = Process.Start(startInfo2)
                        proc2.WaitForExit()
                    
                    if direction = "to-git" then UpdatedGit else UpdatedClawHub
                else
                    log $"Failed to sync {skill_name} to Git after content diff" "ERROR"
                    Error
            else
                log $"Content is identical for: {skill_name}"
                NoChange
    else
        NoChange

let main argv =
    /// Hauptfunktion des Sync-Agents
    let dry_run = Array.contains "--dry-run" argv
    
    log "=== ClawHub ↔ Git Sync Agent gestartet ==="
    
    let state = load_state()
    let all_skills = get_all_skills()
    log $"Gefundene Skills: {Set.count all_skills}"
    
    let results = Dictionary<string, ResizeArray<string>>()
    results.["synced_to_git"] <- ResizeArray()
    results.["synced_to_clawhub"] <- ResizeArray()
    results.["updated_git"] <- ResizeArray()
    results.["updated_clawhub"] <- ResizeArray()
    results.["no_change"] <- ResizeArray()
    results.["errors"] <- ResizeArray()
    
    for skill in Set.toArray all_skills |> Array.sort do
        try
            let result = sync_skill_bidirectional skill dry_run
            match result with
            | SyncedToGit -> results.["synced_to_git"].Add(skill)
            | SyncedToClawHub -> results.["synced_to_clawhub"].Add(skill)
            | UpdatedGit -> results.["updated_git"].Add(skill)
            | UpdatedClawHub -> results.["updated_clawhub"].Add(skill)
            | NoChange -> results.["no_change"].Add(skill)
            | Error -> results.["errors"].Add(skill)
        with
        | ex ->
            log $"ERROR syncing {skill}: {ex.Message}" "ERROR"
            results.["errors"].Add(skill)
    
    // Zusammenfassung
    log "\n=== SYNC ZUSAMMENFASSUNG ==="
    log $"Neu in Git: {results.["synced_to_git"].Count} - [{String.Join(", ", results.["synced_to_git"])}]"
    log $"Neu in ClawHub: {results.["synced_to_clawhub"].Count} - [{String.Join(", ", results.["synced_to_clawhub"])}]"
    log $"Git aktualisiert: {results.["updated_git"].Count} - [{String.Join(", ", results.["updated_git"])}]"
    log $"ClawHub aktualisiert: {results.["updated_clawhub"].Count} - [{String.Join(", ", results.["updated_clawhub"])}]"
    log $"Keine Änderung: {results.["no_change"].Count}"
    log $"Fehler: {results.["errors"].Count} - [{String.Join(", ", results.["errors"])}]"
    
    // Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
    if not dry_run then
        let mutable history = 
            if state.sync_history.IsSome then state.sync_history.Value else []
        
        let new_entry = {| 
            timestamp = DateTime.Now.ToString("o")
            results = results
        |}
        
        history <- new_entry :: history |> List.take 100
        let new_state = { state with sync_history = Some(history) }
        save_state new_state
    
    log "=== Sync Agent beendet ===\n"
    0

[<EntryPoint>]
let entryPoint argv =
    main argv
