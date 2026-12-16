// abstraction-provenance: {"artifact_sha256": "ab004b2d2dd87107501d5caca9ad2ea37d7b9ebb889ad0dc56d221d9bc897bde", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "fsharp"}
// update_docs_db.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

open System
open System.Data.SQLite
open System.IO
open System.Xml.Linq
open System.Collections.Generic
open System.Text.RegularExpressions

[<Literal>]
let WORKSPACE = "/home/openclaw/.openclaw/workspace"
let DB_PATH = Path.Combine(WORKSPACE, "db", "docs.db")

/// Extrahiert die erste Zeile einer Markdown-Datei als Beschreibung
let getDescription (mdFile: FileInfo) =
    try
        use reader = new StreamReader(mdFile.FullName)
        let firstLine = reader.ReadLine().Trim()
        if firstLine.StartsWith("#") then
            firstLine.TrimStart('#').Trim()
        else
            if firstLine.Length > 50 then
                firstLine.Substring(0, 50) + "..."
            else
                firstLine
    with _ -> "Dokumentation"

/// Gibt das letzte Änderungsdatum als String zurück
let getMTime (mdFile: FileInfo) =
    try
        let mtime = mdFile.LastWriteTime
        mtime.ToString("yyyy-MM-dd")
    with _ -> "2026-04-18"

/// Scannt alle .md Dateien im Workspace und gibt eine Liste von Dokumenten zurück
let scanDocumentations () =
    let workspace = new DirectoryInfo(WORKSPACE)
    let docs = new List<Map<string, obj>>()

    // Hauptverzeichnis
    for mdFile in workspace.GetFiles("*.md", SearchOption.TopDirectoryOnly) do
        if mdFile.Exists && not mdFile.Attributes.HasFlag(FileAttributes.ReparsePoint) then
            docs.Add([
                "name", box mdFile.Name
                "path", box "/"
                "category", box "main"
                "description", box (getDescription mdFile)
                "type", box "doc"
                "has_symlink", box false
                "symlink_path", box null
                "last_update", box (getMTime mdFile)
            ])

    // WebSearch Verzeichnis
    let websearchDir = Path.Combine(WORKSPACE, "websearch")
    if Directory.Exists(websearchDir) then
        for mdFile in new DirectoryInfo(websearchDir).GetFiles("*.md", SearchOption.TopDirectoryOnly) do
            let docType = if mdFile.Name.Contains("GUIDE") then "guide" else "config"
            docs.Add([
                "name", box mdFile.Name
                "path", box "websearch/"
                "category", box "websearch"
                "description", box (getDescription mdFile)
                "type", box docType
                "has_symlink", box true
                "symlink_path", box (sprintf "websearch/%s" mdFile.Name)
                "last_update", box (getMTime mdFile)
            ])

    // MCP Verzeichnis
    let mcpDir = Path.Combine(WORKSPACE, "mcp")
    if Directory.Exists(mcpDir) then
        for mdFile in new DirectoryInfo(mcpDir).GetFiles("*.md", SearchOption.TopDirectoryOnly) do
            let isSymlink = mdFile.Attributes.HasFlag(FileAttributes.ReparsePoint)
            let symlinkPath = 
                if isSymlink then
                    try
                        File.ReadSymbolicLink(mdFile.FullName)
                    with _ -> null
                else
                    null
            let docType = if isSymlink then "symlink" else "guide"
            docs.Add([
                "name", box mdFile.Name
                "path", box "mcp/"
                "category", box "mcp"
                "description", box (getDescription mdFile)
                "type", box docType
                "has_symlink", box isSymlink
                "symlink_path", box symlinkPath
                "last_update", box (getMTime mdFile)
            ])

    // Docs-Unterverzeichnisse
    let docsDir = Path.Combine(WORKSPACE, "docs")
    if Directory.Exists(docsDir) then
        for subdir in new DirectoryInfo(docsDir).GetDirectories() do
            if subdir.Exists then
                for mdFile in subdir.GetFiles("*.md", SearchOption.TopDirectoryOnly) do
                    docs.Add([
                        "name", box mdFile.Name
                        "path", box (sprintf "docs/%s/" subdir.Name)
                        "category", box subdir.Name
                        "description", box (getDescription mdFile)
                        "type", box "doc"
                        "has_symlink", box false
                        "symlink_path", box null
                        "last_update", box (getMTime mdFile)
                    ])

    // Cluster, Memory, Reports, Skills
    let categories = ["cluster"; "memory"; "reports"; "skills"]
    for category in categories do
        let catDir = Path.Combine(WORKSPACE, category)
        if Directory.Exists(catDir) then
            for mdFile in new DirectoryInfo(catDir).GetFiles("*.md", SearchOption.TopDirectoryOnly) do
                docs.Add([
                    "name", box mdFile.Name
                    "path", box (sprintf "%s/" category)
                    "category", box category
                    "description", box (getDescription mdFile)
                    "type", box "doc"
                    "has_symlink", box false
                    "symlink_path", box null
                    "last_update", box (getMTime mdFile)
                ])

    docs

/// Aktualisiert die docs.db mit allen gefundenen Dokumenten
let updateDatabase (docs: seq<Map<string, obj>>) =
    use conn = new SQLiteConnection(sprintf "Data Source=%s" DB_PATH)
    conn.Open()
    use cmd = conn.CreateCommand()
    
    // Lösche alte Einträge (außer config)
    cmd.CommandText <- "DELETE FROM documents WHERE category != 'config'"
    cmd.ExecuteNonQuery() |> ignore

    // Füge neue ein
    let inserted = ref 0
    for doc in docs do
        use cmd = conn.CreateCommand()
        cmd.CommandText <- """
            INSERT INTO documents 
            (name, path, category, description, type, has_symlink, symlink_path, last_update)
            VALUES (@name, @path, @category, @description, @type, @has_symlink, @symlink_path, @last_update)
        """
        cmd.Parameters.AddWithValue("@name", doc.["name"]) |> ignore
        cmd.Parameters.AddWithValue("@path", doc.["path"]) |> ignore
        cmd.Parameters.AddWithValue("@category", doc.["category"]) |> ignore
        cmd.Parameters.AddWithValue("@description", doc.["description"]) |> ignore
        cmd.Parameters.AddWithValue("@type", doc.["type"]) |> ignore
        cmd.Parameters.AddWithValue("@has_symlink", if box doc.["has_symlink"] = null then 0 else (bool doc.["has_symlink"])) |> ignore
        cmd.Parameters.AddWithValue("@symlink_path", if box doc.["symlink_path"] = null then DBNull.Value else doc.["symlink_path"]) |> ignore
        cmd.Parameters.AddWithValue("@last_update", doc.["last_update"]) |> ignore
        cmd.ExecuteNonQuery() |> ignore
        incr inserted

    conn.Close()
    !inserted

/// Erstellt alle Exporte (JSON und CSV)
let exportAll () =
    use conn = new SQLiteConnection(sprintf "Data Source=%s" DB_PATH)
    conn.Open()
    use cmd = conn.CreateCommand()
    
    let tables = ["documents"; "skills"; "symlinks"]
    for table in tables do
        cmd.CommandText <- sprintf "SELECT * FROM %s" table
        use adapter = new SQLiteDataAdapter(cmd.CommandText, conn)
        let dt = new System.Data.DataTable()
        adapter.Fill(dt) |> ignore

        // JSON Export
        let jsonPath = Path.Combine(WORKSPACE, sprintf "db_%s.json" table)
        let json = 
            dt.AsEnumerable()
            |> Seq.map (fun row -> 
                row.Table.Columns 
                |> Seq.cast<DataColumn>()
                |> Seq.map (fun col -> col.ColumnName, row.[col])
                |> Map.ofSeq
            )
            |> Newtonsoft.Json.JsonConvert.SerializeObject
            |> fun s -> Newtonsoft.Json.JsonConvert.DeserializeObject<s>(s) 
            |> Newtonsoft.Json.JsonConvert.SerializeObject
        File.WriteAllText(jsonPath, json)
        printfn "✅ %s" jsonPath

        // CSV Export
        let csvPath = Path.Combine(WORKSPACE, sprintf "db_%s.csv" table)
        use writer = new StreamWriter(csvPath)
        // Header
        let headers = dt.Columns |> Seq.cast<DataColumn> |> Seq.map (fun c -> c.ColumnName) |> String.concat ","
        writer.WriteLine(headers)
        // Rows
        for row in dt.AsEnumerable() do
            let values = 
                dt.Columns 
                |> Seq.cast<DataColumn>() 
                |> Seq.map (fun col -> 
                    let v = row.[col]
                    if v = null || v = DBNull.Value then ""
                    else 
                        let s = v.ToString()
                        if s.Contains(",") || s.Contains("\"") || s.Contains("\n") then
                            "\"" + s.Replace("\"", "\"\"") + "\""
                        else
                            s
                )
                |> String.concat ","
            writer.WriteLine(values)
        printfn "✅ %s" csvPath

    conn.Close()

[<EntryPoint>]
let main _ =
    printfn "%s" (String.replicate 60 "=")
    printfn "DOCS.DB UPDATER"
    printfn "%s" (String.replicate 60 "=")

    printfn "\n--- Scanne Dokumentationen ---"
    let docs = scanDocumentations()
    printfn "Gefunden: %d Dokumente" docs.Length

    printfn "\n--- Aktualisiere docs.db ---"
    let inserted = updateDatabase docs
    printfn "✅ %d Dokumente in docs.db aktualisiert" inserted

    printfn "\n--- Erstelle Exporte ---"
    exportAll()

    printfn "\n" + String.replicate 60 "="
    printfn "DOCS.DB AKTUALISIERT"
    printfn "%s" (String.replicate 60 "=")

    0
