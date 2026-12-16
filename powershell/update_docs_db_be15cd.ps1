#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "4ccdd08240f244bf62865be838e428002d1b29da0fe4aaa72252c915246881fc", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "powershell"}
# update_docs_db.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Scan documentation files and refresh docs.db for the mounted workspace.

using namespace System.Data.SQLite

$WORKSPACE = "C:\workspace"  # Adjust if needed; in Docker this is typically /workspace
$DB_PATH = Join-Path $WORKSPACE "db\docs.db"

# Helper: Get MD5 hash of a file
function Get-FileHashMD5 {
    param([Parameter(Mandatory=$true)][string]$Path)
    $hasher = [System.Security.Cryptography.MD5]::Create()
    $stream = [System.IO.File]::OpenRead($Path)
    try {
        $bytes = $hasher.ComputeHash($stream)
        return -join ($bytes | ForEach-Object { $_.ToString("x2") })
    } finally {
        $stream.Dispose()
    }
}

# Helper: Count words in a file
function Get-WordCount {
    param([Parameter(Mandatory=$true)][string]$Path)
    try {
        $text = Get-Content -Path $Path -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        if (-not $text) { return 0 }
        return ($text -split '\s+' | Where-Object { $_ -match '\S' }).Count
    } catch {
        return 0
    }
}

# Helper: Check if path contains excluded directories
function Test-ExcludedPath {
    param([Parameter(Mandatory=$true)][string]$RelativePath)
    $parts = $RelativePath -split [IO.Path]::DirectorySeparatorChar
    return ($parts -contains 'node_modules' -or $parts -contains '.git' -or $parts -contains 'backups')
}

# Helper: Enumerate markdown files
function Get-MarkdownFiles {
    $files = Get-ChildItem -Path $WORKSPACE -Recurse -Filter "*.md" -File -ErrorAction SilentlyContinue
    foreach ($file in $files) {
        $relPath = $file.FullName.Substring($WORKSPACE.Length).TrimStart([IO.Path]::DirectorySeparatorChar)
        if (Test-ExcludedPath $relPath) { continue }
        $file
    }
}

# Helper: Ensure schema exists
function Ensure-Schema {
    param([Parameter(Mandatory=$true)][SQLiteConnection]$Conn)
    $cmd = $Conn.CreateCommand()
    $cmd.CommandText = @"
CREATE TABLE IF NOT EXISTS documents (
    path TEXT PRIMARY KEY,
    content_hash TEXT,
    last_indexed REAL,
    word_count INTEGER
)
"@
    $cmd.ExecuteNonQuery() | Out-Null

    $cmd.CommandText = @"
CREATE TABLE IF NOT EXISTS tags (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    path TEXT,
    tag TEXT
)
"@
    $cmd.ExecuteNonQuery() | Out-Null
}

# Helper: Export table to JSON and CSV
function Export-Table {
    param(
        [Parameter(Mandatory=$true)][string]$Table,
        [Parameter(Mandatory=$true)][string]$DbPath
    )
    $conn = New-Object System.Data.SQLite.SQLiteConnection("Data Source=$DbPath;Version=3;")
    $conn.Open()
    try {
        $cmd = $conn.CreateCommand()
        $cmd.CommandText = "SELECT * FROM $Table"
        $adapter = New-Object System.Data.SQLite.SQLiteDataAdapter($cmd)
        $dt = New-Object System.Data.DataTable
        $adapter.Fill($dt) | Out-Null

        # Export to JSON
        $jsonPath = Join-Path $WORKSPACE "db_$Table.json"
        $json = $dt | ConvertTo-Json -Depth 10
        $json | Set-Content -Path $jsonPath -Encoding UTF8

        # Export to CSV
        $csvPath = Join-Path $WORKSPACE "db_$Table.csv"
        if ($dt.Rows.Count -gt 0) {
            $headers = $dt.Columns | ForEach-Object { $_.ColumnName }
            $csv = @()
            $csv += ($headers -join ",")
            foreach ($row in $dt.Rows) {
                $values = @()
                foreach ($col in $headers) {
                    $val = $row[$col]
                    if ($null -eq $val) { $val = "" }
                    # Escape quotes and wrap in quotes if needed
                    $valStr = $val.ToString()
                    if ($valStr -match '[,"]') {
                        $valStr = '"' + $valStr -replace '"', '""' + '"'
                    }
                    $values += $valStr
                }
                $csv += ($values -join ",")
            }
            $csv | Set-Content -Path $csvPath -Encoding UTF8
        } else {
            Set-Content -Path $csvPath -Value "" -Encoding UTF8
        }
    } finally {
        $conn.Close()
    }
}

# Main logic
Write-Host ("=" * 60)
Write-Host "DOCS.DB UPDATER"
Write-Host ("=" * 60)

$indexed = [DateTimeOffset]::Now.ToUnixTimeSeconds()
$rows = @()

foreach ($mdFile in Get-MarkdownFiles) {
    $relPath = $mdFile.FullName.Substring($WORKSPACE.Length).TrimStart([IO.Path]::DirectorySeparatorChar)
    $row = @{
        path          = $relPath
        content_hash  = Get-FileHashMD5 -Path $mdFile.FullName
        last_indexed  = $indexed
        word_count    = Get-WordCount -Path $mdFile.FullName
    }
    $rows += $row
}

Write-Host "Gefunden: $($rows.Count) Dokumente"

# Update database
$conn = New-Object System.Data.SQLite.SQLiteConnection("Data Source=$DB_PATH;Version=3;")
$conn.Open()
try {
    Ensure-Schema -Conn $conn

    $cmd = $conn.CreateCommand()
    $cmd.CommandText = "DELETE FROM documents"
    $cmd.ExecuteNonQuery() | Out-Null

    $cmd.CommandText = "INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (@path, @content_hash, @last_indexed, @word_count)"
    $cmd.Parameters.Add("@path", [System.Data.DbType]::String) | Out-Null
    $cmd.Parameters.Add("@content_hash", [System.Data.DbType]::String) | Out-Null
    $cmd.Parameters.Add("@last_indexed", [System.Data.DbType]::Double) | Out-Null
    $cmd.Parameters.Add("@word_count", [System.Data.DbType]::Int32) | Out-Null

    foreach ($row in $rows) {
        $cmd.Parameters["@path"].Value = $row.path
        $cmd.Parameters["@content_hash"].Value = $row.content_hash
        $cmd.Parameters["@last_indexed"].Value = $row.last_indexed
        $cmd.Parameters["@word_count"].Value = $row.word_count
        $cmd.ExecuteNonQuery() | Out-Null
    }
} finally {
    $conn.Close()
}

Write-Host "✅ $($rows.Count) Dokumente in docs.db aktualisiert"

Export-Table -Table "documents" -DbPath $DB_PATH
Export-Table -Table "tags" -DbPath $DB_PATH

Write-Host "✅ Exporte aktualisiert"
Write-Host ""
Write-Host ("=" * 60)
Write-Host "DOCS.DB AKTUALISIERT"
Write-Host ("=" * 60)
