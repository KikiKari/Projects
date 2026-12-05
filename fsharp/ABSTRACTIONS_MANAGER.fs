// abstraction-provenance: {"artifact_sha256": "8e50c89918729f4cac07e08bd64559961b498f408742545198b3b6c67b39d7cc", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "fsharp"}
// ABSTRACTIONS_MANAGER.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

/// Skill-Einstieg fuer den kanonischen Abstractions Manager.
module AbstractionsManager

open System
open System.Diagnostics
open System.IO

let kanonischerManager =
    "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py"

[<EntryPoint>]
let main _ =
    if not (File.Exists kanonischerManager) then
        eprintfn "Kanonischer Abstractions Manager fehlt: %s" kanonischerManager
        1
    else
        let startInfo =
            ProcessStartInfo(FileName = "python3", UseShellExecute = false)
        startInfo.ArgumentList.Add kanonischerManager
        use prozess = Process.Start startInfo
        prozess.WaitForExit()
        prozess.ExitCode
