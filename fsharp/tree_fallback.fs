// abstraction-provenance: {"artifact_sha256": "31bb29018ae88d385050509aa4cab84e3d1d27b2c7fe13cc209f2664a4bb8bec", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "fsharp"}
// tree_fallback.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

module TreeFallback

open System
open System.Globalization
open System.IO
open System.Security

let WORKSPACE = "/workspace"
let DEPTH = 6
let SKIP = set [ ".git"; "node_modules"; "__pycache__"; "venv"; ".cache"; ".npm"; ".local" ]
let OUT = Path.Combine(WORKSPACE, "important", "openclaw-tree.txt")

let private isDirectory (path: string) =
    try
        Directory.Exists path
    with _ ->
        false

let private isSymlink (path: string) =
    try
        let attrs = File.GetAttributes path
        attrs.HasFlag FileAttributes.ReparsePoint
    with _ ->
        false

let private getEntries (path: string) =
    try
        Directory.EnumerateFileSystemEntries path
        |> Seq.toList
    with
    | :? UnauthorizedAccessException -> []
    | :? IOException -> []
    | :? SecurityException -> []

let private compareEntries (a: string) (b: string) =
    let aDir = isDirectory a
    let bDir = isDirectory b
    if aDir <> bDir then
        if aDir then -1 else 1
    else
        String.CompareOrdinal(Path.GetFileName a, Path.GetFileName b)

let rec private walk (path: string) (prefix: string) (depth: int) : string list =
    if depth >= DEPTH then
        []
    else
        let entries =
            getEntries path
            |> List.filter (fun e -> not (SKIP.Contains(Path.GetFileName e)))
            |> List.sortWith compareEntries

        let rec process entries =
            match entries with
            | [] -> []
            | entry :: rest ->
                let last = List.isEmpty rest
                let connector = if last then "└── " else "├── "
                let suffix = if isDirectory entry then "/" else ""
                let line = prefix + connector + Path.GetFileName entry + suffix
                let childLines =
                    if isDirectory entry && not (isSymlink entry) then
                        let extension = if last then "    " else "│   "
                        walk entry (prefix + extension) (depth + 1)
                    else
                        []
                line :: (childLines @ process rest)

        process entries

let private isoNow () =
    let now = DateTime.Now
    let basePart = now.ToString("yyyy-MM-ddTHH:mm:ss", CultureInfo.InvariantCulture)
    let micros = (now.Ticks % TimeSpan.TicksPerSecond) / 10L
    if micros = 0L then
        basePart
    else
        basePart + "." + micros.ToString("D6", CultureInfo.InvariantCulture)

[<EntryPoint>]
let main _ =
    let lines = WORKSPACE :: walk WORKSPACE "" 0
    let body = String.concat "\n" lines + "\n"
    let header =
        "# OpenClaw Workspace Tree\n" +
        "# Generiert: " + isoNow () + "\n" +
        "# Fallback (tree binary nicht verfuegbar), Tiefe " + string DEPTH + "\n" +
        "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n"
    let parent = Path.GetDirectoryName OUT
    if not (String.IsNullOrEmpty parent) then
        Directory.CreateDirectory parent |> ignore
    File.WriteAllText(OUT, header + body)
    printfn "openclaw-tree.txt aktualisiert (Fallback): %s (%d Eintraege)" OUT (List.length lines)
    0
