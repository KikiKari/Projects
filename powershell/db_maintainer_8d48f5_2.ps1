#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "c6c1d8d56a60da822b1230a7b564e8b8ce706816b5aa0672e257468fd79746ff", "source_sha256": "8d48f51942bb1c171bbd41e0696beb0722cb4b94d6596233f54b32928b645086", "target_language": "powershell"}
# db_maintainer.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:scripts/db_maintainer.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$scriptPath = $PSCommandPath
$workspace = if ($env:OPENCLAW_WORKSPACE) {
    [System.IO.Path]::GetFullPath($env:OPENCLAW_WORKSPACE)
} else {
    $parent = Split-Path -Parent $scriptPath
    [System.IO.Path]::GetFullPath((Split-Path -Parent $parent))
}

$dbDir = $workspace
$backupDir = Join-Path $workspace 'db/backups'
$logDir = Join-Path $workspace 'logs/db-maintainer'
$importantDir = Join-Path $workspace 'important'

foreach ($directory in @($backupDir, $logDir, $importantDir)) {
    [System.IO.Directory]::CreateDirectory($directory) | Out-Null
}

function Get-IsoTimestamp {
    return [DateTime]::Now.ToString('yyyy-MM-ddTHH:mm:ss.ffffff', [Globalization.CultureInfo]::InvariantCulture)
}

function Write-MaintainerLog {
    param(
        [Parameter(Mandatory)][string]$Level,
        [Parameter(Mandatory)][string]$Message
    )

    $timestamp = [DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)
    $line = "[$timestamp] [$Level] $Message"
    Write-Host $line

    $today = [DateTime]::Now.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
    $logFile = Join-Path $logDir "$today.log"
    [System.IO.File]::AppendAllText($logFile, "$line`n", [System.Text.UTF8Encoding]::new($false))
}

function Invoke-ExternalCommand {
    param(
        [Parameter(Mandatory)][string]$FileName,
        [Parameter(Mandatory)][string[]]$Arguments,
        [Parameter(Mandatory)][int]$TimeoutSeconds
    )

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $FileName
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.CreateNoWindow = $true

    foreach ($argument in $Arguments) {
        $startInfo.ArgumentList.Add($argument)
    }

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo

    try {
        if (-not $process.Start()) {
            throw "Konnte Prozess nicht starten: $FileName"
        }

        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()

        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            try {
                $process.Kill($true)
            } catch {
                $process.Kill()
            }
            $process.WaitForExit()
            throw "Prozess-Timeout nach $TimeoutSeconds Sekunden: $FileName"
        }

        return [pscustomobject]@{
            ExitCode = $process.ExitCode
            StdOut   = $stdoutTask.GetAwaiter().GetResult()
            StdErr   = $stderrTask.GetAwaiter().GetResult()
        }
    } finally {
        $process.Dispose()
    }
}

function Get-FileHashMD5 {
    param([Parameter(Mandatory)][string]$FilePath)

    try {
        $stream = [System.IO.File]::OpenRead($FilePath)
        try {
            $md5 = [System.Security.Cryptography.MD5]::Create()
            try {
                $bytes = $md5.ComputeHash($stream)
                return [Convert]::ToHexString($bytes).ToLowerInvariant()
            } finally {
                $md5.Dispose()
            }
        } finally {
            $stream.Dispose()
        }
    } catch {
        return $null
    }
}

function Test-IsSymlink {
    param([Parameter(Mandatory)][System.IO.FileSystemInfo]$Item)

    return (($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Get-TreeFallback {
    param([int]$MaxDepth = 8)

    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add($workspace)

    $walk = {
        param(
            [string]$DirectoryPath,
            [string]$Prefix,
            [int]$Depth
        )

        if ($Depth -gt $MaxDepth) {
            return
        }

        try {
            $entries = @(Get-ChildItem -LiteralPath $DirectoryPath -Force -ErrorAction Stop |
                Sort-Object -Property @{ Expression = { if ($_.PSIsContainer) { 0 } else { 1 } } }, Name)
        } catch {
            return
        }

        for ($i = 0; $i -lt $entries.Count; $i++) {
            $entry = $entries[$i]
            $isLast = ($i -eq $entries.Count - 1)
            $connector = if ($isLast) { '└── ' } else { '├── ' }
            $lines.Add($Prefix + $connector + $entry.Name)

            if ($entry.PSIsContainer -and -not (Test-IsSymlink $entry)) {
                $extension = if ($isLast) { '    ' } else { '│   ' }
                & $walk $entry.FullName ($Prefix + $extension) ($Depth + 1)
            }
        }
    }

    & $walk $workspace '' 1
    return ($lines -join "`n") + "`n"
}

function Invoke-TreeCommand {
    try {
        $result = Invoke-ExternalCommand -FileName 'tree' -Arguments @('-a', '-L', '8', $workspace) -TimeoutSeconds 60
        if ($result.ExitCode -eq 0) {
            Write-MaintainerLog 'INFO' 'tree -a -L 8 erfolgreich ausgeführt'
            return $result.StdOut
        }

        Write-MaintainerLog 'WARN' "tree command fehlgeschlagen: $($result.StdErr.Trim()) – nutze PowerShell-Fallback"
        return Get-TreeFallback
    } catch {
        Write-MaintainerLog 'ERROR' "tree command Exception: $_"
        return $null
    }
}

function Update-TreeFile {
    param([AllowNull()][string]$TreeOutput)

    if (-not $TreeOutput) {
        return $false
    }

    $treeFile = Join-Path $importantDir 'openclaw-tree.txt'
    $header = @"
# OpenClaw Workspace Tree
# Generiert: $(Get-IsoTimestamp)
# Befehl: tree -a -L 8 $workspace
# Diese Datei wird automatisch von db-maintainer aktualisiert

"@

    try {
        [System.IO.File]::WriteAllText(
            $treeFile,
            $header + $TreeOutput,
            [System.Text.UTF8Encoding]::new($false)
        )
        Write-MaintainerLog 'INFO' "openclaw-tree.txt aktualisiert: $treeFile"
        return $true
    } catch {
        Write-MaintainerLog 'ERROR' "Fehler beim Schreiben von openclaw-tree.txt: $_"
        return $false
    }
}

function Get-DocumentationFiles {
    $docs = [System.Collections.Generic.List[object]]::new()
    $root = Get-Item -LiteralPath $workspace

    # Entspricht den beiden Mustern *.md und **/*.md; Dateien im Stammverzeichnis
    # werden dadurch wie in der Python-Version gegebenenfalls zweimal erfasst.
    $rootFiles = @(Get-ChildItem -LiteralPath $workspace -File -Force -ErrorAction SilentlyContinue |
        Where-Object { [string]::Equals($_.Extension, '.md', [StringComparison]::Ordinal) })

    $allFiles = @(Get-ChildItem -LiteralPath $workspace -File -Force -Recurse -ErrorAction SilentlyContinue |
        Where-Object { [string]::Equals($_.Extension, '.md', [StringComparison]::Ordinal) })

    foreach ($file in @($rootFiles) + @($allFiles)) {
        if (Test-IsSymlink $file) {
            continue
        }

        $filePath = $file.FullName
        if ($filePath.Contains('db/backups', [StringComparison]::Ordinal) -or
            $filePath.Contains('node_modules', [StringComparison]::Ordinal)) {
            continue
        }

        $relativePath = [System.IO.Path]::GetRelativePath($root.FullName, $filePath)
        $docs.Add([pscustomobject]@{
            Path  = $relativePath
            Hash  = Get-FileHashMD5 $filePath
            MTime = $file.LastWriteTimeUtc
        })
    }

    return ,$docs.ToArray()
}

function Get-DefaultState {
    $hashes = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    return @{
        last_check      = $null
        last_backup     = $null
        last_tree_update = $null
        file_hashes     = $hashes
    }
}

function Read-MaintainerState {
    $stateFile = Join-Path $dbDir 'maintainer_state.json'
    if (-not (Test-Path -LiteralPath $stateFile -PathType Leaf)) {
        return Get-DefaultState
    }

    $loaded = Get-Content -LiteralPath $stateFile -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
    if ($null -eq $loaded) {
        return Get-DefaultState
    }

    if (-not $loaded.ContainsKey('file_hashes') -or $null -eq $loaded['file_hashes']) {
        $loaded['file_hashes'] = @{}
    }

    $hashes = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)
    foreach ($key in $loaded['file_hashes'].Keys) {
        $hashes[[string]$key] = $loaded['file_hashes'][$key]
    }
    $loaded['file_hashes'] = $hashes

    foreach ($key in @('last_check', 'last_backup', 'last_tree_update')) {
        if (-not $loaded.ContainsKey($key)) {
            $loaded[$key] = $null
        }
    }

    return $loaded
}

function Save-MaintainerState {
    param([Parameter(Mandatory)]$State)

    $stateFile = Join-Path $dbDir 'maintainer_state.json'
    $json = ConvertTo-Json -InputObject $State -Depth 10
    [System.IO.File]::WriteAllText($stateFile, $json + "`n", [System.Text.UTF8Encoding]::new($false))
}

function Get-Changes {
    param([Parameter(Mandatory)]$State)

    $currentDocs = @(Get-DocumentationFiles)
    $changes = [System.Collections.Generic.List[string]]::new()
    $currentHashes = [System.Collections.Generic.Dictionary[string, object]]::new([StringComparer]::Ordinal)

    foreach ($doc in $currentDocs) {
        $path = [string]$doc.Path
        $currentHashes[$path] = $doc.Hash

        if (-not $State['file_hashes'].ContainsKey($path)) {
            $changes.Add("NEW: $path")
        } elseif ($State['file_hashes'][$path] -ne $doc.Hash) {
            $changes.Add("CHANGED: $path")
        }
    }

    foreach ($oldPath in $State['file_hashes'].Keys) {
        if (-not $currentHashes.ContainsKey([string]$oldPath)) {
            $changes.Add("DELETED: $oldPath")
        }
    }

    return [pscustomobject]@{
        Changes       = $changes.ToArray()
        CurrentHashes = $currentHashes
    }
}

function Invoke-DatabaseUpdate {
    try {
        $scriptFile = Join-Path $workspace 'scripts/update_docs_db.py'
        $result = Invoke-ExternalCommand -FileName 'python3' -Arguments @($scriptFile) -TimeoutSeconds 60

        if ($result.ExitCode -eq 0) {
            Write-MaintainerLog 'INFO' 'docs.db aktualisiert'
            return $true
        }

        Write-MaintainerLog 'ERROR' "DB-Update fehlgeschlagen: $($result.StdErr)"
        return $false
    } catch {
        Write-MaintainerLog 'ERROR' "DB-Update Exception: $_"
        return $false
    }
}

function Invoke-TreeDatabaseUpdate {
    try {
        $scriptFile = Join-Path $workspace 'scripts/tree_indexer_v2.py'
        $result = Invoke-ExternalCommand -FileName 'python3' -Arguments @($scriptFile) -TimeoutSeconds 120

        if ($result.ExitCode -eq 0) {
            Write-MaintainerLog 'INFO' 'tree.db v2 aktualisiert'
            return $true
        }

        Write-MaintainerLog 'ERROR' "Tree-DB v2 fehlgeschlagen: $($result.StdErr)"
        return $false
    } catch {
        Write-MaintainerLog 'ERROR' "Tree-DB v2 Exception: $_"
        return $false
    }
}

function New-DatabaseBackup {
    $timestamp = [DateTime]::Now.ToString('yyyy-MM-dd_HH-mm', [Globalization.CultureInfo]::InvariantCulture)

    foreach ($dbName in @('docs.db', 'tree.db')) {
        $source = Join-Path $dbDir $dbName
        if (Test-Path -LiteralPath $source -PathType Leaf) {
            $backupName = "${timestamp}_${dbName}.bak"
            $backupPath = Join-Path $backupDir $backupName
            Copy-Item -LiteralPath $source -Destination $backupPath -Force

            $sourceInfo = Get-Item -LiteralPath $source
            [System.IO.File]::SetLastWriteTime($backupPath, $sourceInfo.LastWriteTime)
            [System.IO.File]::SetCreationTime($backupPath, $sourceInfo.CreationTime)
            Write-MaintainerLog 'INFO' "Backup erstellt: $backupName"
        }
    }

    return $timestamp
}

function Remove-OldBackups {
    $cutoff = [DateTime]::Now.AddDays(-3)
    $deleted = 0

    foreach ($dbName in @('docs.db', 'tree.db')) {
        $backups = @(Get-ChildItem -LiteralPath $backupDir -File -Filter "*_${dbName}.bak" -ErrorAction SilentlyContinue)

        foreach ($backup in $backups) {
            try {
                $parts = $backup.Name.Split('_')
                $dateText = $parts[0]
                $timeText = $parts[1]
                $backupTime = [DateTime]::ParseExact(
                    "$dateText`_$timeText",
                    'yyyy-MM-dd_HH-mm',
                    [Globalization.CultureInfo]::InvariantCulture
                )

                if ($backupTime -lt $cutoff) {
                    Remove-Item -LiteralPath $backup.FullName
                    $deleted++
                    Write-MaintainerLog 'INFO' "Altes Backup gelöscht: $($backup.Name)"
                }
            } catch {
                Write-MaintainerLog 'WARN' "Konnte Backup-Datum nicht parsen: $($backup.Name)"
            }
        }
    }

    if ($deleted -eq 0) {
        Write-MaintainerLog 'INFO' 'Keine alten Backups zum Löschen'
    } else {
        Write-MaintainerLog 'INFO' "$deleted alte Backups gelöscht (< 3 Tage)"
    }
}

function Invoke-MaintenanceCycle {
    Write-MaintainerLog 'INFO' ('=' * 60)
    Write-MaintainerLog 'INFO' 'DB MAINTAINER CYCLE START'
    Write-MaintainerLog 'INFO' ('=' * 60)

    $state = Read-MaintainerState

    # 1. Tree-Befehl ausführen und in openclaw-tree.txt schreiben
    Write-MaintainerLog 'INFO' 'Führe tree -a -L 8 aus...'
    $treeOutput = Invoke-TreeCommand
    if ($treeOutput) {
        Update-TreeFile $treeOutput | Out-Null
        $state['last_tree_update'] = Get-IsoTimestamp
    }

    # 2. tree.db aktualisieren (intern v2)
    Write-MaintainerLog 'INFO' 'Aktualisiere tree.db v2...'
    Invoke-TreeDatabaseUpdate | Out-Null

    # 3. Änderungen prüfen
    Write-MaintainerLog 'INFO' 'Prüfe auf Dokumentations-Änderungen...'
    $changeResult = Get-Changes $state
    $changes = @($changeResult.Changes)
    $currentHashes = $changeResult.CurrentHashes

    if ($changes.Count -gt 0) {
        Write-MaintainerLog 'INFO' "$($changes.Count) Änderungen gefunden:"
        foreach ($change in $changes | Select-Object -First 10) {
            Write-MaintainerLog 'INFO' "  - $change"
        }
        if ($changes.Count -gt 10) {
            Write-MaintainerLog 'INFO' "  ... und $($changes.Count - 10) weitere"
        }

        # 4. docs.db aktualisieren
        Write-MaintainerLog 'INFO' 'Aktualisiere docs.db...'
        if (Invoke-DatabaseUpdate) {
            $state['last_check'] = Get-IsoTimestamp
            $state['file_hashes'] = $currentHashes
        }
    } else {
        Write-MaintainerLog 'INFO' 'Keine Dokumentations-Änderungen gefunden'
    }

    # 5. Prüfe ob Backup fällig (stündlich)
    $lastBackup = $state['last_backup']
    if ($lastBackup) {
        $lastBackupTime = [DateTime]::Parse([string]$lastBackup, [Globalization.CultureInfo]::InvariantCulture)
        $doBackup = ([DateTime]::Now - $lastBackupTime) -ge [TimeSpan]::FromHours(1)
    } else {
        $doBackup = $true
    }

    if ($doBackup) {
        Write-MaintainerLog 'INFO' 'Erstelle stündliches Backup...'
        $null = New-DatabaseBackup
        $state['last_backup'] = Get-IsoTimestamp

        # 6. Alte Backups aufräumen (3 Tage Retention)
        Write-MaintainerLog 'INFO' 'Räume alte Backups auf (3 Tage Retention)...'
        Remove-OldBackups
    } else {
        Write-MaintainerLog 'INFO' 'Backup nicht nötig (letztes < 1h)'
    }

    Save-MaintainerState $state

    Write-MaintainerLog 'INFO' ('=' * 60)
    Write-MaintainerLog 'INFO' 'DB MAINTAINER CYCLE END'
    Write-MaintainerLog 'INFO' ('=' * 60)
}

try {
    Invoke-MaintenanceCycle
} catch {
    Write-MaintainerLog 'ERROR' "CRITICAL ERROR: $_"
    exit 1
}
