#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "75ea158804d40bdfb3d08020681e2d4baf23c967ab8d1509c32922bec8dd904a", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "powershell"}
# sync_agent.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

<#
Permanenter ClawHub ↔ Git Sync Agent
Multi-Node fähig, stündliche Ausführung
#>

param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$script:ClawHubDir = "/home/openclaw/.openclaw/workspace/skills"
$script:GitDir = "/home/openclaw/.openclaw/workspace/git/skills"
$script:StateFile = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
$script:BackupRoot = "/home/openclaw/.openclaw/workspace/backups/sync_agent"
$script:PythonModulePath = "/home/openclaw/.openclaw/workspace/scripts"

function Invoke-ExternalProcess {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [string]$WorkingDirectory
    )

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $FilePath
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true

    if ($WorkingDirectory) {
        $startInfo.WorkingDirectory = $WorkingDirectory
    }

    foreach ($argument in $Arguments) {
        [void]$startInfo.ArgumentList.Add($argument)
    }

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo

    if (-not $process.Start()) {
        throw "Could not start process: $FilePath"
    }

    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    $process.WaitForExit()

    [pscustomobject]@{
        ExitCode = $process.ExitCode
        Stdout   = $stdoutTask.GetAwaiter().GetResult()
        Stderr   = $stderrTask.GetAwaiter().GetResult()
    }
}

function Invoke-SyncModuleFunction {
    param(
        [Parameter(Mandatory = $true)][string]$FunctionName,
        [object[]]$Arguments = @(),
        [hashtable]$NamedArguments = @{}
    )

    # Die vorhandenen Sync-Funktionen bleiben über ihr Python-Modul eingebunden.
    $payload = @{
        function = $FunctionName
        args     = @($Arguments)
        kwargs   = $NamedArguments
    } | ConvertTo-Json -Compress -Depth 20

    $pythonCode = @'
import json
import pathlib
import sys

sys.path.append(sys.argv[1])
import sync_clawhub_git as module

payload = json.loads(sys.argv[2])
name = payload["function"]
args = payload.get("args", [])
kwargs = payload.get("kwargs", {})

if name in ("validate_skill", "get_file_hash") and args:
    args[0] = pathlib.Path(args[0])

result = getattr(module, name)(*args, **kwargs)
print(json.dumps({"result": result}, default=str))
'@

    $invocation = Invoke-ExternalProcess -FilePath "python3" -Arguments @(
        "-c",
        $pythonCode,
        $script:PythonModulePath,
        $payload
    )

    if ($invocation.ExitCode -ne 0) {
        throw "Python sync function '$FunctionName' failed: $($invocation.Stderr.Trim())"
    }

    $jsonLine = @($invocation.Stdout -split "\r?\n" | Where-Object { $_.Trim() }) |
        Select-Object -Last 1

    if (-not $jsonLine) {
        throw "Python sync function '$FunctionName' returned no result."
    }

    $response = ConvertFrom-Json -InputObject $jsonLine -AsHashtable
    return $response["result"]
}

function Write-SyncLog {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [string]$Level = "INFO"
    )

    if ($Level -eq "INFO") {
        [void](Invoke-SyncModuleFunction -FunctionName "log" -Arguments @($Message))
    }
    else {
        [void](Invoke-SyncModuleFunction -FunctionName "log" -Arguments @($Message, $Level))
    }
}

function Load-State {
    """Lädt den Sync-State"""
    if (Test-Path -LiteralPath $script:StateFile -PathType Leaf) {
        $content = Get-Content -LiteralPath $script:StateFile -Raw
        return ConvertFrom-Json -InputObject $content -AsHashtable
    }

    return @{
        sync_history = @()
        pending      = @()
    }
}

function Save-State {
    param([Parameter(Mandatory = $true)]$State)

    """Speichert den Sync-State"""
    $parent = Split-Path -Parent $script:StateFile
    [void](New-Item -ItemType Directory -Path $parent -Force)

    $json = ConvertTo-Json -InputObject $State -Depth 100
    [System.IO.File]::WriteAllText(
        $script:StateFile,
        $json,
        [System.Text.UTF8Encoding]::new($false)
    )
}

function Get-AllSkills {
    """Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen."""
    $skills = [System.Collections.Generic.HashSet[string]]::new(
        [System.StringComparer]::Ordinal
    )

    foreach ($directory in @($script:ClawHubDir, $script:GitDir)) {
        foreach ($item in Get-ChildItem -LiteralPath $directory -Directory) {
            if (
                -not $item.Name.StartsWith(".", [System.StringComparison]::Ordinal) -and
                -not $item.Name.StartsWith("_", [System.StringComparison]::Ordinal) -and
                (Test-Path -LiteralPath (Join-Path $item.FullName "SKILL.md") -PathType Leaf)
            ) {
                [void]$skills.Add($item.Name)
            }
        }
    }

    return ,@($skills)
}

function Invoke-GitCommand {
    param(
        [Parameter(Mandatory = $true)][string]$WorkingDirectory,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    [void](Invoke-ExternalProcess -FilePath "git" -Arguments $Arguments -WorkingDirectory $WorkingDirectory)
}

function Initialize-GitRepo {
    param(
        [Parameter(Mandatory = $true)][string]$SkillPath,
        [Parameter(Mandatory = $true)][string]$SkillName
    )

    """Initialisiert Git-Repo wenn nötig"""
    $gitDirectory = Join-Path $SkillPath ".git"
    if (-not (Test-Path -LiteralPath $gitDirectory)) {
        Invoke-GitCommand -WorkingDirectory $SkillPath -Arguments @("init")
        Invoke-GitCommand -WorkingDirectory $SkillPath -Arguments @("add", ".")
        Invoke-GitCommand -WorkingDirectory $SkillPath -Arguments @(
            "commit",
            "-m",
            "Initial commit: $SkillName skill"
        )
        Write-SyncLog "Git initialized for $SkillName"
    }
}

function Backup-SkillDir {
    param(
        [Parameter(Mandatory = $true)][string]$SkillPath,
        [Parameter(Mandatory = $true)][string]$SkillName
    )

    """Erstellt ein zeitgestempeltes tar.gz-Backup eines Skill-Verzeichnisses."""
    if (-not (Test-Path -LiteralPath $SkillPath)) {
        return
    }

    $timestamp = Get-Date -Format "yyyyMMddHHmmss"
    $backupDirectory = Join-Path $script:BackupRoot $timestamp
    [void](New-Item -ItemType Directory -Path $backupDirectory -Force)

    $archiveName = "${SkillName}_${timestamp}.tar.gz"
    $archivePath = Join-Path $backupDirectory $archiveName
    $result = Invoke-ExternalProcess -FilePath "tar" -Arguments @(
        "-czf",
        $archivePath,
        "-C",
        $SkillPath,
        "."
    )

    if ($result.ExitCode -ne 0) {
        throw "Backup failed for ${SkillName}: $($result.Stderr.Trim())"
    }

    Write-SyncLog "Backup created for $SkillName at $archivePath"
}

function Get-Hashes {
    param([Parameter(Mandatory = $true)][string]$SkillDirectory)

    """Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner."""
    $hashes = @{}

    foreach ($file in Get-ChildItem -LiteralPath $SkillDirectory -File -Recurse) {
        if ($file.FullName.IndexOf(".git", [System.StringComparison]::Ordinal) -ge 0) {
            continue
        }

        $relativePath = [System.IO.Path]::GetRelativePath($SkillDirectory, $file.FullName)
        $relativePath = $relativePath.Replace("\", "/")
        $hashes[$relativePath] = Invoke-SyncModuleFunction `
            -FunctionName "get_file_hash" `
            -Arguments @($file.FullName)
    }

    return ,$hashes
}

function Sync-SkillBidirectional {
    param(
        [Parameter(Mandatory = $true)][string]$SkillName,
        [bool]$DryRun = $false
    )

    """Bidirektionale Synchronisation eines Skills"""
    $clawhubPath = Join-Path $script:ClawHubDir $SkillName
    $gitPath = Join-Path $script:GitDir $SkillName
    $clawhubExists = Test-Path -LiteralPath $clawhubPath
    $gitExists = Test-Path -LiteralPath $gitPath

    # Fall 1: Nur in ClawHub → zu Git
    if ($clawhubExists -and -not $gitExists) {
        Write-SyncLog "NEW in ClawHub: ${SkillName} → syncing to Git"
        if (-not $DryRun) {
            Backup-SkillDir -SkillPath $clawhubPath -SkillName "${SkillName}_clawhub"
        }

        if (Invoke-SyncModuleFunction -FunctionName "sync_to_git" `
                -Arguments @($SkillName) `
                -NamedArguments @{ dry_run = $DryRun }) {
            if (-not $DryRun) {
                Initialize-GitRepo -SkillPath $gitPath -SkillName $SkillName
            }
            return "synced_to_git"
        }
    }
    # Fall 2: Nur in Git → zu ClawHub
    elseif ($gitExists -and -not $clawhubExists) {
        Write-SyncLog "NEW in Git: ${SkillName} → syncing to ClawHub"
        if (-not $DryRun) {
            Backup-SkillDir -SkillPath $gitPath -SkillName "${SkillName}_git"
        }

        if (Invoke-SyncModuleFunction -FunctionName "sync_to_clawhub" `
                -Arguments @($SkillName) `
                -NamedArguments @{ dry_run = $DryRun }) {
            return "synced_to_clawhub"
        }
    }
    # Fall 3: In beiden vorhanden → Vergleiche Timestamps
    elseif ($clawhubExists -and $gitExists) {
        # Stelle sicher, dass beide als gültige Skills validiert werden
        if (-not (Invoke-SyncModuleFunction -FunctionName "validate_skill" -Arguments @($clawhubPath))) {
            Write-SyncLog "Validation failed for ClawHub skill: $SkillName" "ERROR"
            return "error"
        }
        if (-not (Invoke-SyncModuleFunction -FunctionName "validate_skill" -Arguments @($gitPath))) {
            Write-SyncLog "Validation failed for Git skill: $SkillName" "ERROR"
            return "error"
        }

        # Berechne Hashes für ClawHub und Git
        $clawhubHashes = Get-Hashes -SkillDirectory $clawhubPath
        $gitHashes = Get-Hashes -SkillDirectory $gitPath

        $hashesEqual = $clawhubHashes.Count -eq $gitHashes.Count
        if ($hashesEqual) {
            foreach ($key in $clawhubHashes.Keys) {
                if (-not $gitHashes.ContainsKey($key) -or $clawhubHashes[$key] -cne $gitHashes[$key]) {
                    $hashesEqual = $false
                    break
                }
            }
        }

        if (-not $hashesEqual) {
            Write-SyncLog "Content difference detected for: $SkillName"

            # Wenn sich die Inhalte unterscheiden, priorisieren wir ClawHub und aktualisieren Git,
            # sofern der ClawHub-Ordner mindestens genauso neu ist wie der Git-Ordner.
            $clawhubTimestamp = (Get-Item -LiteralPath $clawhubPath).LastWriteTime
            $gitTimestamp = (Get-Item -LiteralPath $gitPath).LastWriteTime
            $direction = if ($clawhubTimestamp -ge $gitTimestamp) { "to-git" } else { "to-clawhub" }

            Write-SyncLog "UPDATE: ${SkillName} → syncing $direction"
            if (-not $DryRun) {
                Backup-SkillDir -SkillPath $clawhubPath -SkillName "${SkillName}_clawhub"
                Backup-SkillDir -SkillPath $gitPath -SkillName "${SkillName}_git"
            }

            if ($direction -eq "to-git") {
                $syncResult = Invoke-SyncModuleFunction -FunctionName "sync_to_git" `
                    -Arguments @($SkillName) `
                    -NamedArguments @{ dry_run = $DryRun }
            }
            else {
                $syncResult = Invoke-SyncModuleFunction -FunctionName "sync_to_clawhub" `
                    -Arguments @($SkillName) `
                    -NamedArguments @{ dry_run = $DryRun }
            }

            if ($syncResult) {
                if (-not $DryRun -and $direction -eq "to-git") {
                    Invoke-GitCommand -WorkingDirectory $gitPath -Arguments @("add", ".")
                    $commitTime = Get-Date -Format "yyyy-MM-dd HH:mm"
                    Invoke-GitCommand -WorkingDirectory $gitPath -Arguments @(
                        "commit",
                        "-m",
                        "Sync from ClawHub content diff: $commitTime"
                    )
                }

                if ($direction -eq "to-git") {
                    return "updated_git"
                }
                return "updated_clawhub"
            }
            else {
                Write-SyncLog "Failed to sync $SkillName to Git after content diff" "ERROR"
                return "error"
            }
        }
        else {
            Write-SyncLog "Content is identical for: $SkillName"
            return "no_change"
        }
    }

    return "no_change"
}

function Main {
    """Hauptfunktion des Sync-Agents"""
    Write-SyncLog "=== ClawHub ↔ Git Sync Agent gestartet ==="

    $state = Load-State
    $allSkills = @(Get-AllSkills)
    Write-SyncLog "Gefundene Skills: $($allSkills.Count)"

    $results = @{
        synced_to_git      = [System.Collections.Generic.List[string]]::new()
        synced_to_clawhub  = [System.Collections.Generic.List[string]]::new()
        updated_git        = [System.Collections.Generic.List[string]]::new()
        updated_clawhub    = [System.Collections.Generic.List[string]]::new()
        no_change          = [System.Collections.Generic.List[string]]::new()
        errors             = [System.Collections.Generic.List[string]]::new()
    }

    foreach ($skill in ($allSkills | Sort-Object -CaseSensitive)) {
        try {
            $result = Sync-SkillBidirectional -SkillName $skill -DryRun ([bool]$DryRun)
            $results[$result].Add($skill)
        }
        catch {
            Write-SyncLog "ERROR syncing ${skill}: $($_.Exception.Message)" "ERROR"
            $results["errors"].Add($skill)
        }
    }

    # Zusammenfassung
    Write-SyncLog "`n=== SYNC ZUSAMMENFASSUNG ==="
    Write-SyncLog "Neu in Git: $($results['synced_to_git'].Count) - [$($results['synced_to_git'] -join ', ')]"
    Write-SyncLog "Neu in ClawHub: $($results['synced_to_clawhub'].Count) - [$($results['synced_to_clawhub'] -join ', ')]"
    Write-SyncLog "Git aktualisiert: $($results['updated_git'].Count) - [$($results['updated_git'] -join ', ')]"
    Write-SyncLog "ClawHub aktualisiert: $($results['updated_clawhub'].Count) - [$($results['updated_clawhub'] -join ', ')]"
    Write-SyncLog "Keine Änderung: $($results['no_change'].Count)"
    Write-SyncLog "Fehler: $($results['errors'].Count) - [$($results['errors'] -join ', ')]"

    # Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
    if (-not $DryRun) {
        if (-not $state.Contains("sync_history")) {
            $state["sync_history"] = @()
        }

        $historyEntry = @{
            timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.ffffff")
            results   = $results
        }
        $state["sync_history"] = @($state["sync_history"]) + @($historyEntry)

        # Nur letzte 100 Einträge behalten
        $history = @($state["sync_history"])
        if ($history.Count -gt 100) {
            $state["sync_history"] = @($history | Select-Object -Last 100)
        }

        Save-State -State $state
    }

    Write-SyncLog "=== Sync Agent beendet ===`n"
}

Main
