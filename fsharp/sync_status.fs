// abstraction-provenance: {"artifact_sha256": "b5704ea4c12c07247108d098b5aa4818afb7dc5976a8da3dd50bc0350518c7ac", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "fsharp"}
// sync_status.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.Globalization
open System.IO
open System.Text.Json

module SyncStatus =

    let private clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
    let private gitDir = "/home/openclaw/.openclaw/workspace/git/skills"
    let private stateFile = "/home/openclaw/.openclaw/workspace/db/sync_state.json"

    type SkillStatus =
        {
            Name: string
            InClawhub: bool
            InGit: bool
            HasGitRepo: bool
            Status: string
            LastModifiedClawhub: string option
            LastModifiedGit: string option
        }

    let check_skill_status (skillName: string) : SkillStatus =
        let clawhubPath = Path.Combine(clawhubDir, skillName)
        let gitPath = Path.Combine(gitDir, skillName)
        let inClawhub = Directory.Exists(clawhubPath) || File.Exists(clawhubPath)
        let inGit = Directory.Exists(gitPath) || File.Exists(gitPath)

        let mutable status = "unknown"
        let mutable lastModifiedClawhub = None
        let mutable lastModifiedGit = None

        if inClawhub && not inGit then
            status <- "only_clawhub"
        elif inGit && not inClawhub then
            status <- "only_git"
        elif inClawhub && inGit then
            try
                let clawhubFiles =
                    Directory.EnumerateFiles(clawhubPath, "*", SearchOption.AllDirectories)
                    |> Seq.toArray

                let gitFiles =
                    Directory.EnumerateFiles(gitPath, "*", SearchOption.AllDirectories)
                    |> Seq.filter (fun path -> not (path.Contains(".git", StringComparison.Ordinal)))
                    |> Seq.toArray

                let clawhubMtime =
                    clawhubFiles
                    |> Array.map File.GetLastWriteTimeUtc
                    |> Array.max

                let gitMtime =
                    gitFiles
                    |> Array.map File.GetLastWriteTimeUtc
                    |> Array.max

                lastModifiedClawhub <-
                    Some(
                        File.GetLastWriteTime(clawhubFiles |> Array.maxBy File.GetLastWriteTimeUtc)
                            .ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture)
                    )

                lastModifiedGit <-
                    Some(
                        File.GetLastWriteTime(gitFiles |> Array.maxBy File.GetLastWriteTimeUtc)
                            .ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture)
                    )

                let difference = abs (clawhubMtime.Ticks - gitMtime.Ticks)

                if difference < TimeSpan.FromSeconds(60.0).Ticks then
                    status <- "synced"
                elif clawhubMtime > gitMtime then
                    status <- "clawhub_newer"
                else
                    status <- "git_newer"
            with _ ->
                status <- "error"

        {
            Name = skillName
            InClawhub = inClawhub
            InGit = inGit
            HasGitRepo = inGit && (Directory.Exists(Path.Combine(gitPath, ".git")) || File.Exists(Path.Combine(gitPath, ".git")))
            Status = status
            LastModifiedClawhub = lastModifiedClawhub
            LastModifiedGit = lastModifiedGit
        }

    let private printCategory heading entries formatEntry =
        if entries.Count > 0 then
            printfn "%s (%d)" heading entries.Count
            for entry in entries do
                printfn "   - %s" (formatEntry entry)
            printfn ""

    let private main () =
        printfn "%s" (String.replicate 80 "=")
        printfn "ClawHub ↔ Git Sync Status"
        printfn "%s" (String.replicate 80 "=")
        printfn "Zeitpunkt: %s" (DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture))
        printfn ""

        // Alle Skills finden
        let allSkills = HashSet<string>(StringComparer.Ordinal)

        if Directory.Exists(clawhubDir) then
            Directory.GetDirectories(clawhubDir)
            |> Array.iter (fun path ->
                let name = DirectoryInfo(path).Name
                if not (name.StartsWith(".", StringComparison.Ordinal)) then
                    allSkills.Add(name) |> ignore)

        if Directory.Exists(gitDir) then
            Directory.GetDirectories(gitDir)
            |> Array.iter (fun path ->
                let name = DirectoryInfo(path).Name
                if not (name.StartsWith(".", StringComparison.Ordinal)) then
                    allSkills.Add(name) |> ignore)

        // Status-Kategorien
        let categories =
            Dictionary<string, ResizeArray<SkillStatus>>(StringComparer.Ordinal)

        for category in [ "synced"; "clawhub_newer"; "git_newer"; "only_clawhub"; "only_git"; "error" ] do
            categories.Add(category, ResizeArray<SkillStatus>())

        // Status für jeden Skill prüfen
        allSkills
        |> Seq.sortWith StringComparer.Ordinal.Compare
        |> Seq.iter (fun skill ->
            let status = check_skill_status skill
            categories.[status.Status].Add(status))

        // Ausgabe
        printfn "📊 Gesamt: %d Skills\n" allSkills.Count

        printCategory "✅ Synchronisiert" categories.["synced"] (fun s -> s.Name)

        printCategory "🔄 ClawHub neuer" categories.["clawhub_newer"] (fun s ->
            sprintf "%s (ClawHub: %s)" s.Name (Option.get s.LastModifiedClawhub))

        printCategory "🔄 Git neuer" categories.["git_newer"] (fun s ->
            sprintf "%s (Git: %s)" s.Name (Option.get s.LastModifiedGit))

        printCategory "📦 Nur in ClawHub" categories.["only_clawhub"] (fun s -> s.Name)
        printCategory "📁 Nur in Git" categories.["only_git"] (fun s -> s.Name)
        printCategory "❌ Fehler" categories.["error"] (fun s -> s.Name)

        // Informationen zur State-Datei
        if File.Exists(stateFile) then
            use document = JsonDocument.Parse(File.ReadAllText(stateFile))
            let root = document.RootElement
            let mutable lastSync = Unchecked.defaultof<JsonElement>

            if root.ValueKind = JsonValueKind.Object
               && root.TryGetProperty("last_sync", &lastSync)
               && lastSync.ValueKind <> JsonValueKind.Null then
                let lastRuns =
                    lastSync.EnumerateObject()
                    |> Seq.map (fun property -> property.Name)
                    |> Seq.toArray

                if lastRuns.Length > 0 then
                    printfn "📅 Letzter automatischer Sync: %s" lastRuns.[lastRuns.Length - 1]

        printfn "%s" (String.replicate 80 "=")

    [<EntryPoint>]
    let mainEntry _ =
        main ()
        0
