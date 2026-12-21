#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "c2a9443f8c77d6a88e5d61902ba660cd257be3d705ded4aa6f7b62b317cc3b38", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "powershell"}
# update_docs_db.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

<#
Scannt alle vorhandenen Dokumentationen und aktualisiert docs.db
#>

$ErrorActionPreference = 'Stop'

$WORKSPACE = '/home/openclaw/.openclaw/workspace'
$DB_PATH = Join-Path (Join-Path $WORKSPACE 'db') 'docs.db'

$sqliteSource = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public sealed class SQLiteQueryResult
{
    public string[] Columns { get; set; }
    public List<Dictionary<string, object>> Rows { get; set; }

    public SQLiteQueryResult()
    {
        Columns = new string[0];
        Rows = new List<Dictionary<string, object>>();
    }
}

public static class SQLiteNative
{
    private const int SQLITE_OK = 0;
    private const int SQLITE_ROW = 100;
    private const int SQLITE_DONE = 101;

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_open(
        [MarshalAs(UnmanagedType.LPUTF8Str)] string filename,
        out IntPtr db);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_close(IntPtr db);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr sqlite3_errmsg(IntPtr db);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_prepare_v2(
        IntPtr db,
        [MarshalAs(UnmanagedType.LPUTF8Str)] string sql,
        int nByte,
        out IntPtr statement,
        IntPtr tail);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_step(IntPtr statement);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_finalize(IntPtr statement);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_column_count(IntPtr statement);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr sqlite3_column_name(IntPtr statement, int column);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_column_type(IntPtr statement, int column);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern long sqlite3_column_int64(IntPtr statement, int column);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern double sqlite3_column_double(IntPtr statement, int column);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr sqlite3_column_text(IntPtr statement, int column);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern int sqlite3_column_bytes(IntPtr statement, int column);

    [DllImport("sqlite3", CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr sqlite3_column_blob(IntPtr statement, int column);

    private static string Utf8(IntPtr pointer)
    {
        return pointer == IntPtr.Zero ? null : Marshal.PtrToStringUTF8(pointer);
    }

    private static IntPtr Open(string path)
    {
        IntPtr db;
        int result = sqlite3_open(path, out db);
        if (result != SQLITE_OK)
        {
            string message = db == IntPtr.Zero ? "SQLite konnte nicht geöffnet werden." : Utf8(sqlite3_errmsg(db));
            if (db != IntPtr.Zero)
                sqlite3_close(db);
            throw new InvalidOperationException(message);
        }
        return db;
    }

    public static void Execute(string path, string sql)
    {
        IntPtr db = Open(path);
        IntPtr statement = IntPtr.Zero;
        try
        {
            int result = sqlite3_prepare_v2(db, sql, -1, out statement, IntPtr.Zero);
            if (result != SQLITE_OK)
                throw new InvalidOperationException(Utf8(sqlite3_errmsg(db)));

            result = sqlite3_step(statement);
            if (result != SQLITE_DONE && result != SQLITE_ROW)
                throw new InvalidOperationException(Utf8(sqlite3_errmsg(db)));
        }
        finally
        {
            if (statement != IntPtr.Zero)
                sqlite3_finalize(statement);
            sqlite3_close(db);
        }
    }

    public static SQLiteQueryResult Query(string path, string sql)
    {
        IntPtr db = Open(path);
        IntPtr statement = IntPtr.Zero;
        try
        {
            int result = sqlite3_prepare_v2(db, sql, -1, out statement, IntPtr.Zero);
            if (result != SQLITE_OK)
                throw new InvalidOperationException(Utf8(sqlite3_errmsg(db)));

            int columnCount = sqlite3_column_count(statement);
            var queryResult = new SQLiteQueryResult();
            queryResult.Columns = new string[columnCount];

            for (int i = 0; i < columnCount; i++)
                queryResult.Columns[i] = Utf8(sqlite3_column_name(statement, i));

            while ((result = sqlite3_step(statement)) == SQLITE_ROW)
            {
                var row = new Dictionary<string, object>();
                for (int i = 0; i < columnCount; i++)
                {
                    object value;
                    switch (sqlite3_column_type(statement, i))
                    {
                        case 1:
                            value = sqlite3_column_int64(statement, i);
                            break;
                        case 2:
                            value = sqlite3_column_double(statement, i);
                            break;
                        case 3:
                            value = Utf8(sqlite3_column_text(statement, i));
                            break;
                        case 4:
                            int length = sqlite3_column_bytes(statement, i);
                            byte[] bytes = new byte[length];
                            if (length > 0)
                                Marshal.Copy(sqlite3_column_blob(statement, i), bytes, 0, length);
                            value = bytes;
                            break;
                        default:
                            value = null;
                            break;
                    }
                    row[queryResult.Columns[i]] = value;
                }
                queryResult.Rows.Add(row);
            }

            if (result != SQLITE_DONE)
                throw new InvalidOperationException(Utf8(sqlite3_errmsg(db)));

            return queryResult;
        }
        finally
        {
            if (statement != IntPtr.Zero)
                sqlite3_finalize(statement);
            sqlite3_close(db);
        }
    }
}
'@

Add-Type -TypeDefinition $sqliteSource

function Test-SymbolicLink {
    param([System.IO.FileSystemInfo]$Item)

    return -not [string]::IsNullOrEmpty($Item.LinkType)
}

function Get-Description {
    param([string]$FilePath)

    try {
        $reader = [System.IO.StreamReader]::new($FilePath)
        try {
            $firstLine = $reader.ReadLine()
        }
        finally {
            $reader.Dispose()
        }

        if ($null -eq $firstLine) {
            $firstLine = ''
        }
        $firstLine = $firstLine.Trim()

        if ($firstLine.StartsWith('#')) {
            return $firstLine.TrimStart('#').Trim()
        }
        if ($firstLine.Length -gt 50) {
            return $firstLine.Substring(0, 50) + '...'
        }
        return $firstLine
    }
    catch {
        return 'Dokumentation'
    }
}

function Get-Mtime {
    param([string]$FilePath)

    try {
        return [System.IO.File]::GetLastWriteTime($FilePath).ToString(
            'yyyy-MM-dd',
            [System.Globalization.CultureInfo]::InvariantCulture
        )
    }
    catch {
        return '2026-04-18'
    }
}

function Get-MarkdownFiles {
    param([string]$Directory)

    if (Test-Path -LiteralPath $Directory -PathType Container) {
        Get-ChildItem -LiteralPath $Directory -Filter '*.md' -File -Force
    }
}

function Scan-Documentations {
    $docs = [System.Collections.Generic.List[object]]::new()

    # Hauptverzeichnis
    foreach ($mdFile in (Get-MarkdownFiles -Directory $WORKSPACE)) {
        if (-not (Test-SymbolicLink -Item $mdFile)) {
            $docs.Add([ordered]@{
                name         = $mdFile.Name
                path         = '/'
                category     = 'main'
                description  = Get-Description -FilePath $mdFile.FullName
                type         = 'doc'
                has_symlink  = $false
                symlink_path = $null
                last_update  = Get-Mtime -FilePath $mdFile.FullName
            })
        }
    }

    # WebSearch Verzeichnis
    $websearchDir = Join-Path $WORKSPACE 'websearch'
    foreach ($mdFile in (Get-MarkdownFiles -Directory $websearchDir)) {
        $type = if ($mdFile.Name.Contains('GUIDE')) { 'guide' } else { 'config' }
        $docs.Add([ordered]@{
            name         = $mdFile.Name
            path         = 'websearch/'
            category     = 'websearch'
            description  = Get-Description -FilePath $mdFile.FullName
            type         = $type
            has_symlink  = $true
            symlink_path = "websearch/$($mdFile.Name)"
            last_update  = Get-Mtime -FilePath $mdFile.FullName
        })
    }

    # MCP Verzeichnis
    $mcpDir = Join-Path $WORKSPACE 'mcp'
    foreach ($mdFile in (Get-MarkdownFiles -Directory $mcpDir)) {
        $isSymlink = Test-SymbolicLink -Item $mdFile
        $symlinkPath = if ($isSymlink) { $mdFile.LinkTarget } else { $null }
        $type = if ($isSymlink) { 'symlink' } else { 'guide' }

        $docs.Add([ordered]@{
            name         = $mdFile.Name
            path         = 'mcp/'
            category     = 'mcp'
            description  = Get-Description -FilePath $mdFile.FullName
            type         = $type
            has_symlink  = $isSymlink
            symlink_path = $symlinkPath
            last_update  = Get-Mtime -FilePath $mdFile.FullName
        })
    }

    # Docs-Unterverzeichnisse
    $docsDir = Join-Path $WORKSPACE 'docs'
    if (Test-Path -LiteralPath $docsDir -PathType Container) {
        foreach ($subdir in (Get-ChildItem -LiteralPath $docsDir -Directory -Force)) {
            foreach ($mdFile in (Get-MarkdownFiles -Directory $subdir.FullName)) {
                $docs.Add([ordered]@{
                    name         = $mdFile.Name
                    path         = "docs/$($subdir.Name)/"
                    category     = $subdir.Name
                    description  = Get-Description -FilePath $mdFile.FullName
                    type         = 'doc'
                    has_symlink  = $false
                    symlink_path = $null
                    last_update  = Get-Mtime -FilePath $mdFile.FullName
                })
            }
        }
    }

    # Cluster, Memory, Reports, Skills
    foreach ($category in @('cluster', 'memory', 'reports', 'skills')) {
        $catDir = Join-Path $WORKSPACE $category
        foreach ($mdFile in (Get-MarkdownFiles -Directory $catDir)) {
            $docs.Add([ordered]@{
                name         = $mdFile.Name
                path         = "$category/"
                category     = $category
                description  = Get-Description -FilePath $mdFile.FullName
                type         = 'doc'
                has_symlink  = $false
                symlink_path = $null
                last_update  = Get-Mtime -FilePath $mdFile.FullName
            })
        }
    }

    return ,$docs.ToArray()
}

function ConvertTo-SqlLiteral {
    param($Value)

    if ($null -eq $Value) {
        return 'NULL'
    }
    if ($Value -is [bool]) {
        return $(if ($Value) { '1' } else { '0' })
    }

    $text = [string]$Value
    return "'" + $text.Replace("'", "''") + "'"
}

function Update-Database {
    param([object[]]$Docs)

    [SQLiteNative]::Execute($DB_PATH, "BEGIN TRANSACTION;")
    try {
        [SQLiteNative]::Execute($DB_PATH, "DELETE FROM documents WHERE category != 'config';")

        $inserted = 0
        foreach ($doc in $Docs) {
            $values = @(
                (ConvertTo-SqlLiteral $doc['name']),
                (ConvertTo-SqlLiteral $doc['path']),
                (ConvertTo-SqlLiteral $doc['category']),
                (ConvertTo-SqlLiteral $doc['description']),
                (ConvertTo-SqlLiteral $doc['type']),
                (ConvertTo-SqlLiteral $doc['has_symlink']),
                (ConvertTo-SqlLiteral $doc['symlink_path']),
                (ConvertTo-SqlLiteral $doc['last_update'])
            ) -join ','

            $sql = @"
INSERT INTO documents
(name, path, category, description, type, has_symlink, symlink_path, last_update)
VALUES ($values);
"@
            [SQLiteNative]::Execute($DB_PATH, $sql)
            $inserted++
        }

        [SQLiteNative]::Execute($DB_PATH, 'COMMIT;')
        return $inserted
    }
    catch {
        try {
            [SQLiteNative]::Execute($DB_PATH, 'ROLLBACK;')
        }
        catch {
        }
        throw
    }
}

function ConvertTo-CsvField {
    param($Value)

    if ($null -eq $Value) {
        $text = ''
    }
    elseif ($Value -is [byte[]]) {
        $text = [Convert]::ToBase64String($Value)
    }
    elseif ($Value -is [IFormattable]) {
        $text = $Value.ToString($null, [System.Globalization.CultureInfo]::InvariantCulture)
    }
    else {
        $text = [string]$Value
    }

    if ($text.Contains('"') -or $text.Contains(',') -or $text.Contains("`r") -or $text.Contains("`n")) {
        return '"' + $text.Replace('"', '""') + '"'
    }
    return $text
}

function Export-All {
    $tables = @('documents', 'skills', 'symlinks')

    foreach ($table in $tables) {
        $result = [SQLiteNative]::Query($DB_PATH, "SELECT * FROM $table;")
        $data = @($result.Rows)

        $jsonPath = Join-Path $WORKSPACE "db_$table.json"
        $json = ConvertTo-Json -InputObject $data -Depth 100
        [System.IO.File]::WriteAllText(
            $jsonPath,
            $json,
            [System.Text.UTF8Encoding]::new($false)
        )
        Write-Output "✅ $jsonPath"

        $csvPath = Join-Path $WORKSPACE "db_$table.csv"
        $lines = [System.Collections.Generic.List[string]]::new()
        $lines.Add(((@($result.Columns | ForEach-Object { ConvertTo-CsvField $_ })) -join ','))

        foreach ($row in $result.Rows) {
            $fields = foreach ($column in $result.Columns) {
                ConvertTo-CsvField $row[$column]
            }
            $lines.Add(($fields -join ','))
        }

        [System.IO.File]::WriteAllText(
            $csvPath,
            (($lines -join "`r`n") + "`r`n"),
            [System.Text.UTF8Encoding]::new($false)
        )
        Write-Output "✅ $csvPath"
    }
}

function Main {
    Write-Output ('=' * 60)
    Write-Output 'DOCS.DB UPDATER'
    Write-Output ('=' * 60)

    Write-Output "`n--- Scanne Dokumentationen ---"
    $docs = Scan-Documentations
    Write-Output "Gefunden: $($docs.Count) Dokumente"

    Write-Output "`n--- Aktualisiere docs.db ---"
    $inserted = Update-Database -Docs $docs
    Write-Output "✅ $inserted Dokumente in docs.db aktualisiert"

    Write-Output "`n--- Erstelle Exporte ---"
    Export-All

    Write-Output "`n$('=' * 60)"
    Write-Output 'DOCS.DB AKTUALISIERT'
    Write-Output ('=' * 60)
}

Main
