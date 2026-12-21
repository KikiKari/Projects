// abstraction-provenance: {"artifact_sha256": "a5dcefe2880065dd87863aaf1ae2c40ab73ffa98f506c98473799c59bd408c7d", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "fsharp"}
// update_docs_db.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

/// Scanne les fichiers de documentation et actualise docs.db pour l’espace de travail monté.
module UpdateDocsDb

open System
open System.Collections.Generic
open System.Globalization
open System.IO
open System.Security.Cryptography
open System.Text
open System.Text.Json
open System.Text.RegularExpressions
open Microsoft.Data.Sqlite

let workspace = "/workspace"
let dbPath = Path.Combine(workspace, "db", "docs.db")

let excludedParts = set [ "node_modules"; ".git"; "backups" ]

let isExcludedPath (relativePath: string) =
    relativePath.Split(
        [| Path.DirectorySeparatorChar; Path.AltDirectorySeparatorChar |],
        StringSplitOptions.RemoveEmptyEntries
    )
    |> Array.exists excludedParts.Contains

let isReparsePoint (path: string) =
    (File.GetAttributes(path) &&& FileAttributes.ReparsePoint) <> enum<FileAttributes>(0)

let iterDocs () =
    let rec walk directory =
        seq {
            for file in Directory.EnumerateFiles(directory, "*.md", SearchOption.TopDirectoryOnly) do
                let relativePath = Path.GetRelativePath(workspace, file)
                if File.Exists(file) && not (isReparsePoint file) && not (isExcludedPath relativePath) then
                    yield file

            for child in Directory.EnumerateDirectories(directory, "*", SearchOption.TopDirectoryOnly) do
                let name = Path.GetFileName(child)
                if not (excludedParts.Contains name) && not (isReparsePoint child) then
                    yield! walk child
        }

    walk workspace

let fileHash (path: string) =
    use stream = File.OpenRead(path)
    use md5 = MD5.Create()
    md5.ComputeHash(stream)
    |> Convert.ToHexString
    |> fun hash -> hash.ToLowerInvariant()

let wordCount (path: string) =
    try
        let bytes = File.ReadAllBytes(path)
        let utf8 = Encoding.GetEncoding(
            "UTF-8",
            EncoderFallback.ExceptionFallback,
            DecoderReplacementFallback("")
        )
        let text = utf8.GetString(bytes)
        Regex.Matches(text, @"\S+").Count
    with
    | _ -> 0

type DocumentRow =
    {
        Path: string
        ContentHash: string
        LastIndexed: float
        WordCount: int
    }

let buildRows () =
    let indexed = float (DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()) / 1000.0
    iterDocs ()
    |> Seq.map (fun file ->
        {
            Path = Path.GetRelativePath(workspace, file)
            ContentHash = fileHash file
            LastIndexed = indexed
            WordCount = wordCount file
        })
    |> Seq.toList

let ensureSchema (connection: SqliteConnection) =
    use command = connection.CreateCommand()
    command.CommandText <-
        """
        CREATE TABLE IF NOT EXISTS documents (
            path TEXT PRIMARY KEY,
            content_hash TEXT,
            last_indexed REAL,
            word_count INTEGER
        );

        CREATE TABLE IF NOT EXISTS tags (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            path TEXT,
            tag TEXT
        );
        """
    command.ExecuteNonQuery() |> ignore

let updateDatabase (rows: DocumentRow list) =
    use connection = new SqliteConnection($"Data Source={dbPath}")
    connection.Open()
    ensureSchema connection

    use transaction = connection.BeginTransaction()

    use deleteCommand = connection.CreateCommand()
    deleteCommand.Transaction <- transaction
    deleteCommand.CommandText <- "DELETE FROM documents"
    deleteCommand.ExecuteNonQuery() |> ignore

    use insertCommand = connection.CreateCommand()
    insertCommand.Transaction <- transaction
    insertCommand.CommandText <-
        "INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES ($path, $content_hash, $last_indexed, $word_count)"

    let pathParameter = insertCommand.Parameters.Add("$path", SqliteType.Text)
    let hashParameter = insertCommand.Parameters.Add("$content_hash", SqliteType.Text)
    let indexedParameter = insertCommand.Parameters.Add("$last_indexed", SqliteType.Real)
    let wordCountParameter = insertCommand.Parameters.Add("$word_count", SqliteType.Integer)

    for row in rows do
        pathParameter.Value <- row.Path
        hashParameter.Value <- row.ContentHash
        indexedParameter.Value <- row.LastIndexed
        wordCountParameter.Value <- row.WordCount
        insertCommand.ExecuteNonQuery() |> ignore

    transaction.Commit()

let csvValue (value: obj) =
    if isNull value || Convert.IsDBNull(value) then
        ""
    else
        Convert.ToString(value, CultureInfo.InvariantCulture)

let appendCsvRow (builder: StringBuilder) (values: seq<obj>) =
    let fields =
        values
        |> Seq.map (fun value ->
            let text = csvValue value
            if text.Contains(',') || text.Contains('"') || text.Contains('\r') || text.Contains('\n') then
                "\"" + text.Replace("\"", "\"\"") + "\""
            else
                text)
        |> Seq.toArray

    builder.Append(String.Join(",", fields)) |> ignore
    builder.Append("\r\n") |> ignore

let exportTable (table: string) =
    use connection = new SqliteConnection($"Data Source={dbPath}")
    connection.Open()

    use command = connection.CreateCommand()
    command.CommandText <- $"SELECT * FROM {table}"

    use reader = command.ExecuteReader()
    let columnNames =
        [| for index in 0 .. reader.FieldCount - 1 -> reader.GetName(index) |]

    let rows = ResizeArray<Dictionary<string, obj>>()
    let csvRows = ResizeArray<obj array>()

    while reader.Read() do
        let row = Dictionary<string, obj>()
        let values =
            Array.init reader.FieldCount (fun index ->
                let value = reader.GetValue(index)
                let normalized = if Convert.IsDBNull(value) then null else value
                row.[columnNames.[index]] <- normalized
                normalized)
        rows.Add(row)
        csvRows.Add(values)

    let jsonOptions = JsonSerializerOptions(WriteIndented = true)
    let json = JsonSerializer.Serialize(rows, jsonOptions)
    let jsonPath = Path.Combine(workspace, $"db_{table}.json")
    let csvPath = Path.Combine(workspace, $"db_{table}.csv")
    File.WriteAllText(jsonPath, json, UTF8Encoding(false))

    let csvBuilder = StringBuilder()
    if csvRows.Count > 0 then
        appendCsvRow csvBuilder (columnNames |> Array.map box)
        for row in csvRows do
            appendCsvRow csvBuilder row
    else
        appendCsvRow csvBuilder Seq.empty

    File.WriteAllText(csvPath, csvBuilder.ToString(), UTF8Encoding(false))

[<EntryPoint>]
let main _ =
    printfn "%s" (String.replicate 60 "=")
    printfn "DOCS.DB UPDATER"
    printfn "%s" (String.replicate 60 "=")

    let rows = buildRows ()
    printfn "Gefunden: %d Dokumente" rows.Length

    updateDatabase rows
    printfn "✅ %d Dokumente in docs.db aktualisiert" rows.Length

    exportTable "documents"
    exportTable "tags"
    printfn "✅ Exporte aktualisiert"

    printfn "\n%s" (String.replicate 60 "=")
    printfn "DOCS.DB AKTUALISIERT"
    printfn "%s" (String.replicate 60 "=")
    0
