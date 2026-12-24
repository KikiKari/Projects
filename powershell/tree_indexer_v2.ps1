#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "82809559effbca162edd7cd7077267c747e288df1e13465af73dc4ed87fc40ae", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "powershell"}
# tree_indexer_v2.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

<#
Tree Indexer v2 - Erweitertes Tracking mit Metadaten
#>

$script:Workspace = '/home/openclaw/.openclaw/workspace'
$script:DbDir = Join-Path $script:Workspace 'db'

function Get-SqliteExecutable {
    $command = Get-Command 'sqlite3' -ErrorAction SilentlyContinue
    if (-not $command) {
        throw 'Das Programm sqlite3 wurde nicht gefunden.'
    }
    return $command.Source
}

function ConvertTo-SqlLiteral {
    param([AllowNull()][object]$Value)

    if ($null -eq $Value) {
        return 'NULL'
    }

    if ($Value -is [bool]) {
        return $(if ($Value) { '1' } else { '0' })
    }

    if ($Value -is [string]) {
        return "'" + $Value.Replace("'", "''") + "'"
    }

    return [Convert]::ToString($Value, [Globalization.CultureInfo]::InvariantCulture)
}

function Invoke-Sqlite {
    param(
        [Parameter(Mandatory)][string]$DatabasePath,
        [Parameter(Mandatory)][string]$Sql
    )

    $executable = Get-SqliteExecutable
    $output = $Sql | & $executable -batch -json $DatabasePath
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "sqlite3 ist mit dem Fehlercode $exitCode fehlgeschlagen."
    }

    return ($output -join "`n")
}

function Invoke-SqliteQuery {
    param(
        [Parameter(Mandatory)][string]$DatabasePath,
        [Parameter(Mandatory)][string]$Sql
    )

    $output = Invoke-Sqlite -DatabasePath $DatabasePath -Sql $Sql
    if ([string]::IsNullOrWhiteSpace($output)) {
        return ,@()
    }

    $parsed = ConvertFrom-Json -InputObject $output -AsHashtable
    return ,@($parsed)
}

function Get-PathMetadata {
    param([Parameter(Mandatory)][string]$Path)

    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        $mtime = $item.LastWriteTime
        $mtimeUtc = $mtime.ToUniversalTime()
        $timestamp = ([DateTimeOffset]$mtimeUtc).ToUnixTimeMilliseconds() / 1000.0

        $iso = $mtime.ToString('yyyy-MM-ddTHH:mm:ss.fffffff')
        $iso = $iso.TrimEnd('0').TrimEnd('.')

        $size = 0L
        if (-not $item.PSIsContainer) {
            $size = [long]$item.Length
        }

        return @{
            size      = $size
            mtime     = $timestamp
            mtime_iso = $iso
        }
    }
    catch {
        return @{
            size      = 0L
            mtime     = 0.0
            mtime_iso = $null
        }
    }
}

function Get-RelativePathString {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$Path
    )

    return [IO.Path]::GetRelativePath($Root, $Path)
}

class TreeIndexerV2 {
    [string]$db_path
    [object]$conn

    TreeIndexerV2() {
        $this.db_path = Join-Path $script:DbDir 'tree.db'
        $this.conn = $null
    }

    [object] connect() {
        $this.conn = $this.db_path
        return $this.conn
    }

    [object] init_schema_v2() {
        $null = $this.connect()
        $sql = @'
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
);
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
);
CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id);
CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path);
CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp);
CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type);
'@

        $null = Invoke-Sqlite -DatabasePath $this.db_path -Sql $sql
        Write-Output '✅ tree.db Schema v2 erstellt/aktualisiert'
        return $this
    }

    [hashtable] get_file_metadata([string]$full_path) {
        return Get-PathMetadata -Path $full_path
    }

    [string] generate_file_id([string]$relative_path) {
        $bytes = [Text.Encoding]::UTF8.GetBytes($relative_path)
        $hash = [Security.Cryptography.MD5]::HashData($bytes)
        $hex = [Convert]::ToHexString($hash).ToLowerInvariant()
        return $hex.Substring(0, 16)
    }

    [object[]] scan_directory_detailed([string]$root_path, [int]$max_depth = 8) {
        $entries = [Collections.Generic.List[object]]::new()
        $root = [IO.Path]::GetFullPath($root_path)

        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            return ,$entries.ToArray()
        }

        $pending = [Collections.Generic.Stack[string]]::new()
        $pending.Push($root)

        while ($pending.Count -gt 0) {
            $currentDirectory = $pending.Pop()

            try {
                $children = @(Get-ChildItem -LiteralPath $currentDirectory -Force -ErrorAction Stop)
            }
            catch {
                continue
            }

            for ($i = $children.Count - 1; $i -ge 0; $i--) {
                $item = $children[$i]
                $relativePath = Get-RelativePathString -Root $root -Path $item.FullName
                $depth = @($relativePath -split '[\\/]').Count

                if ($depth -gt $max_depth) {
                    continue
                }

                $metadata = $this.get_file_metadata($item.FullName)
                $isSymlink = (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)

                # pathlib.Path.is_dir() wird vor is_symlink() geprüft.
                if ($item.PSIsContainer) {
                    $type = 'directory'
                }
                elseif ($isSymlink) {
                    $type = 'symlink'
                }
                else {
                    $type = 'file'
                }

                $parentPath = [IO.Path]::GetDirectoryName($relativePath)
                if ([string]::IsNullOrEmpty($parentPath)) {
                    $parentPath = ''
                }

                $entries.Add(@{
                    file_id         = $this.generate_file_id($relativePath)
                    root_path       = $root_path
                    relative_path   = $relativePath
                    name            = $item.Name
                    type            = $type
                    depth           = $depth
                    parent_path     = $parentPath
                    size_bytes      = $metadata.size
                    mtime_timestamp = $metadata.mtime
                    mtime_iso       = $metadata.mtime_iso
                })

                if ($item.PSIsContainer -and -not $isSymlink) {
                    $pending.Push($item.FullName)
                }
            }
        }

        return ,$entries.ToArray()
    }

    [hashtable] update_database([object[]]$entries) {
        $null = $this.connect()
        $existingRows = Invoke-SqliteQuery -DatabasePath $this.db_path -Sql 'SELECT * FROM tree_entries_v2;'

        $existingById = @{}
        foreach ($row in $existingRows) {
            $existingById[[string]$row['file_id']] = $row
        }

        $nowTimestamp = [DateTimeOffset]::Now.ToUnixTimeMilliseconds() / 1000.0
        $stats = @{
            new       = 0
            modified  = 0
            unchanged = 0
            moved     = 0
            deleted   = 0
        }

        $statements = [Collections.Generic.List[string]]::new()
        $statements.Add('BEGIN IMMEDIATE;')
        $statements.Add('UPDATE tree_entries_v2 SET change_type = NULL;')

        foreach ($entry in $entries) {
            $fileId = [string]$entry['file_id']
            $sqlFileId = ConvertTo-SqlLiteral $fileId

            if ($existingById.ContainsKey($fileId)) {
                $row = $existingById[$fileId]
                $oldMtime = 0.0
                $oldSize = 0L

                if ($null -ne $row['mtime_timestamp']) {
                    $oldMtime = [double]$row['mtime_timestamp']
                }
                if ($null -ne $row['size_bytes']) {
                    $oldSize = [long]$row['size_bytes']
                }

                $oldPath = [string]$row['relative_path']
                $sizeChange = [long]$entry['size_bytes'] - $oldSize

                if ($oldPath -ne [string]$entry['relative_path']) {
                    $changeType = 'MOVED'
                    $stats.moved++
                }
                elseif ($oldMtime -ne [double]$entry['mtime_timestamp'] -or $oldSize -ne [long]$entry['size_bytes']) {
                    $changeType = 'MODIFIED'
                    $stats.modified++
                }
                else {
                    $changeType = 'UNCHANGED'
                    $stats.unchanged++
                }

                $previousPath = if ($changeType -eq 'MOVED') { ConvertTo-SqlLiteral $oldPath } else { 'NULL' }
                $originalPath = if ($changeType -eq 'MOVED') { ConvertTo-SqlLiteral $oldPath } else { 'NULL' }

                $statements.Add(@"
UPDATE tree_entries_v2 SET
    size_bytes = $(ConvertTo-SqlLiteral $entry['size_bytes']),
    previous_size_bytes = $(ConvertTo-SqlLiteral $oldSize),
    size_change_bytes = $(ConvertTo-SqlLiteral $sizeChange),
    mtime_timestamp = $(ConvertTo-SqlLiteral $entry['mtime_timestamp']),
    mtime_iso = $(ConvertTo-SqlLiteral $entry['mtime_iso']),
    last_seen_timestamp = $(ConvertTo-SqlLiteral $nowTimestamp),
    change_type = $(ConvertTo-SqlLiteral $changeType),
    previous_path = $previousPath,
    original_path = COALESCE(original_path, $originalPath),
    updated_at = CURRENT_TIMESTAMP
WHERE file_id = $sqlFileId;
"@)

                if ($changeType -eq 'MODIFIED' -or $changeType -eq 'MOVED') {
                    $statements.Add(@"
INSERT INTO file_history
(file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
VALUES (
    $sqlFileId,
    $(ConvertTo-SqlLiteral $nowTimestamp),
    $(ConvertTo-SqlLiteral $changeType),
    $(ConvertTo-SqlLiteral $oldPath),
    $(ConvertTo-SqlLiteral $entry['relative_path']),
    $(ConvertTo-SqlLiteral $oldSize),
    $(ConvertTo-SqlLiteral $entry['size_bytes'])
);
"@)
                }
            }
            else {
                $stats.new++
                $statements.Add(@"
INSERT INTO tree_entries_v2
(file_id, root_path, relative_path, name, type, depth, parent_path,
 size_bytes, previous_size_bytes, size_change_bytes,
 mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
 change_type, content_hash)
VALUES (
    $sqlFileId,
    $(ConvertTo-SqlLiteral $entry['root_path']),
    $(ConvertTo-SqlLiteral $entry['relative_path']),
    $(ConvertTo-SqlLiteral $entry['name']),
    $(ConvertTo-SqlLiteral $entry['type']),
    $(ConvertTo-SqlLiteral $entry['depth']),
    $(ConvertTo-SqlLiteral $entry['parent_path']),
    $(ConvertTo-SqlLiteral $entry['size_bytes']),
    $(ConvertTo-SqlLiteral $entry['size_bytes']),
    0,
    $(ConvertTo-SqlLiteral $entry['mtime_timestamp']),
    $(ConvertTo-SqlLiteral $entry['mtime_iso']),
    $(ConvertTo-SqlLiteral $nowTimestamp),
    $(ConvertTo-SqlLiteral $nowTimestamp),
    'NEW',
    NULL
);
"@)
            }
        }

        $deletedBefore = $nowTimestamp - 3600
        $statements.Add(@"
UPDATE tree_entries_v2
SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP
WHERE change_type IS NULL OR last_seen_timestamp < $(ConvertTo-SqlLiteral $deletedBefore);
SELECT changes() AS deleted;
COMMIT;
"@)

        $result = Invoke-SqliteQuery -DatabasePath $this.db_path -Sql ($statements -join "`n")
        if ($result.Count -gt 0 -and $null -ne $result[0]['deleted']) {
            $stats.deleted = [int]$result[0]['deleted']
        }

        return $stats
    }

    [string] export_changes([double]$since_hours = 24) {
        $null = $this.connect()
        $since = [DateTimeOffset]::Now.ToUnixTimeMilliseconds() / 1000.0 - ($since_hours * 3600)

        $changes = Invoke-SqliteQuery -DatabasePath $this.db_path -Sql @"
SELECT * FROM tree_entries_v2
WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
AND last_seen_timestamp > $(ConvertTo-SqlLiteral $since)
ORDER BY last_seen_timestamp DESC;
"@

        $exportFile = Join-Path $script:Workspace "tree_changes_last_${since_hours}h.json"
        $json = ConvertTo-Json -InputObject @($changes) -Depth 100
        [IO.File]::WriteAllText($exportFile, $json + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))

        Write-Output "✅ Änderungen exportiert: $exportFile ($($changes.Count) Einträge)"
        return $exportFile
    }
}

function main {
    Write-Output ('=' * 60)
    Write-Output 'TREE INDEXER v2 - Erweitertes Tracking'
    Write-Output ('=' * 60)

    $indexer = [TreeIndexerV2]::new()
    $null = $indexer.init_schema_v2()

    Write-Output "`n--- Scanning Workspace ---"
    $entries = $indexer.scan_directory_detailed('/home/openclaw/.openclaw/workspace/', 8)
    Write-Output "Gefunden: $($entries.Count) Einträge"

    Write-Output "`n--- Aktualisiere Datenbank ---"
    $stats = $indexer.update_database($entries)
    Write-Output 'Statistiken:'
    Write-Output "  NEU:        $($stats['new'])"
    Write-Output "  MODIFIED:   $($stats['modified'])"
    Write-Output "  MOVED:      $($stats['moved'])"
    Write-Output "  UNCHANGED:  $($stats['unchanged'])"
    Write-Output "  DELETED:    $($stats['deleted'])"

    Write-Output "`n--- Exportiere Änderungen (24h) ---"
    $null = $indexer.export_changes(24)

    Write-Output "`n$('=' * 60)"
    Write-Output 'TREE INDEXING ABGESCHLOSSEN'
    Write-Output ('=' * 60)
}

main
