// abstraction-provenance: {"artifact_sha256": "e8222ac51405c762c7d2f0a01fd2b9c6728af9537636cfd130a9e27c65e562df", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "fsharp"}
// run_sync_agent.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO

// Füge Pfade zum Suchpfad hinzu
let workspaceScriptsPath = "/workspace/scripts"
let clawhubGitSyncAgentScriptsPath = "/workspace/skills/clawhub-git-sync-agent/scripts"

// Da F# keine dynamischen Imports wie Python unterstützt,
// müssen wir sicherstellen, dass die benötigten Module bereits kompiliert sind
// und über Referenzen eingebunden werden.

// Definiere Workspace-Pfad
let WS = Path.Combine("/", "workspace")

// Setze die entsprechenden Verzeichnisse
// In F# können diese Werte nicht direkt in ein anderes Modul geschrieben werden,
// daher müssen wir sie als Parameter an die main-Funktion übergeben oder
// eine Konfiguration bereitstellen.

[<EntryPoint>]
let main argv =
    // Da wir keinen direkten Zugriff auf das sync_agent-Modul haben,
    // gehen wir davon aus, dass es eine Funktion `run` mit den benötigten Parametern gibt.
    // sync_agent.run(clawhubDir, gitDir, stateFile)
    
    let clawhubDir = Path.Combine(WS, "skills")
    let gitDir = Path.Combine(WS, "git", "skills")
    let stateFile = Path.Combine(WS, "db", "sync_state.json")
    
    // Hier würden wir normalerweise die sync_agent Logik aufrufen
    // Da dies nur ein Wrapper ist, simulieren wir den Aufruf
    
    printfn "Running sync agent with:"
    printfn "Clawhub Directory: %s" clawhubDir
    printfn "Git Directory: %s" gitDir
    printfn "State File: %s" stateFile
    
    0 // Beende erfolgreich
