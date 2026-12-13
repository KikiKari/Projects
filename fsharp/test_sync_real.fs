// abstraction-provenance: {"artifact_sha256": "63a099be5b6b9474b1dd62bcd01b62eb0173b1085da8b58376759186740efe63", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "fsharp"}
// test_sync_real.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
// auch in: OpenClaw@gateway2:scripts/test_sync_real.py
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

open System
open System.IO
open System.Diagnostics

// Log-Funktion (sinngemäß)
let log (message: string) =
    printfn "%s" message

// Sync-Funktion: kopiert Skill von ClawHub nach Git und initialisiert Repo
let syncToGit (skill: string) (dryRun: bool) : bool =
    let source = Path.Combine("/home/openclaw/.openclaw/workspace/clawhub/skills", skill)
    let target = Path.Combine("/home/openclaw/.openclaw/workspace/git/skills", skill)
    if not (Directory.Exists(source)) then
        log (sprintf "Quelle nicht gefunden: %s" source)
        false
    else
        if dryRun then
            log (sprintf "Dry-Run: würde %s nach %s kopieren" source target)
            true
        else
            try
                // Zielverzeichnis erstellen
                Directory.CreateDirectory(target) |> ignore
                // Dateien kopieren (rekursiv)
                let rec copyDir (src: string) (dst: string) =
                    Directory.CreateDirectory(dst) |> ignore
                    for file in Directory.GetFiles(src) do
                        let fileName = Path.GetFileName(file)
                        File.Copy(file, Path.Combine(dst, fileName), true)
                    for dir in Directory.GetDirectories(src) do
                        let dirName = Path.GetFileName(dir)
                        copyDir dir (Path.Combine(dst, dirName))
                copyDir source target
                // Git-Repo initialisieren, falls nicht vorhanden
                let gitDir = Path.Combine(target, ".git")
                if not (Directory.Exists(gitDir)) then
                    let psi = new ProcessStartInfo("git", "init")
                    psi.WorkingDirectory <- target
                    psi.UseShellExecute <- false
                    use p = Process.Start(psi)
                    p.WaitForExit()
                // Alle Änderungen hinzufügen und committen
                let runGit (args: string) =
                    let psi = new ProcessStartInfo("git", args)
                    psi.WorkingDirectory <- target
                    psi.UseShellExecute <- false
                    use p = Process.Start(psi)
                    p.WaitForExit()
                    p.ExitCode
                runGit "add -A" |> ignore
                runGit (sprintf "commit -m \"Sync %s\"" skill) |> ignore
                true
            with ex ->
                log (sprintf "Fehler beim Sync: %s" ex.Message)
                false

// Test: db-maintainer ClawHub → Git (ECHT)
printfn "=== TEST: db-maintainer sync (REAL) ==="
let skill = "db-maintainer"
let result = syncToGit skill false
printfn "Result: %s" (if result then "SUCCESS" else "FAILED")

// Prüfe Ergebnis
let target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer"
if Directory.Exists(target) then
    printfn "\n✅ Git-Repo erstellt: %s" target
    let rec walk (dir: string) (level: int) =
        let indent = String(' ', 2 * level)
        printfn "%s%s/" indent (Path.GetFileName(dir))
        let subindent = String(' ', 2 * (level + 1))
        for file in Directory.GetFiles(dir) do
            printfn "%s%s" subindent (Path.GetFileName(file))
        for subdir in Directory.GetDirectories(dir) do
            walk subdir (level + 1)
    walk target 0
