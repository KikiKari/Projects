// abstraction-provenance: {"artifact_sha256": "cd5d43c21be0c6aeb49f9578b15cf62eb6a0e2a9900b2cfe18b1bf9eef6824b9", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "fsharp"}
// sync_agent.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

module SyncAgent

open System
open System.IO
open System.Diagnostics
open System.Collections.Generic
open Newtonsoft.Json
open Newtonsoft.Json.Linq

// Import sync functions (assuming these are available in F#)
// Assuming sync_clawhub_git module contains these functions
let syncToGit = SyncClawHubGit.syncToGit
let syncToClawHub = SyncClawHubGit.syncToClawHub
let log = SyncClawHubGit.log
let validateSkill = SyncClawHubGit.validateSkill
let getFileHash = SyncClawHubGit.getFileHash
let iterSyncFiles = SyncClawHubGit.iterSyncFiles
let RESERVED_SKILL_NAMES = SyncClawHubGit.RESERVED_SKILL_NAMES

let CLAWHUB_DIR = Path.Combine("/home/openclaw/.openclaw/workspace/skills")
let GIT_DIR = Path.Combine("/home/openclaw/.openclaw/workspace/git/skills")
let STATE_FILE = Path.Combine("/home/openclaw/.openclaw/workspace/db/sync_state.json")

type SyncState = {
    sync_history: obj list
    pending: obj list
}

type SyncResult = {
    synced_to_git: string list
    synced_to_clawhub: string list
    updated_git: string list
    updated_clawhub: string list
    no_change: string list
    errors: string list
}

let loadState () =
    if File.Exists(STATE_FILE) then
        let json = File.ReadAllText(STATE_FILE)
        JsonConvert.DeserializeObject<SyncState>(json)
    else
        { sync_history = []; pending = [] }

let saveState (state: SyncState) =
    // Ensure the parent directory exists (handle symlink to existing directory)
    let dirInfo = Directory.GetParent(STATE_FILE)
    if not (dirInfo.Exists) then
        dirInfo.Create()
    let json = JsonConvert.SerializeObject(state, Formatting.Indented)
    File.WriteAllText(STATE_FILE, json)

let getAllSkills () =
    let getSkillsFromDir dir =
        Directory.GetDirectories(dir)
        |> Array.filter (fun d ->
            let dirName = Path.GetFileName(d)
            not (dirName.StartsWith(".")) 
            && not (RESERVED_SKILL_NAMES.Contains(dirName))
            && File.Exists(Path.Combine(d, "SKILL.md")))
        |> Array.map Path.GetFileName
        |> set
    
    let clawhubSkills = getSkillsFromDir CLAWHUB_DIR
    let gitSkills = getSkillsFromDir GIT_DIR
    Set.union clawhubSkills gitSkills

let initGitRepo (skillPath: string) (skillName: string) =
    let gitDir = Path.Combine(skillPath, ".git")
    if not (Directory.Exists(gitDir)) then
        Environment.CurrentDirectory <- skillPath
        let startInfo = ProcessStartInfo("git", "init")
        startInfo.UseShellExecute <- false
        startInfo.RedirectStandardOutput <- true
        startInfo.RedirectStandardError <- true
        use proc = Process.Start(startInfo)
        proc.WaitForExit() |> ignore
        
        let addInfo = ProcessStartInfo("git", "add .")
        addInfo.UseShellExecute <- false
        addInfo.RedirectStandardOutput <- true
        addInfo.RedirectStandardError <- true
        use addProc = Process.Start(addInfo)
        addProc.WaitForExit() |> ignore
        
        let commitMessage = $"Initial commit: {skillName} skill"
        let commitInfo = ProcessStartInfo("git", $"commit -m \"{commitMessage}\"")
        commitInfo.UseShellExecute <- false
        commitInfo.RedirectStandardOutput <- true
        commitInfo.RedirectStandardError <- true
        use commitProc = Process.Start(commitInfo)
        commitProc.WaitForExit() |> ignore
        
        log $"Git initialized for {skillName}"

let getHashes (skillDir: string) =
    let hashes = Dictionary<string, string>()
    for file_path, rel_path in iterSyncFiles skillDir do
        hashes.[rel_path] <- getFileHash file_path
    hashes

let previewChanges (sourceDir: string) (targetDir: string) =
    let changes = ResizeArray<string>()
    for src_file, rel_path in iterSyncFiles sourceDir do
        let tgt_file = Path.Combine(targetDir, rel_path)
        if not (File.Exists(tgt_file)) then
            changes.Add($"ADD {rel_path}")
        elif getFileHash(src_file) <> getFileHash(tgt_file) then
            changes.Add($"UPDATE {rel_path}")
    changes.ToArray()

let newestMtime (skillDir: string) =
    let mtimes = 
        iterSyncFiles skillDir
        |> Seq.map (fun (file_path, _) -> FileInfo(file_path).LastWriteTimeUtc.Ticks)
        |> Seq.toList
    match mtimes with
    | [] -> 0L
    | _ -> List.max mtimes

let syncSkillBidirectional (skillName: string) =
    let clawhubPath = Path.Combine(CLAWHUB_DIR, skillName)
    let gitPath = Path.Combine(GIT_DIR, skillName)
    let clawhubExists = Directory.Exists(clawhubPath)
    let gitExists = Directory.Exists(gitPath)
    
    // Fall 1: Nur in ClawHub → zu Git
    if clawhubExists && not gitExists then
        log $"NEW in ClawHub: {skillName} → syncing to Git"
        if syncToGit skillName false then
            initGitRepo gitPath skillName
            "synced_to_git"
        else
            "error"
            
    // Fall 2: Nur in Git → zu ClawHub
    elif gitExists && not clawhubExists then
        log $"NEW in Git: {skillName} → syncing to ClawHub"
        if syncToClawHub skillName false then
            "synced_to_clawhub"
        else
            "error"
            
    // Fall 3: In beiden vorhanden
    elif clawhubExists && gitExists then
        if not (validateSkill clawhubPath) then
            log $"Validation failed for ClawHub skill: {skillName}" "ERROR"
            "error"
        elif not (validateSkill gitPath) then
            log $"Validation failed for Git skill: {skillName}" "ERROR"
            "error"
        else
            let clawhubChanges = previewChanges clawhubPath gitPath
            let gitChanges = previewChanges gitPath clawhubPath
            
            if Array.isEmpty clawhubChanges && Array.isEmpty gitChanges then
                log $"Content is identical for: {skillName}"
                "no_change"
            elif not (Array.isEmpty clawhubChanges) && Array.isEmpty gitChanges then
                log $"Content difference detected for: {skillName}"
                log $"UPDATE: {skillName} ClawHub content is newer or different → syncing to Git"
                if syncToGit skillName false then
                    Environment.CurrentDirectory <- gitPath
                    let addInfo = ProcessStartInfo("git", "add .")
                    addInfo.UseShellExecute <- false
                    addInfo.RedirectStandardOutput <- true
                    use addProc = Process.Start(addInfo)
                    addProc.WaitForExit() |> ignore
                    
                    let timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm")
                    let commitInfo = ProcessStartInfo("git", $"commit -m \"Sync from ClawHub content diff: {timestamp}\"")
                    commitInfo.UseShellExecute <- false
                    commitInfo.RedirectStandardOutput <- true
                    use commitProc = Process.Start(commitInfo)
                    commitProc.WaitForExit() |> ignore
                    "updated_git"
                else
                    log $"Failed to sync {skillName} to Git after content diff" "ERROR"
                    "error"
            elif not (Array.isEmpty gitChanges) && Array.isEmpty clawhubChanges then
                log $"Content difference detected for: {skillName}"
                log $"UPDATE: {skillName} Git content is newer or different → syncing to ClawHub"
                if syncToClawHub skillName false then
                    "updated_clawhub"
                else
                    log $"Failed to sync {skillName} to ClawHub after content diff" "ERROR"
                    "error"
            else
                log $"Content difference detected for: {skillName}"
                let clawhubMtime = newestMtime clawhubPath
                let gitMtime = newestMtime gitPath
                if clawhubMtime >= gitMtime then
                    log $"UPDATE: {skillName} ClawHub content is newer or different → syncing to Git"
                    if syncToGit skillName false then
                        Environment.CurrentDirectory <- gitPath
                        let addInfo = ProcessStartInfo("git", "add .")
                        addInfo.UseShellExecute <- false
                        addInfo.RedirectStandardOutput <- true
                        use addProc = Process.Start(addInfo)
                        addProc.WaitForExit() |> ignore
                        
                        let timestamp = DateTime.Now.ToString("yyyy-MM-dd HH:mm")
                        let commitInfo = ProcessStartInfo("git", $"commit -m \"Sync from ClawHub content diff: {timestamp}\"")
                        commitInfo.UseShellExecute <- false
                        commitInfo.RedirectStandardOutput <- true
                        use commitProc = Process.Start(commitInfo)
                        commitProc.WaitForExit() |> ignore
                        "updated_git"
                    else
                        log $"Failed to sync {skillName} to Git after content diff" "ERROR"
                        "error"
                else
                    log $"UPDATE: {skillName} Git content is newer or different → syncing to ClawHub"
                    if syncToClawHub skillName false then
                        "updated_clawhub"
                    else
                        log $"Failed to sync {skillName} to ClawHub after content diff" "ERROR"
                        "error"
    else
        "no_change"

let main () =
    log "=== ClawHub ↔ Git Sync Agent gestartet ==="
    
    // Load previous state
    let state = loadState ()
    let allSkills = getAllSkills ()
    log $"Gefundene Skills: {Set.count allSkills}"
    
    // Dry-Run Phase: only report changes, no actual modifications
    log "--- Dry-Run Phase Start ---"
    for skill in Set.toArray allSkills |> Array.sort do
        // Perform dry-run sync in both directions to capture potential changes
        syncToGit skill true |> ignore
        syncToClawHub skill true |> ignore
    log "--- Dry-Run Phase End ---"
    
    let mutable results = {
        synced_to_git = []
        synced_to_clawhub = []
        updated_git = []
        updated_clawhub = []
        no_change = []
        errors = []
    }
    
    // Actual Sync Phase
    for skill in Set.toArray allSkills |> Array.sort do
        try
            let result = syncSkillBidirectional skill
            match result with
            | "synced_to_git" -> results <- { results with synced_to_git = skill :: results.synced_to_git }
            | "synced_to_clawhub" -> results <- { results with synced_to_clawhub = skill :: results.synced_to_clawhub }
            | "updated_git" -> results <- { results with updated_git = skill :: results.updated_git }
            | "updated_clawhub" -> results <- { results with updated_clawhub = skill :: results.updated_clawhub }
            | "no_change" -> results <- { results with no_change = skill :: results.no_change }
            | "error" -> results <- { results with errors = skill :: results.errors }
            | _ -> ()
        with
        | ex ->
            log $"ERROR syncing {skill}: {ex.Message}" "ERROR"
            results <- { results with errors = skill :: results.errors }
    
    // Zusammenfassung
    log "\n=== SYNC ZUSAMMENFASSUNG ==="
    log $"Neu in Git: {List.length results.synced_to_git} - {String.Join(", ", results.synced_to_git)}"
    log $"Neu in ClawHub: {List.length results.synced_to_clawhub} - {String.Join(", ", results.synced_to_clawhub)}"
    log $"Git aktualisiert: {List.length results.updated_git} - {String.Join(", ", results.updated_git)}"
    log $"ClawHub aktualisiert: {List.length results.updated_clawhub} - {String.Join(", ", results.updated_clawhub)}"
    log $"Keine Änderung: {List.length results.no_change}"
    log $"Fehler: {List.length results.errors} - {String.Join(", ", results.errors)}"
    
    // State speichern
    let newState = {
        sync_history = [
            JObject(
                new JProperty("timestamp", DateTime.Now.ToString("o")),
                new JProperty("results", 
                    JObject(
                        new JProperty("synced_to_git", JArray.FromObject(results.synced_to_git)),
                        new JProperty("synced_to_clawhub", JArray.FromObject(results.synced_to_clawhub)),
                        new JProperty("updated_git", JArray.FromObject(results.updated_git)),
                        new JProperty("updated_clawhub", JArray.FromObject(results.updated_clawhub)),
                        new JProperty("no_change", JArray.FromObject(results.no_change)),
                        new JProperty("errors", JArray.FromObject(results.errors))
                    )
                )
            )
        ] @ state.sync_history |> List.take 100
        pending = state.pending
    }
    
    saveState newState
    log "=== Sync Agent beendet ===\n"

[<EntryPoint>]
let entryPoint args =
    main()
    0
