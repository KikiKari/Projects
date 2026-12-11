// abstraction-provenance: {"artifact_sha256": "e4d571c36f912915cc3d05b7b551c86c726601d6ba4ac72a03fcad4c2141235d", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "fsharp"}
// sync_git_to_clawhub.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

module SyncGitToClawhub

open System.IO
open SyncClawhubGit

// Die 4 Git-Repos die zu ClawHub müssen
let gitRepos = [
    "abstractions-utils"
    "sub-agents-utils"
    "multi-nodes-utils"
    "Abstraktionen"
]

[<EntryPoint>]
let main _ =
    // Check if in git/
    let gitPath = "/home/openclaw/.openclaw/workspace/git"
    for repo in gitRepos do
        let repoPath = Path.Combine(gitPath, repo)
        if File.Exists(repoPath) || Directory.Exists(repoPath) then
            log (sprintf "Syncing %s from Git to ClawHub..." repo)
            // Rename für sync function
            // Skip - ist kein Skill
            if repo <> "Abstraktionen" then
                syncToClawhub repo false
                log (sprintf "✅ %s synced to ClawHub" repo)
    0
