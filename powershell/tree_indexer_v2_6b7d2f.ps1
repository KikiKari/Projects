#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "bbf0c10e08415c448bdb250a51135624abe8c2288427784ae06c6e4a25ef5570", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "powershell"}
# tree_indexer_v2.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
# Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Tree Indexer v2 - Erweitertes Tracking mit Metadaten (PowerShell 7 Port)
.DESCRIPTION
    Scannt ein Verzeichnis, trackt Dateiänderungen (NEU, MODIFIED, MOVED, DELETED, UNCHANGED)
    und speichert Metadaten in einer JSON-basierten Datenbank mit Historie.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Konfiguration
$WORKSPACE = '/workspace'
$DB_DIR = Join-Path $WORKSPACE 'db'
$DB_FILE = Join-Path $DB_DIR 'tree_v2.json'
$HISTORY_FILE = Join-Path $DB_DIR 'file_history_v2.json'
$MAX_DEPTH = 8

# Sicherstellen, dass DB-Verzeichnis existiert
if (-not (Test-Path $DB_DIR)) {
    New-Item -ItemType Directory -Path $DB_DIR -Force | Out-Null
}

# Hilfsfunktionen
function Get-FileMetadata {
    param([string]$FullPath)
    try {
        $item = Get-Item -LiteralPath $FullPath -ErrorAction Stop
        $size = if ($item.PSIsContainer) { 0 } else { $item.Length }
        $mtime = $item.LastWriteTimeUtc
        return @{
            size = $size
            mtime = [double]$mtime.Subtract([DateTime]::UtcEpoch).TotalSeconds
            mtime_iso = $mtime.ToString('o')
        }
    }
    catch {
        return @{ size = 0; mtime = 0.0; mtime_iso = $null }
    }
}

function Generate-FileId {
    param([string]$RelativePath)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($RelativePath)
    $hash = [System.Security.Cryptography.MD5]::Create().ComputeHash($bytes)
    return (-join ($hash | ForEach-Object { $_.ToString('x2') })).Substring(0, 16)
}

function Load-Database {
    if (Test-Path $DB_FILE) {
        $content = Get-Content -Path $DB_FILE -Raw -Encoding UTF8
        return $content | ConvertFrom-Json -Depth 100
    }
    return @()
}

function Save-Database {
    param([object[]]$Data)
    $json = $Data | ConvertTo-Json -Depth 100 -Compress
    Set-Content -Path $DB_FILE -Value $json -Encoding UTF8 -NoNewline
}

function Load-History {
    if (Test-Path $HISTORY_FILE) {
        $content = Get-Content -Path $HISTORY_FILE -Raw -Encoding UTF8
        return $content | ConvertFrom-Json -Depth 100
    }
    return @()
}

function Save-History {
    param([object[]]$Data)
    $json = $Data | ConvertTo-Json -Depth 100 -Compress
    Set-Content -Path $HISTORY_FILE -Value $json -Encoding UTF8 -NoNewline
}

function Scan-DirectoryDetailed {
    param([string]$RootPath, [int]$MaxDepth = 8)
    $entries = @()
    $root = Get-Item -LiteralPath $RootPath
    
    $allItems = Get-ChildItem -LiteralPath $RootPath -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($item in $allItems) {
        try {
            $relative = $item.FullName.Substring($root.FullName.Length + 1)
            $depth = ($relative -split '[\\/]').Count
            if ($depth -gt $MaxDepth) { continue }
            
            $fileId = Generate-FileId $relative
            $meta = Get-FileMetadata $item.FullName
            $parent = Split-Path -Path $relative -Parent
            if ($parent -eq '') { $parent = '' }
            
            $type = if ($item.PSIsContainer) { 'directory' }
                    elseif ($item.LinkType -eq 'SymbolicLink') { 'symlink' }
                    else { 'file' }
            
            $entries += [pscustomobject]@{
                file_id           = $fileId
                root_path         = $RootPath
                relative_path     = $relative
                name              = $item.Name
                type              = $type
                depth             = $depth
                parent_path       = $parent
                size_bytes        = $meta.size
                mtime_timestamp   = $meta.mtime
                mtime_iso         = $meta.mtime_iso
            }
        }
        catch {
            Write-Warning "Fehler beim Verarbeiten von $($item.FullName): $_"
        }
    }
    return $entries
}

function Update-Database {
    param([object[]]$Entries)
    
    $db = Load-Database
    $history = Load-History
    $now = Get-Date
    $nowTimestamp = [double]$now.ToUniversalTime().Subtract([DateTime]::UtcEpoch).TotalSeconds
    
    # Alle bestehenden Einträge: change_type zurücksetzen (NULL-Äquivalent)
    foreach ($entry in $db) {
        $entry.change_type = $null
    }
    
    $stats = @{ new = 0; modified = 0; unchanged = 0; moved = 0; deleted = 0 }
    
    foreach ($entry in $Entries) {
        $existing = $db | Where-Object { $_.file_id -eq $entry.file_id }
        
        if ($existing) {
            $oldMtime = if ($existing.mtime_timestamp) { [double]$existing.mtime_timestamp } else { 0 }
            $oldSize  = if ($existing.size_bytes) { [int]$existing.size_bytes } else { 0 }
            $oldPath  = $existing.relative_path
            
            $sizeChange = $entry.size_bytes - $oldSize
            
            if ($oldPath -ne $entry.relative_path) {
                $changeType = 'MOVED'
                $stats.moved++
            }
            elseif ($oldMtime -ne $entry.mtime_timestamp -or $oldSize -ne $entry.size_bytes) {
                $changeType = 'MODIFIED'
                $stats.modified++
            }
            else {
                $changeType = 'UNCHANGED'
                $stats.unchanged++
            }
            
            # Update existing entry
            $existing.size_bytes           = $entry.size_bytes
            $existing.previous_size_bytes  = $oldSize
            $existing.size_change_bytes    = $sizeChange
            $existing.mtime_timestamp      = $entry.mtime_timestamp
            $existing.mtime_iso            = $entry.mtime_iso
            $existing.last_seen_timestamp  = $nowTimestamp
            $existing.change_type          = $changeType
            $existing.previous_path        = if ($changeType -eq 'MOVED') { $oldPath } else { $null }
            $existing.original_path        = if ($changeType -eq 'MOVED' -and -not $existing.original_path) { $oldPath } else { $existing.original_path }
            $existing.updated_at           = $now.ToString('o')
            
            # History loggen
            if ($changeType -in @('MODIFIED', 'MOVED')) {
                $history += [pscustomobject]@{
                    id              = ($history.Count + 1)
                    file_id         = $entry.file_id
                    timestamp       = $nowTimestamp
                    change_type     = $changeType
                    old_path        = $oldPath
                    new_path        = $entry.relative_path
                    old_size        = $oldSize
                    new_size        = $entry.size_bytes
                }
            }
        }
        else {
            # Neue Datei
            $stats.new++
            $newEntry = [pscustomobject]@{
                file_id                = $entry.file_id
                root_path              = $entry.root_path
                relative_path          = $entry.relative_path
                name                   = $entry.name
                type                   = $entry.type
                depth                  = $entry.depth
                parent_path            = $entry.parent_path
                size_bytes             = $entry.size_bytes
                previous_size_bytes    = $entry.size_bytes
                size_change_bytes      = 0
                mtime_timestamp        = $entry.mtime_timestamp
                mtime_iso              = $entry.mtime_iso
                first_seen_timestamp   = $nowTimestamp
                last_seen_timestamp    = $nowTimestamp
                change_type            = 'NEW'
                original_name          = $null
                original_path          = $null
                previous_path          = $null
                content_hash           = $null
                created_at             = $now.ToString('o')
                updated_at             = $now.ToString('o')
            }
            $db += $newEntry
        }
    }
    
    # Einträge markieren, die nicht aktualisiert wurden (älter als 1 Stunde) als DELETED
    $cutoff = $nowTimestamp - 3600
    $potentiallyDeleted = $db | Where-Object { 
        (-not $_.change_type) -or ($_.last_seen_timestamp -lt $cutoff) 
    }
    
    foreach ($item in $potentiallyDeleted) {
        $item.change_type = 'DELETED'
        $item.updated_at  = $now.ToString('o')
        $stats.deleted++
    }
    
    Save-Database $db
    Save-History $history
    return $stats
}

function Export-Changes {
    param([int]$SinceHours = 24)
    
    $db = Load-Database
    $since = (Get-Date).ToUniversalTime().Subtract([DateTime]::UtcEpoch).TotalSeconds - ($SinceHours * 3600)
    
    $changes = $db | Where-Object { 
        $_.change_type -in @('NEW', 'MODIFIED', 'MOVED', 'DELETED') -and
        $_.last_seen_timestamp -gt $since
    } | Sort-Object last_seen_timestamp -Descending
    
    $exportFile = Join-Path $WORKSPACE "tree_changes_last_${SinceHours}h.json"
    $changes | ConvertTo-Json -Depth 100 | Set-Content -Path $exportFile -Encoding UTF8
    
    Write-Host "✅ Änderungen exportiert: $exportFile ($($changes.Count) Einträge)" -ForegroundColor Green
    return $exportFile
}

# Hauptprogramm
Write-Host "=" * 60
Write-Host "TREE INDEXER v2 - Erweitertes Tracking (PowerShell 7)"
Write-Host "=" * 60

Write-Host "`n--- Scanning Workspace ---"
$entries = Scan-DirectoryDetailed -RootPath $WORKSPACE -MaxDepth $MAX_DEPTH
Write-Host "Gefunden: $($entries.Count) Einträge"

Write-Host "`n--- Aktualisiere Datenbank ---"
$stats = Update-Database -Entries $entries
Write-Host "Statistiken:"
Write-Host "  NEU:        $($stats.new)"
Write-Host "  MODIFIED:   $($stats.modified)"
Write-Host "  MOVED:      $($stats.moved)"
Write-Host "  UNCHANGED:  $($stats.unchanged)"
Write-Host "  DELETED:    $($stats.deleted)"

Write-Host "`n--- Exportiere Änderungen (24h) ---"
Export-Changes -SinceHours 24

Write-Host "`n" + "=" * 60
Write-Host "TREE INDEXING ABGESCHLOSSEN"
Write-Host "=" * 60
