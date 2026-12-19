// abstraction-provenance: {"artifact_sha256": "356fc8c86fa921be7d75155763337944233c63fb9d5025eaefe0831c0159c2eb", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "fsharp"}
// tree_indexer.py — portiert nach fsharp
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
// auch in: OpenClaw@gateway2:scripts/tree_indexer.py
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

namespace TreeIndexer

open System
open System.Data.SQLite
open System.IO
open System.Text.RegularExpressions
open System.Xml.Linq

module TreeIndexer =
    let WORKSPACE = Path("/home/openclaw/.openclaw/workspace")
    let DB_DIR = Path.Combine(WORKSPACE, "db")
    let DB_PATH = Path.Combine(DB_DIR, "tree.db")

    type Entry = {
        Name: string
        Type: string
        Depth: int
        Line: string
    }

    type ScanResult = {
        ScanId: int
        TotalFiles: int
        TotalDirs: int
        TotalSymlinks: int
    }

    type TreeIndexer() =
        let mutable conn: SQLiteConnection option = None

        member this.Connect() =
            if not (Directory.Exists(DB_DIR)) then
                Directory.CreateDirectory(DB_DIR) |> ignore
            conn <- Some(new SQLiteConnection($"Data Source={DB_PATH};Version=3;"))
            conn.Value.Open()
            // Tabellen erstellen, falls nicht vorhanden
            use cmd = conn.Value.CreateCommand()
            cmd.CommandText <- @"
                CREATE TABLE IF NOT EXISTS tree_scans (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    root_path TEXT,
                    max_depth INTEGER,
                    total_files INTEGER,
                    total_dirs INTEGER,
                    total_symlinks INTEGER,
                    created_at TEXT
                );
                CREATE TABLE IF NOT EXISTS tree_entries (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    root_path TEXT,
                    relative_path TEXT,
                    name TEXT,
                    type TEXT,
                    depth INTEGER,
                    parent_path TEXT,
                    size INTEGER
                );"
            cmd.ExecuteNonQuery() |> ignore
            conn.Value

        member this.RunTree(rootPath: string, maxDepth: int) =
            try
                let psi = new System.Diagnostics.ProcessStartInfo()
                psi.FileName <- "tree"
                psi.Arguments <- $"-a -L {maxDepth} \"{rootPath}\""
                psi.UseShellExecute <- false
                psi.RedirectStandardOutput <- true
                psi.RedirectStandardError <- true
                psi.CreateNoWindow <- true
                use proc = System.Diagnostics.Process.Start(psi)
                let stdout = proc.StandardOutput.ReadToEnd()
                proc.WaitForExit()
                if proc.ExitCode = 0 then
                    stdout
                else
                    Console.WriteLine($"❌ Fehler bei tree {rootPath}: {proc.StandardError.ReadToEnd()}")
                    null
            with ex ->
                Console.WriteLine($"❌ Fehler bei tree {rootPath}: {ex.Message}")
                null

        member this.ParseTreeOutput(treeOutput: string, rootPath: string) =
            let entries = System.Collections.Generic.List<Entry>()
            if String.IsNullOrEmpty(treeOutput) then
                return entries
            let lines = treeOutput.Trim().Split('\n')
            let pattern = Regex(@"^[│ ]*[├└]── (.+)$")
            for line in lines do
                let match' = pattern.Match(line)
                if match'.Success then
                    let name = match'.Groups.[1].Value.Trim()
                    let depth = 
                        line.Split('│') |> Array.length - 1 + 
                        line.Split("    ") |> Array.length - 1
                    let entryType, name' =
                        if name.EndsWith("/") then
                            "directory", name.Substring(0, name.Length - 1)
                        elif name.Contains(" -> ") then
                            "symlink", name.Split(" -> ")[0]
                        else
                            "file", name
                    entries.Add({
                        Name = name'
                        Type = entryType
                        Depth = depth
                        Line = line
                    })
            entries

        member this.SaveToDb(rootPath: string, maxDepth: int, entries: Entry list) =
            let conn = this.Connect()
            use cmd = conn.CreateCommand()
            let totalFiles = entries |> List.filter (fun e -> e.Type = "file") |> List.length
            let totalDirs = entries |> List.filter (fun e -> e.Type = "directory") |> List.length
            let totalSymlinks = entries |> List.filter (fun e -> e.Type = "symlink") |> List.length
            cmd.CommandText <- @"
                INSERT INTO tree_scans 
                (root_path, max_depth, total_files, total_dirs, total_symlinks, created_at)
                VALUES (@root_path, @max_depth, @total_files, @total_dirs, @total_symlinks, @created_at);"
            cmd.Parameters.AddWithValue("@root_path", rootPath) |> ignore
            cmd.Parameters.AddWithValue("@max_depth", maxDepth) |> ignore
            cmd.Parameters.AddWithValue("@total_files", totalFiles) |> ignore
            cmd.Parameters.AddWithValue("@total_dirs", totalDirs) |> ignore
            cmd.Parameters.AddWithValue("@totalSymlinks", totalSymlinks) |> ignore
            cmd.Parameters.AddWithValue("@created_at", DateTime.Now.ToString("o")) |> ignore
            cmd.ExecuteNonQuery() |> ignore
            use cmd2 = conn.CreateCommand()
            cmd2.CommandText <- "SELECT last_insert_rowid();"
            let scanId = int64(cmd2.ExecuteScalar()) |> int
            use transaction = conn.BeginTransaction()
            try
                for entry in entries do
                    use cmd3 = conn.CreateCommand()
                    cmd3.CommandText <- @"
                        INSERT INTO tree_entries 
                        (root_path, relative_path, name, type, depth, parent_path, size)
                        VALUES (@root_path, @relative_path, @name, @type, @depth, @parent_path, 0);"
                    cmd3.Parameters.AddWithValue("@root_path", rootPath) |> ignore
                    cmd3.Parameters.AddWithValue("@relative_path", entry.Name) |> ignore
                    cmd3.Parameters.AddWithValue("@name", entry.Name) |> ignore
                    cmd3.Parameters.AddWithValue("@type", entry.Type) |> ignore
                    cmd3.Parameters.AddWithValue("@depth", entry.Depth) |> ignore
                    cmd3.Parameters.AddWithValue("@parent_path", rootPath) |> ignore
                    cmd3.ExecuteNonQuery() |> ignore |> ignore
                transaction.Commit()
                Console.WriteLine($"✅ {entries.Length} Einträge gespeichert für {rootPath}")
                { ScanId = scanId; TotalFiles = totalFiles; TotalDirs = totalDirs; TotalSymlinks = totalSymlinks }
            with ex ->
                transaction.Rollback()
                raise ex

        member this.IndexDirectory(rootPath: string, maxDepth: int) =
            Console.WriteLine($"\n--- Indexiere: {rootPath} (Depth: {maxDepth}) ---")
            let treeOutput = this.RunTree(rootPath, maxDepth)
            if not (String.IsNullOrEmpty(treeOutput)) then
                let entries = this.ParseTreeOutput(treeOutput, rootPath)
                if not (List.isEmpty entries) then
                    this.SaveToDb(rootPath, maxDepth, entries)
                    Some()
            None

        member this.ExportCsv() =
            let conn = this.Connect()
            use cmd = conn.CreateCommand()
            cmd.CommandText <- "SELECT * FROM tree_entries ORDER BY root_path, depth, name"
            use reader = cmd.ExecuteReader()
            if not reader.HasRows then
                Console.WriteLine("⚠️ Keine Tree-Daten vorhanden")
                null
            else
                let csvPath = Path.Combine(WORKSPACE, "export_tree_all.csv")
                use writer = new StreamWriter(csvPath)
                // Header schreiben
                let cols = [ for i in 0 .. reader.FieldCount - 1 -> reader.GetName(i) ]
                writer.WriteLine(String.Join(",", cols))
                // Daten schreiben
                while reader.Read() do
                    let values = [ for i in 0 .. reader.FieldCount - 1 -> 
                        let v = reader.GetValue(i)
                        if v = null || v = System.DBNull.Value then ""
                        else v.ToString().Replace("\"", "\"\"") ]
                    writer.WriteLine(String.Join(",", values |> List.map (fun s -> $"\"{s}\"")))
                Console.WriteLine($"✅ Tree CSV exportiert: {csvPath} ({reader.RecordsAffected + 1} Einträge)")
                csvPath

        member this.ExportByRoot() =
            let conn = this.Connect()
            use cmd = conn.CreateCommand()
            cmd.CommandText <- "SELECT DISTINCT root_path FROM tree_entries"
            use reader = cmd.ExecuteReader()
            let roots = 
                [ while reader.Read() do
                    yield reader.GetString(0) ]
            let exports = System.Collections.Generic.List<string * string * int>()
            for rootPath in roots do
                let safeName = rootPath.Replace("/", "_").Replace(".", "")
                let csvPath = Path.Combine(WORKSPACE, $"export_tree{safeName}.csv")
                use cmd2 = conn.CreateCommand()
                cmd2.CommandText <- "SELECT * FROM tree_entries WHERE root_path = @root_path ORDER BY depth, name"
                cmd2.Parameters.AddWithValue("@root_path", rootPath) |> ignore
                use reader2 = cmd2.ExecuteReader()
                use writer = new StreamWriter(csvPath)
                let cols = [ for i in 0 .. reader2.FieldCount - 1 -> reader2.GetName(i) ]
                writer.WriteLine(String.Join(",", cols))
                let mutable count = 0
                while reader2.Read() do
                    let values = [ for i in 0 .. reader2.FieldCount - 1 -> 
                        let v = reader2.GetValue(i)
                        if v = null || v = System.DBNull.Value then ""
                        else v.ToString().Replace("\"", "\"\"") ]
                    writer.WriteLine(String.Join(",", values |> List.map (fun s -> $"\"{s}\"")))
                    count <- count + 1
                Console.WriteLine($"✅ Export {rootPath}: {csvPath} ({count} Einträge)")
                exports.Add((rootPath, csvPath, count))
            exports

[<EntryPoint>]
let main _ =
    Console.WriteLine("=" * 60)
    Console.WriteLine("TREE INDEXER")
    Console.WriteLine("=" * 60)
    
    let indexer = TreeIndexer.TreeIndexer()
    
    // 1. /home/openclaw/ mit depth 3
    indexer.IndexDirectory("/home/openclaw/", 3) |> ignore
    
    // 2. Workspace mit depth 6
    indexer.IndexDirectory("/home/openclaw/.openclaw/workspace/", 6) |> ignore
    
    // Exporte erstellen
    Console.WriteLine("\n--- Exporte ---")
    indexer.ExportCsv() |> ignore
    indexer.ExportByRoot() |> ignore
    
    Console.WriteLine("\n" + "=" * 60)
    Console.WriteLine("TREE INDEXIERUNG ABGESCHLOSSEN")
    Console.WriteLine("=" * 60)
    
    0
