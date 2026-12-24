// abstraction-provenance: {"artifact_sha256": "a5ffa9f2c1f02645faebf273f2fffe3419152deba5356b3621da49aee8d67b98", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "fsharp"}
// tree_indexer_v2.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

open System
open System.Collections.Generic
open System.IO
open System.Runtime.InteropServices
open System.Security.Cryptography
open System.Text
open System.Text.Json

module NativeSqlite =
    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_open([<MarshalAs(UnmanagedType.LPUTF8Str)>] string filename, nativeint& database)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_close(nativeint database)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern nativeint sqlite3_errmsg(nativeint database)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_exec(nativeint database, [<MarshalAs(UnmanagedType.LPUTF8Str)>] string sql, nativeint callback, nativeint argument, nativeint& errorMessage)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern void sqlite3_free(nativeint pointer)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_prepare_v2(nativeint database, byte[] sql, int byteCount, nativeint& statement, nativeint& tail)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_finalize(nativeint statement)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_step(nativeint statement)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_bind_null(nativeint statement, int index)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_bind_int64(nativeint statement, int index, int64 value)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_bind_double(nativeint statement, int index, double value)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_bind_text(nativeint statement, int index, byte[] value, int byteCount, nativeint destructor)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_column_count(nativeint statement)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern nativeint sqlite3_column_name(nativeint statement, int index)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_column_type(nativeint statement, int index)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int64 sqlite3_column_int64(nativeint statement, int index)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern double sqlite3_column_double(nativeint statement, int index)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern nativeint sqlite3_column_text(nativeint statement, int index)

    [<DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)>]
    extern int sqlite3_column_bytes(nativeint statement, int index)

    [<DllImport("libc", CallingConvention = CallingConvention.Cdecl)>]
    extern int stat([<MarshalAs(UnmanagedType.LPUTF8Str)>] string path, byte[] buffer)

type private SqliteConnection(path: string) =
    let mutable database = nativeint 0

    do
        let result = NativeSqlite.sqlite3_open(path, &database)
        if result <> 0 then
            let message =
                if database = nativeint 0 then
                    sprintf "SQLite open failed with code %d" result
                else
                    Marshal.PtrToStringUTF8(NativeSqlite.sqlite3_errmsg(database))
            if database <> nativeint 0 then NativeSqlite.sqlite3_close(database) |> ignore
            failwith message

    member private _.Check(result: int) =
        if result <> 0 then
            failwith (Marshal.PtrToStringUTF8(NativeSqlite.sqlite3_errmsg(database)))

    member _.ExecuteRaw(sql: string) =
        let mutable errorMessage = nativeint 0
        let result = NativeSqlite.sqlite3_exec(database, sql, nativeint 0, nativeint 0, &errorMessage)
        if result <> 0 then
            let message =
                if errorMessage <> nativeint 0 then Marshal.PtrToStringUTF8(errorMessage)
                else Marshal.PtrToStringUTF8(NativeSqlite.sqlite3_errmsg(database))
            if errorMessage <> nativeint 0 then NativeSqlite.sqlite3_free(errorMessage)
            failwith message

    member private this.Prepare(sql: string, parameters: obj list) =
        let sqlBytes = Encoding.UTF8.GetBytes(sql + "\000")
        let mutable statement = nativeint 0
        let mutable tail = nativeint 0
        this.Check(NativeSqlite.sqlite3_prepare_v2(database, sqlBytes, sqlBytes.Length - 1, &statement, &tail))

        try
            parameters
            |> List.iteri (fun index value ->
                let parameterIndex = index + 1
                let result =
                    if isNull value then
                        NativeSqlite.sqlite3_bind_null(statement, parameterIndex)
                    else
                        match value with
                        | :? string as text ->
                            let bytes = Encoding.UTF8.GetBytes(text)
                            NativeSqlite.sqlite3_bind_text(statement, parameterIndex, bytes, bytes.Length, nativeint -1)
                        | :? int as number ->
                            NativeSqlite.sqlite3_bind_int64(statement, parameterIndex, int64 number)
                        | :? int64 as number ->
                            NativeSqlite.sqlite3_bind_int64(statement, parameterIndex, number)
                        | :? double as number ->
                            NativeSqlite.sqlite3_bind_double(statement, parameterIndex, number)
                        | :? float as number ->
                            NativeSqlite.sqlite3_bind_double(statement, parameterIndex, number)
                        | _ ->
                            NativeSqlite.sqlite3_bind_text(
                                statement,
                                parameterIndex,
                                Encoding.UTF8.GetBytes(string value),
                                Encoding.UTF8.GetByteCount(string value),
                                nativeint -1
                            )
                this.Check(result))
            statement
        with _ ->
            NativeSqlite.sqlite3_finalize(statement) |> ignore
            reraise()

    member this.Execute(sql: string, parameters: obj list) =
        let statement = this.Prepare(sql, parameters)
        try
            let result = NativeSqlite.sqlite3_step(statement)
            if result <> 101 then this.Check(result)
        finally
            NativeSqlite.sqlite3_finalize(statement) |> ignore

    member this.Query(sql: string, parameters: obj list) =
        let statement = this.Prepare(sql, parameters)
        try
            let rows = ResizeArray<Dictionary<string, obj>>()
            let mutable result = NativeSqlite.sqlite3_step(statement)

            while result = 100 do
                let row = Dictionary<string, obj>(StringComparer.Ordinal)
                let columnCount = NativeSqlite.sqlite3_column_count(statement)

                for index in 0 .. columnCount - 1 do
                    let name = Marshal.PtrToStringUTF8(NativeSqlite.sqlite3_column_name(statement, index))
                    let value =
                        match NativeSqlite.sqlite3_column_type(statement, index) with
                        | 1 -> box (NativeSqlite.sqlite3_column_int64(statement, index))
                        | 2 -> box (NativeSqlite.sqlite3_column_double(statement, index))
                        | 3 ->
                            let pointer = NativeSqlite.sqlite3_column_text(statement, index)
                            let length = NativeSqlite.sqlite3_column_bytes(statement, index)
                            let bytes = Array.zeroCreate<byte> length
                            if length > 0 then Marshal.Copy(pointer, bytes, 0, length)
                            box (Encoding.UTF8.GetString(bytes))
                        | _ -> null
                    row.[name] <- value

                rows.Add(row)
                result <- NativeSqlite.sqlite3_step(statement)

            if result <> 101 then this.Check(result)
            rows |> Seq.toList
        finally
            NativeSqlite.sqlite3_finalize(statement) |> ignore

    interface IDisposable with
        member _.Dispose() =
            if database <> nativeint 0 then
                NativeSqlite.sqlite3_close(database) |> ignore
                database <- nativeint 0

type private Entry =
    {
        FileId: string
        RootPath: string
        RelativePath: string
        Name: string
        Type: string
        Depth: int
        ParentPath: string
        SizeBytes: int64
        MtimeTimestamp: double
        MtimeIso: string
    }

type TreeIndexerV2() =
    let workspace = "/home/openclaw/.openclaw/workspace"
    let dbDirectory = Path.Combine(workspace, "db")
    let dbPath = Path.Combine(dbDirectory, "tree.db")
    let mutable connection: SqliteConnection option = None

    let ensureConnection () =
        match connection with
        | Some conn -> conn
        | None ->
            let conn = new SqliteConnection(dbPath)
            connection <- Some conn
            conn

    let unixMetadata (path: string) =
        try
            let buffer = Array.zeroCreate<byte> 256
            if NativeSqlite.stat(path, buffer) <> 0 then
                (0L, 0.0, null)
            else
                // Linux x86-64 stat layout: size at byte 48; mtime seconds/nanoseconds at 88/96.
                let size = BitConverter.ToInt64(buffer, 48)
                let seconds = BitConverter.ToInt64(buffer, 88)
                let nanoseconds = BitConverter.ToInt64(buffer, 96)
                let timestamp = float seconds + float nanoseconds / 1_000_000_000.0
                let localTime = DateTimeOffset.FromUnixTimeSeconds(seconds).AddTicks(nanoseconds / 100L).ToLocalTime().DateTime
                let fractional = localTime.ToString("ffffff").TrimEnd('0')
                let iso =
                    if fractional.Length = 0 then
                        localTime.ToString("yyyy-MM-dd'T'HH:mm:ss")
                    else
                        localTime.ToString("yyyy-MM-dd'T'HH:mm:ss") + "." + fractional
                (size, timestamp, iso)
        with _ ->
            (0L, 0.0, null)

    let normalizeRelativePath (path: string) =
        path.Replace(Path.DirectorySeparatorChar, '/').Replace(Path.AltDirectorySeparatorChar, '/')

    let generateFileId (relativePath: string) =
        let hash = MD5.HashData(Encoding.UTF8.GetBytes(relativePath))
        Convert.ToHexString(hash).Substring(0, 16).ToLowerInvariant()

    member _.InitSchemaV2() =
        let conn = ensureConnection ()

        conn.ExecuteRaw(
            """
            CREATE TABLE IF NOT EXISTS tree_entries_v2 (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                file_id TEXT UNIQUE,
                root_path TEXT NOT NULL,
                relative_path TEXT NOT NULL,
                name TEXT NOT NULL,
                type TEXT CHECK(type IN ('file', 'directory', 'symlink')),
                depth INTEGER,
                parent_path TEXT,
                size_bytes INTEGER,
                previous_size_bytes INTEGER,
                size_change_bytes INTEGER,
                mtime_timestamp REAL,
                mtime_iso TEXT,
                first_seen_timestamp REAL,
                last_seen_timestamp REAL,
                change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),
                original_name TEXT,
                original_path TEXT,
                previous_path TEXT,
                content_hash TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
            """
        )

        conn.ExecuteRaw(
            """
            CREATE TABLE IF NOT EXISTS file_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                file_id TEXT NOT NULL,
                timestamp REAL NOT NULL,
                change_type TEXT NOT NULL,
                old_path TEXT,
                new_path TEXT,
                old_size INTEGER,
                new_size INTEGER,
                FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)
            )
            """
        )

        conn.ExecuteRaw("CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)")
        conn.ExecuteRaw("CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)")
        conn.ExecuteRaw("CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)")
        conn.ExecuteRaw("CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)")
        printfn "✅ tree.db Schema v2 erstellt/aktualisiert"
        this

    member _.ScanDirectoryDetailed(rootPath: string, ?maxDepth: int) =
        let maximumDepth = defaultArg maxDepth 8
        let root = Path.GetFullPath(rootPath)
        let entries = ResizeArray<Entry>()

        let rec scanDirectory (directory: string) (parentDepth: int) =
            try
                for item in Directory.EnumerateFileSystemEntries(directory) do
                    let depth = parentDepth + 1
                    if depth <= maximumDepth then
                        let relative = Path.GetRelativePath(root, item) |> normalizeRelativePath
                        let info = FileInfo(item)
                        let attributes =
                            try File.GetAttributes(item)
                            with _ -> enum<FileAttributes> 0
                        let isDirectory = Directory.Exists(item)
                        let isSymlink = (attributes &&& FileAttributes.ReparsePoint) <> enum<FileAttributes> 0
                        let itemType =
                            if isDirectory then "directory"
                            elif isSymlink then "symlink"
                            else "file"

                        let size, mtime, mtimeIso = unixMetadata item
                        let parent =
                            let parentPath = Path.GetDirectoryName(relative)
                            if String.IsNullOrEmpty(parentPath) || parentPath = "." then ""
                            else normalizeRelativePath parentPath

                        entries.Add(
                            {
                                FileId = generateFileId relative
                                RootPath = rootPath
                                RelativePath = relative
                                Name = Path.GetFileName(item.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar))
                                Type = itemType
                                Depth = depth
                                ParentPath = parent
                                SizeBytes = size
                                MtimeTimestamp = mtime
                                MtimeIso = mtimeIso
                            }
                        )

                        if isDirectory && not isSymlink then
                            scanDirectory item depth
            with _ ->
                ()

        scanDirectory root 0
        entries |> Seq.toList

    member _.UpdateDatabase(entries: Entry list) =
        let conn = ensureConnection ()
        let now = DateTimeOffset.Now.ToUnixTimeMilliseconds() |> float |> fun milliseconds -> milliseconds / 1000.0

        conn.Execute("UPDATE tree_entries_v2 SET change_type = NULL", [])

        let stats = Dictionary<string, int>(StringComparer.Ordinal)
        for key in [ "new"; "modified"; "unchanged"; "moved" ] do stats.[key] <- 0

        for entry in entries do
            let existingRows = conn.Query("SELECT * FROM tree_entries_v2 WHERE file_id = ?", [ box entry.FileId ])

            if not existingRows.IsEmpty then
                let existing = existingRows.Head
                let oldMtime =
                    if isNull existing.["mtime_timestamp"] then 0.0
                    else Convert.ToDouble(existing.["mtime_timestamp"])
                let oldSize =
                    if isNull existing.["size_bytes"] then 0L
                    else Convert.ToInt64(existing.["size_bytes"])
                let oldPath = Convert.ToString(existing.["relative_path"])
                let sizeChange = entry.SizeBytes - oldSize

                let changeType =
                    if oldPath <> entry.RelativePath then
                        stats.["moved"] <- stats.["moved"] + 1
                        "MOVED"
                    elif oldMtime <> entry.MtimeTimestamp || oldSize <> entry.SizeBytes then
                        stats.["modified"] <- stats.["modified"] + 1
                        "MODIFIED"
                    else
                        stats.["unchanged"] <- stats.["unchanged"] + 1
                        "UNCHANGED"

                let previousPath = if changeType = "MOVED" then box oldPath else null

                conn.Execute(
                    """
                    UPDATE tree_entries_v2 SET
                        size_bytes = ?,
                        previous_size_bytes = ?,
                        size_change_bytes = ?,
                        mtime_timestamp = ?,
                        mtime_iso = ?,
                        last_seen_timestamp = ?,
                        change_type = ?,
                        previous_path = ?,
                        original_path = COALESCE(original_path, ?),
                        updated_at = CURRENT_TIMESTAMP
                    WHERE file_id = ?
                    """,
                    [
                        box entry.SizeBytes
                        box oldSize
                        box sizeChange
                        box entry.MtimeTimestamp
                        box entry.MtimeIso
                        box now
                        box changeType
                        previousPath
                        previousPath
                        box entry.FileId
                    ]
                )

                if changeType = "MODIFIED" || changeType = "MOVED" then
                    conn.Execute(
                        """
                        INSERT INTO file_history
                        (file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
                        VALUES (?, ?, ?, ?, ?, ?, ?)
                        """,
                        [
                            box entry.FileId
                            box now
                            box changeType
                            box oldPath
                            box entry.RelativePath
                            box oldSize
                            box entry.SizeBytes
                        ]
                    )
            else
                stats.["new"] <- stats.["new"] + 1
                conn.Execute(
                    """
                    INSERT INTO tree_entries_v2
                    (file_id, root_path, relative_path, name, type, depth, parent_path,
                     size_bytes, previous_size_bytes, size_change_bytes,
                     mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
                     change_type, content_hash)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    [
                        box entry.FileId
                        box entry.RootPath
                        box entry.RelativePath
                        box entry.Name
                        box entry.Type
                        box entry.Depth
                        box entry.ParentPath
                        box entry.SizeBytes
                        box entry.SizeBytes
                        box 0
                        box entry.MtimeTimestamp
                        box entry.MtimeIso
                        box now
                        box now
                        box "NEW"
                        null
                    ]
                )

        let deleted = conn.Query(
            """
            SELECT * FROM tree_entries_v2
            WHERE change_type IS NULL OR last_seen_timestamp < ?
            """,
            [ box (now - 3600.0) ]
        )

        for item in deleted do
            conn.Execute(
                """
                UPDATE tree_entries_v2
                SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
                WHERE file_id = ?
                """,
                [ item.["file_id"] ]
            )

        stats.["deleted"] <- deleted.Length
        stats

    member _.ExportChanges(?sinceHours: int) =
        let hours = defaultArg sinceHours 24
        let conn = ensureConnection ()
        let since = DateTimeOffset.Now.ToUnixTimeMilliseconds() |> float |> fun milliseconds -> milliseconds / 1000.0
                     |> fun current -> current - float hours * 3600.0

        let changes =
            conn.Query(
                """
                SELECT * FROM tree_entries_v2
                WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
                AND last_seen_timestamp > ?
                ORDER BY last_seen_timestamp DESC
                """,
                [ box since ]
            )

        let exportFile = Path.Combine(workspace, sprintf "tree_changes_last_%dh.json" hours)
        let options = JsonSerializerOptions(WriteIndented = true)
        let json = JsonSerializer.Serialize(changes, options)
        File.WriteAllText(exportFile, json)
        printfn "✅ Änderungen exportiert: %s (%d Einträge)" exportFile changes.Length
        exportFile

    interface IDisposable with
        member _.Dispose() =
            match connection with
            | Some conn ->
                (conn :> IDisposable).Dispose()
                connection <- None
            | None -> ()

[<EntryPoint>]
let main _ =
    printfn "%s" (String.replicate 60 "=")
    printfn "TREE INDEXER v2 - Erweitertes Tracking"
    printfn "%s" (String.replicate 60 "=")

    use indexer = new TreeIndexerV2()
    indexer.InitSchemaV2() |> ignore

    printfn "\n--- Scanning Workspace ---"
    let entries = indexer.ScanDirectoryDetailed("/home/openclaw/.openclaw/workspace/", maxDepth = 8)
    printfn "Gefunden: %d Einträge" entries.Length

    printfn "\n--- Aktualisiere Datenbank ---"
    let stats = indexer.UpdateDatabase(entries)
    printfn "Statistiken:"
    printfn "  NEU:        %d" stats.["new"]
    printfn "  MODIFIED:   %d" stats.["modified"]
    printfn "  MOVED:      %d" stats.["moved"]
    printfn "  UNCHANGED:  %d" stats.["unchanged"]
    printfn "  DELETED:    %d" stats.["deleted"]

    printfn "\n--- Exportiere Änderungen (24h) ---"
    indexer.ExportChanges(sinceHours = 24) |> ignore

    printfn "\n%s" (String.replicate 60 "=")
    printfn "TREE INDEXING ABGESCHLOSSEN"
    printfn "%s" (String.replicate 60 "=")
    0
