#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "7134fa00ac171a85061d2466bf730453d60326887f5f970d4306d7eddee561cd", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "powershell"}
# tree_indexer.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
# auch in: OpenClaw@gateway2:scripts/tree_indexer.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

<#
Tree Indexer - Scannt Verzeichnisbäume und speichert in tree.db
#>

$script:WORKSPACE = '/home/openclaw/.openclaw/workspace'
$script:DB_DIR = Join-Path $script:WORKSPACE 'db'

function Invoke-SqliteCli {
    param(
        [Parameter(Mandatory = $true)]
        [string]$DatabasePath,

        [Parameter(Mandatory = $true)]
        [string]$Query,

        [ValidateSet('json', 'csv')]
        [string]$Mode = 'json'
    )

    $sqliteCommand = Get-Command sqlite3 -ErrorAction SilentlyContinue
    if ($null -eq $sqliteCommand) {
        throw 'Das Programm sqlite3 wurde nicht gefunden.'
    }

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $sqliteCommand.Source
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardInput = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.ArgumentList.Add("-$Mode")
    if ($Mode -eq 'csv') {
        $startInfo.ArgumentList.Add('-header')
    }
    $startInfo.ArgumentList.Add($DatabasePath)

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo

    if (-not $process.Start()) {
        throw 'sqlite3 konnte nicht gestartet werden.'
    }

    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    $process.StandardInput.WriteLine($Query)
    $process.StandardInput.Close()
    $process.WaitForExit()

    $stdout = $stdoutTask.GetAwaiter().GetResult()
    $stderr = $stderrTask.GetAwaiter().GetResult()
    $exitCode = $process.ExitCode
    $process.Dispose()

    if ($exitCode -ne 0) {
        throw "sqlite3 ist mit Fehlercode $exitCode fehlgeschlagen: $stderr"
    }

    return [pscustomobject]@{
        Stdout = $stdout
        Stderr = $stderr
    }
}

function ConvertTo-SqlLiteral {
    param([AllowEmptyString()][string]$Value)

    return "'" + $Value.Replace("'", "''") + "'"
}

function ConvertTo-CsvField {
    param([AllowNull()][object]$Value)

    if ($null -eq $Value) {
        $text = ''
    }
    elseif ($Value -is [bool]) {
        $text = if ($Value) { '1' } else { '0' }
    }
    else {
        $text = [string]$Value
    }

    if ($text.Contains('"') -or $text.Contains(',') -or $text.Contains("`r") -or $text.Contains("`n")) {
        return '"' + $text.Replace('"', '""') + '"'
    }

    return $text
}

class TreeIndexer {
    [string]$db_path

    TreeIndexer() {
        $this.db_path = Join-Path $script:DB_DIR 'tree.db'
    }

    [object] connect() {
        # sqlite3 wird für jeden Aufruf als eigener Prozess verwendet.
        return $this.db_path
    }

    [object] run_tree([string]$root_path, [int]$max_depth) {
        try {
            $treeCommand = Get-Command tree -ErrorAction Stop

            $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
            $startInfo.FileName = $treeCommand.Source
            $startInfo.UseShellExecute = $false
            $startInfo.RedirectStandardOutput = $true
            $startInfo.RedirectStandardError = $true
            $startInfo.ArgumentList.Add('-a')
            $startInfo.ArgumentList.Add('-L')
            $startInfo.ArgumentList.Add([string]$max_depth)
            $startInfo.ArgumentList.Add($root_path)

            $process = [System.Diagnostics.Process]::new()
            $process.StartInfo = $startInfo

            if (-not $process.Start()) {
                throw 'tree konnte nicht gestartet werden.'
            }

            $stdoutTask = $process.StandardOutput.ReadToEndAsync()
            $stderrTask = $process.StandardError.ReadToEndAsync()

            if (-not $process.WaitForExit(30000)) {
                $process.Kill($true)
                $process.WaitForExit()
                throw 'Zeitüberschreitung nach 30 Sekunden.'
            }

            $output = $stdoutTask.GetAwaiter().GetResult()
            $null = $stderrTask.GetAwaiter().GetResult()
            $process.Dispose()

            return $output
        }
        catch {
            Write-Host "❌ Fehler bei tree $root_path`: $($_.Exception.Message)"
            return $null
        }
    }

    [object] parse_tree_output([string]$tree_output, [string]$root_path) {
        $entries = [System.Collections.Generic.List[object]]::new()
        $normalized = $tree_output.Replace("`r`n", "`n").Replace("`r", "`n").Trim()
        $lines = $normalized.Split("`n")
        $pattern = '^[│ ]*[├└]── (.+)$'

        foreach ($line in $lines) {
            $match = [regex]::Match($line, $pattern)
            if (-not $match.Success) {
                continue
            }

            $name = $match.Groups[1].Value.Trim()
            $depth = ($line.Split('│').Length - 1)

            $spaceCount = 0
            $searchFrom = 0
            while ($searchFrom -le $line.Length - 4) {
                $foundAt = $line.IndexOf('    ', $searchFrom, [System.StringComparison]::Ordinal)
                if ($foundAt -lt 0) {
                    break
                }
                $spaceCount++
                $searchFrom = $foundAt + 4
            }
            $depth += $spaceCount

            if ($name.EndsWith('/')) {
                $entryType = 'directory'
                $name = $name.Substring(0, $name.Length - 1)
            }
            elseif ($name.Contains(' -> ')) {
                $entryType = 'symlink'
                $name = $name.Split([string[]]@(' -> '), 2, [System.StringSplitOptions]::None)[0]
            }
            else {
                $entryType = 'file'
            }

            $entries.Add(@{
                name  = $name
                type  = $entryType
                depth = $depth
                line  = $line
            })
        }

        return ,$entries.ToArray()
    }

    [object] save_to_db([string]$root_path, [int]$max_depth, [object[]]$entries) {
        $null = $this.connect()

        $totalFiles = @($entries | Where-Object { $_.type -eq 'file' }).Count
        $totalDirs = @($entries | Where-Object { $_.type -eq 'directory' }).Count
        $totalSymlinks = @($entries | Where-Object { $_.type -eq 'symlink' }).Count

        $rootLiteral = ConvertTo-SqlLiteral $root_path
        $sql = [System.Text.StringBuilder]::new()
        $null = $sql.AppendLine('.bail on')
        $null = $sql.AppendLine('BEGIN;')
        $null = $sql.AppendLine(
            "INSERT INTO tree_scans (root_path, max_depth, total_files, total_dirs, total_symlinks) VALUES ($rootLiteral, $max_depth, $totalFiles, $totalDirs, $totalSymlinks);"
        )
        $null = $sql.AppendLine('SELECT last_insert_rowid() AS scan_id;')

        foreach ($entry in $entries) {
            $nameLiteral = ConvertTo-SqlLiteral ([string]$entry.name)
            $typeLiteral = ConvertTo-SqlLiteral ([string]$entry.type)
            $depth = [int]$entry.depth
            $null = $sql.AppendLine(
                "INSERT INTO tree_entries (root_path, relative_path, name, type, depth, parent_path, size) VALUES ($rootLiteral, $nameLiteral, $nameLiteral, $typeLiteral, $depth, $rootLiteral, 0);"
            )
        }

        $null = $sql.AppendLine('COMMIT;')
        $result = Invoke-SqliteCli -DatabasePath $this.db_path -Query $sql.ToString() -Mode json
        $scanRows = @($result.Stdout | ConvertFrom-Json)
        $scanId = $null
        if ($scanRows.Count -gt 0) {
            $scanId = $scanRows[0].scan_id
        }

        Write-Host "✅ $($entries.Count) Einträge gespeichert für $root_path"
        return $scanId
    }

    [object] index_directory([string]$root_path, [int]$max_depth) {
        Write-Host "`n--- Indexiere: $root_path (Depth: $max_depth) ---"
        $treeOutput = $this.run_tree($root_path, $max_depth)

        if ($treeOutput) {
            $entries = $this.parse_tree_output([string]$treeOutput, $root_path)
            if ($entries.Count -gt 0) {
                return $this.save_to_db($root_path, $max_depth, $entries)
            }
        }

        return $null
    }

    [object] export_csv() {
        $null = $this.connect()
        $query = 'SELECT * FROM tree_entries ORDER BY root_path, depth, name;'
        $result = Invoke-SqliteCli -DatabasePath $this.db_path -Query $query -Mode json
        $rows = @($result.Stdout | ConvertFrom-Json)

        if ($rows.Count -eq 0) {
            Write-Host '⚠️ Keine Tree-Daten vorhanden'
            return $null
        }

        $csvPath = Join-Path $script:WORKSPACE 'export_tree_all.csv'
        $columns = @($rows[0].PSObject.Properties.Name)
        $csvLines = [System.Collections.Generic.List[string]]::new()
        $csvLines.Add(($columns | ForEach-Object { ConvertTo-CsvField $_ }) -join ',')

        foreach ($row in $rows) {
            $values = foreach ($column in $columns) {
                ConvertTo-CsvField $row.$column
            }
            $csvLines.Add(($values -join ','))
        }

        [System.IO.File]::WriteAllText(
            $csvPath,
            (($csvLines -join "`r`n") + "`r`n"),
            [System.Text.UTF8Encoding]::new($false)
        )

        Write-Host "✅ Tree CSV exportiert: $csvPath ($($rows.Count) Einträge)"
        return $csvPath
    }

    [object] export_by_root() {
        $null = $this.connect()
        $rootResult = Invoke-SqliteCli -DatabasePath $this.db_path -Query 'SELECT DISTINCT root_path FROM tree_entries;' -Mode json
        $rootRows = @($rootResult.Stdout | ConvertFrom-Json)

        $exports = [System.Collections.Generic.List[object]]::new()
        foreach ($rootRow in $rootRows) {
            $rootPath = [string]$rootRow.root_path
            $safeName = $rootPath.Replace('/', '_').Replace('.', '')
            $csvPath = Join-Path $script:WORKSPACE "export_tree$safeName.csv"
            $rootLiteral = ConvertTo-SqlLiteral $rootPath
            $query = "SELECT * FROM tree_entries WHERE root_path = $rootLiteral ORDER BY depth, name;"
            $result = Invoke-SqliteCli -DatabasePath $this.db_path -Query $query -Mode json
            $rows = @($result.Stdout | ConvertFrom-Json)

            if ($rows.Count -gt 0) {
                $columns = @($rows[0].PSObject.Properties.Name)
                $csvLines = [System.Collections.Generic.List[string]]::new()
                $csvLines.Add(($columns | ForEach-Object { ConvertTo-CsvField $_ }) -join ',')

                foreach ($row in $rows) {
                    $values = foreach ($column in $columns) {
                        ConvertTo-CsvField $row.$column
                    }
                    $csvLines.Add(($values -join ','))
                }

                [System.IO.File]::WriteAllText(
                    $csvPath,
                    (($csvLines -join "`r`n") + "`r`n"),
                    [System.Text.UTF8Encoding]::new($false)
                )
            }
            else {
                [System.IO.File]::WriteAllText(
                    $csvPath,
                    '',
                    [System.Text.UTF8Encoding]::new($false)
                )
            }

            $exports.Add(@($rootPath, $csvPath, $rows.Count))
            Write-Host "✅ Export $rootPath`: $csvPath ($($rows.Count) Einträge)"
        }

        return ,$exports.ToArray()
    }
}

function main {
    Write-Host ('=' * 60)
    Write-Host 'TREE INDEXER'
    Write-Host ('=' * 60)

    $indexer = [TreeIndexer]::new()

    # 1. /home/openclaw/ mit depth 3
    $null = $indexer.index_directory('/home/openclaw/', 3)

    # 2. Workspace mit depth 6
    $null = $indexer.index_directory('/home/openclaw/.openclaw/workspace/', 6)

    # Exporte erstellen
    Write-Host "`n--- Exporte ---"
    $null = $indexer.export_csv()
    $null = $indexer.export_by_root()

    Write-Host "`n$('=' * 60)"
    Write-Host 'TREE INDEXIERUNG ABGESCHLOSSEN'
    Write-Host ('=' * 60)
}

main
