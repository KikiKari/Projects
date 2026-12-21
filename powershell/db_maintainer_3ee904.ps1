#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "61b9c35e1be076fff26ea9f42b89adc3db9cc2dc89c123a28600d28a902b5383", "source_sha256": "3ee904e4ee842489bd9bef8522f5a93fc06583e6cb1c3c5243afae19a4e2ed5f", "target_language": "powershell"}
# db_maintainer.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/db-maintainer/scripts/db_maintainer.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$script:WORKSPACE = '/home/openclaw/.openclaw/workspace'
$script:DB_DIR = Join-Path $script:WORKSPACE 'db'
$script:BACKUP_DIR = Join-Path $script:DB_DIR 'backups'
$script:LOG_DIR = Join-Path $script:WORKSPACE 'logs/db-maintainer'
$script:IMPORTANT_DIR = Join-Path $script:WORKSPACE 'important'

[System.IO.Directory]::CreateDirectory($script:BACKUP_DIR) | Out-Null
[System.IO.Directory]::CreateDirectory($script:LOG_DIR) | Out-Null

function Format-IsoDateTime {
    param([datetime]$DateTime)

    $value = $DateTime.ToString('yyyy-MM-ddTHH:mm:ss.ffffff', [System.Globalization.CultureInfo]::InvariantCulture)
    $value = $value.TrimEnd('0').TrimEnd('.')
    return $value
}

function New-MaintainerLogger {
    $today = (Get-Date).ToString('yyyy-MM-dd')
    return @{
        LogFile = Join-Path $script:LOG_DIR "$today.log"
    }
}

function Write-MaintainerLog {
    param(
        [hashtable]$Logger,
        [string]$Level,
        [string]$Message
    )

    $timestamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    $line = "[$timestamp] [$Level] $Message"
    [Console]::WriteLine($line)
    [System.IO.File]::AppendAllText(
        $Logger.LogFile,
        $line + "`n",
        [System.Text.UTF8Encoding]::new($false)
    )
}

function Write-Info {
    param([hashtable]$Logger, [string]$Message)
    Write-MaintainerLog -Logger $Logger -Level 'INFO' -Message $Message
}

function Write-Warn {
    param([hashtable]$Logger, [string]$Message)
    Write-MaintainerLog -Logger $Logger -Level 'WARN' -Message $Message
}

function Write-ErrorLog {
    param([hashtable]$Logger, [string]$Message)
    Write-MaintainerLog -Logger $Logger -Level 'ERROR' -Message $Message
}

function Invoke-CapturedCommand {
    param(
        [string]$Command,
        [string[]]$Arguments,
        [int]$TimeoutSeconds
    )

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $Command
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
        [void]$process.Start()
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()

        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            try {
                $process.Kill($true)
            }
            catch {
                $process.Kill()
            }
            [void]$process.WaitForExit()
            throw "Command timed out after $TimeoutSeconds seconds"
        }

        return [pscustomobject]@{
            ExitCode = $process.ExitCode
            Stdout   = $stdoutTask.GetAwaiter().GetResult()
            Stderr   = $stderrTask.GetAwaiter().GetResult()
        }
    }
    finally {
        $process.Dispose()
    }
}

function Get-FileMd5 {
    param([string]$FilePath)

    try {
        $stream = [System.IO.File]::OpenRead($FilePath)
        try {
            $md5 = [System.Security.Cryptography.MD5]::Create()
            try {
                $bytes = $md5.ComputeHash($stream)
                return [Convert]::ToHexString($bytes).ToLowerInvariant()
            }
            finally {
                $md5.Dispose()
            }
        }
        finally {
            $stream.Dispose()
        }
    }
    catch {
        return $null
    }
}

function New-DatabaseMaintainer {
    return @{
        Logger        = New-MaintainerLogger
        StateFile     = Join-Path $script:DB_DIR 'maintainer_state.json'
        RetentionDays = 3
    }
}

function Get-MaintainerState {
    param([hashtable]$Maintainer)

    if ([System.IO.File]::Exists($Maintainer.StateFile)) {
        $json = [System.IO.File]::ReadAllText($Maintainer.StateFile)
        return ConvertFrom-Json -InputObject $json -AsHashtable
    }

    return @{
        last_check       = $null
        last_backup      = $null
        last_tree_update = $null
        file_hashes      = @{}
    }
}

function Save-MaintainerState {
    param(
        [hashtable]$Maintainer,
        [hashtable]$State
    )

    $json = ConvertTo-Json -InputObject $State -Depth 100
    [System.IO.File]::WriteAllText(
        $Maintainer.StateFile,
        $json,
        [System.Text.UTF8Encoding]::new($false)
    )
}

function Invoke-TreeCommand {
    param([hashtable]$Maintainer)

    try {
        $result = Invoke-CapturedCommand -Command 'tree' `
            -Arguments @('-a', '-L', '8', $script:WORKSPACE) `
            -TimeoutSeconds 60

        if ($result.ExitCode -eq 0) {
            Write-Info $Maintainer.Logger 'tree -a -L 8 erfolgreich ausgeführt'
            return $result.Stdout
        }

        Write-ErrorLog $Maintainer.Logger "tree command fehlgeschlagen: $($result.Stderr)"
        return $null
    }
    catch {
        Write-ErrorLog $Maintainer.Logger "tree command Exception: $($_.Exception.Message)"
        return $null
    }
}

function Update-TreeFile {
    param(
        [hashtable]$Maintainer,
        [AllowNull()][string]$TreeOutput
    )

    if (-not $TreeOutput) {
        return $false
    }

    $treeFile = Join-Path $script:IMPORTANT_DIR 'openclaw-tree.txt'
    $header = @"
# OpenClaw Workspace Tree
# Generiert: $(Format-IsoDateTime (Get-Date))
# Befehl: tree -a -L 8 $script:WORKSPACE
# Diese Datei wird automatisch von db-maintainer aktualisiert

"@

    try {
        [System.IO.File]::WriteAllText(
            $treeFile,
            $header + $TreeOutput,
            [System.Text.UTF8Encoding]::new($false)
        )
        Write-Info $Maintainer.Logger "openclaw-tree.txt aktualisiert: $treeFile"
        return $true
    }
    catch {
        Write-ErrorLog $Maintainer.Logger "Fehler beim Schreiben von openclaw-tree.txt: $($_.Exception.Message)"
        return $false
    }
}

function Get-DocumentationFiles {
    $docs = [System.Collections.Generic.List[object]]::new()

    foreach ($file in Get-ChildItem -LiteralPath $script:WORKSPACE -File -Recurse -Force -ErrorAction Stop) {
        if (-not $file.Name.EndsWith('.md', [System.StringComparison]::Ordinal)) {
            continue
        }

        if (($file.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            continue
        }

        $relativePath = [System.IO.Path]::GetRelativePath($script:WORKSPACE, $file.FullName).Replace('\', '/')
        if ($relativePath.Contains('db/backups', [System.StringComparison]::Ordinal) -or
            $relativePath.Contains('node_modules', [System.StringComparison]::Ordinal)) {
            continue
        }

        $docs.Add(@{
            path  = $relativePath
            hash  = Get-FileMd5 $file.FullName
            mtime = $file.LastWriteTimeUtc.Subtract([datetime]::new(1970, 1, 1, 0, 0, 0, [datetimekind]::Utc)).TotalSeconds
        })
    }

    return $docs
}

function Get-DocumentationChanges {
    param([hashtable]$Maintainer)

    $state = Get-MaintainerState $Maintainer
    $currentDocs = Get-DocumentationFiles
    $changes = [System.Collections.Generic.List[string]]::new()
    $currentHashes = @{}

    foreach ($doc in $currentDocs) {
        $path = $doc.path
        $currentHashes[$path] = $doc.hash

        if (-not $state.file_hashes.ContainsKey($path)) {
            $changes.Add("NEW: $path")
        }
        elseif ($state.file_hashes[$path] -ne $doc.hash) {
            $changes.Add("CHANGED: $path")
        }
    }

    foreach ($oldPath in $state.file_hashes.Keys) {
        if (-not $currentHashes.ContainsKey($oldPath)) {
            $changes.Add("DELETED: $oldPath")
        }
    }

    return [pscustomobject]@{
        Changes       = $changes
        CurrentHashes = $currentHashes
    }
}

function Update-DocumentationDatabase {
    param([hashtable]$Maintainer)

    try {
        $scriptPath = Join-Path $script:WORKSPACE 'scripts/update_docs_db.py'
        $result = Invoke-CapturedCommand -Command 'python3' `
            -Arguments @($scriptPath) `
            -TimeoutSeconds 60

        if ($result.ExitCode -eq 0) {
            Write-Info $Maintainer.Logger 'docs.db aktualisiert'
            return $true
        }

        Write-ErrorLog $Maintainer.Logger "DB-Update fehlgeschlagen: $($result.Stderr)"
        return $false
    }
    catch {
        Write-ErrorLog $Maintainer.Logger "DB-Update Exception: $($_.Exception.Message)"
        return $false
    }
}

function Update-TreeDatabaseV2 {
    param([hashtable]$Maintainer)

    try {
        $scriptPath = Join-Path $script:WORKSPACE 'scripts/tree_indexer_v2.py'
        $result = Invoke-CapturedCommand -Command 'python3' `
            -Arguments @($scriptPath) `
            -TimeoutSeconds 120

        if ($result.ExitCode -eq 0) {
            Write-Info $Maintainer.Logger 'tree.db v2 aktualisiert'
            return $true
        }

        Write-ErrorLog $Maintainer.Logger "Tree-DB v2 fehlgeschlagen: $($result.Stderr)"
        return $false
    }
    catch {
        Write-ErrorLog $Maintainer.Logger "Tree-DB v2 Exception: $($_.Exception.Message)"
        return $false
    }
}

function New-DatabaseBackup {
    param([hashtable]$Maintainer)

    $timestamp = (Get-Date).ToString('yyyy-MM-dd_HH-mm')

    foreach ($dbName in @('docs.db', 'tree.db')) {
        $source = Join-Path $script:DB_DIR $dbName
        if ([System.IO.File]::Exists($source)) {
            $backupName = "${timestamp}_${dbName}.bak"
            $backupPath = Join-Path $script:BACKUP_DIR $backupName
            [System.IO.File]::Copy($source, $backupPath, $true)

            $sourceInfo = [System.IO.FileInfo]::new($source)
            [System.IO.File]::SetLastWriteTimeUtc($backupPath, $sourceInfo.LastWriteTimeUtc)
            [System.IO.File]::SetLastAccessTimeUtc($backupPath, $sourceInfo.LastAccessTimeUtc)
            if ($IsLinux -or $IsMacOS) {
                try {
                    [System.IO.File]::SetUnixFileMode(
                        $backupPath,
                        [System.IO.File]::GetUnixFileMode($source)
                    )
                }
                catch {
                }
            }

            Write-Info $Maintainer.Logger "Backup erstellt: $backupName"
        }
    }

    return $timestamp
}

function Remove-OldBackups {
    param([hashtable]$Maintainer)

    $cutoff = (Get-Date).AddDays(-$Maintainer.RetentionDays)
    $deleted = 0

    foreach ($dbName in @('docs.db', 'tree.db')) {
        $backups = Get-ChildItem -LiteralPath $script:BACKUP_DIR -File -Filter "*_$dbName.bak" -ErrorAction Stop

        foreach ($backup in $backups) {
            try {
                $parts = $backup.Name.Split('_')
                $dateString = $parts[0]
                $timeString = $parts[1]
                $backupTime = [datetime]::ParseExact(
                    "${dateString}_${timeString}",
                    'yyyy-MM-dd_HH-mm',
                    [System.Globalization.CultureInfo]::InvariantCulture
                )

                if ($backupTime -lt $cutoff) {
                    Remove-Item -LiteralPath $backup.FullName
                    $deleted++
                    Write-Info $Maintainer.Logger "Altes Backup gelöscht: $($backup.Name)"
                }
            }
            catch {
                Write-Warn $Maintainer.Logger "Konnte Backup-Datum nicht parsen: $($backup.Name)"
            }
        }
    }

    if ($deleted -eq 0) {
        Write-Info $Maintainer.Logger 'Keine alten Backups zum Löschen'
    }
    else {
        Write-Info $Maintainer.Logger "$deleted alte Backups gelöscht (< 3 Tage)"
    }
}

function Invoke-MaintenanceCycle {
    param([hashtable]$Maintainer)

    Write-Info $Maintainer.Logger ('=' * 60)
    Write-Info $Maintainer.Logger 'DB MAINTAINER CYCLE START'
    Write-Info $Maintainer.Logger ('=' * 60)

    $state = Get-MaintainerState $Maintainer

    # 1. Tree-Befehl ausführen und in openclaw-tree.txt schreiben
    Write-Info $Maintainer.Logger 'Führe tree -a -L 8 aus...'
    $treeOutput = Invoke-TreeCommand $Maintainer
    if ($treeOutput) {
        [void](Update-TreeFile -Maintainer $Maintainer -TreeOutput $treeOutput)
        $state['last_tree_update'] = Format-IsoDateTime (Get-Date)
    }

    # 2. tree.db aktualisieren (intern v2)
    Write-Info $Maintainer.Logger 'Aktualisiere tree.db v2...'
    [void](Update-TreeDatabaseV2 $Maintainer)

    # 3. Änderungen prüfen
    Write-Info $Maintainer.Logger 'Prüfe auf Dokumentations-Änderungen...'
    $changeResult = Get-DocumentationChanges $Maintainer
    $changes = $changeResult.Changes
    $currentHashes = $changeResult.CurrentHashes

    if ($changes.Count -gt 0) {
        Write-Info $Maintainer.Logger "$($changes.Count) Änderungen gefunden:"
        $shownCount = [Math]::Min(10, $changes.Count)
        for ($index = 0; $index -lt $shownCount; $index++) {
            Write-Info $Maintainer.Logger "  - $($changes[$index])"
        }
        if ($changes.Count -gt 10) {
            Write-Info $Maintainer.Logger "  ... und $($changes.Count - 10) weitere"
        }

        # 4. docs.db aktualisieren
        Write-Info $Maintainer.Logger 'Aktualisiere docs.db...'
        if (Update-DocumentationDatabase $Maintainer) {
            $state['last_check'] = Format-IsoDateTime (Get-Date)
            $state['file_hashes'] = $currentHashes
        }
    }
    else {
        Write-Info $Maintainer.Logger 'Keine Dokumentations-Änderungen gefunden'
    }

    # 5. Prüfe ob Backup fällig (stündlich)
    $lastBackup = $state['last_backup']

    if ($lastBackup) {
        $lastBackupTime = [datetime]::Parse(
            [string]$lastBackup,
            [System.Globalization.CultureInfo]::InvariantCulture,
            [System.Globalization.DateTimeStyles]::RoundtripKind
        )
        $doBackup = ((Get-Date) - $lastBackupTime) -ge [timespan]::FromHours(1)
    }
    else {
        $doBackup = $true
    }

    if ($doBackup) {
        Write-Info $Maintainer.Logger 'Erstelle stündliches Backup...'
        [void](New-DatabaseBackup $Maintainer)
        $state['last_backup'] = Format-IsoDateTime (Get-Date)

        # 6. Alte Backups aufräumen (3 Tage Retention)
        Write-Info $Maintainer.Logger 'Räume alte Backups auf (3 Tage Retention)...'
        Remove-OldBackups $Maintainer
    }
    else {
        Write-Info $Maintainer.Logger 'Backup nicht nötig (letztes < 1h)'
    }

    Save-MaintainerState -Maintainer $Maintainer -State $state

    Write-Info $Maintainer.Logger ('=' * 60)
    Write-Info $Maintainer.Logger 'DB MAINTAINER CYCLE END'
    Write-Info $Maintainer.Logger ('=' * 60)
}

function Main {
    $maintainer = New-DatabaseMaintainer

    try {
        Invoke-MaintenanceCycle $maintainer
    }
    catch {
        Write-ErrorLog $maintainer.Logger "CRITICAL ERROR: $($_.Exception.Message)"
        exit 1
    }
}

Main
