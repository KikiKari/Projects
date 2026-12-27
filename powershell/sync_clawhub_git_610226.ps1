#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "279ac6a0937b20415a0f77475bd428234e67875b95f83f70a27a8f65db23ee5e", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "powershell"}
# sync_clawhub_git.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills'
$GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills'
$BACKUP_DIR = '/home/openclaw/.openclaw/workspace/backups/sync'
$LOG_FILE = '/home/openclaw/.openclaw/workspace/logs/sync-agent.log'

[void][System.IO.Directory]::CreateDirectory($GIT_DIR)
[void][System.IO.Directory]::CreateDirectory($BACKUP_DIR)
[void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($LOG_FILE))

function Write-Log {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [string]$Level = 'INFO'
    )

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = "[$timestamp] [$Level] $Message"
    [Console]::Out.WriteLine($entry)
    [System.IO.File]::AppendAllText(
        $LOG_FILE,
        $entry + [System.Environment]::NewLine,
        [System.Text.UTF8Encoding]::new($false)
    )
}

function Test-Skill {
    param([Parameter(Mandatory = $true)][string]$SkillDirectory)

    if (-not (Test-Path -LiteralPath (Join-Path $SkillDirectory 'SKILL.md'))) {
        $skillName = [System.IO.Path]::GetFileName($SkillDirectory)
        Write-Log "Validation failed: $skillName missing SKILL.md" 'ERROR'
        return $false
    }

    return $true
}

function Copy-DirectoryContents {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination,
        [bool]$IgnoreGit = $false
    )

    [void][System.IO.Directory]::CreateDirectory($Destination)

    foreach ($item in @(Get-ChildItem -LiteralPath $Source -Force)) {
        if ($IgnoreGit -and $item.Name -eq '.git') {
            continue
        }

        $destinationPath = Join-Path $Destination $item.Name
        if ($item.PSIsContainer) {
            Copy-DirectoryContents -Source $item.FullName -Destination $destinationPath -IgnoreGit $IgnoreGit
        }
        else {
            Copy-Item -LiteralPath $item.FullName -Destination $destinationPath -Force
        }
    }
}

function New-SkillBackup {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$SkillName
    )

    $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $backupPath = Join-Path $BACKUP_DIR "${SkillName}_${timestamp}"

    if (Test-Path -LiteralPath $backupPath) {
        try {
            Remove-Item -LiteralPath $backupPath -Recurse -Force
            Write-Log "Removed existing backup: $backupPath"
        }
        catch {
            Write-Log "Failed to remove existing backup $backupPath`: $_" 'ERROR'
            return $false
        }
    }

    try {
        Copy-DirectoryContents -Source $Source -Destination $backupPath
        Write-Log "Backup created: $backupPath"
        return $true
    }
    catch {
        Write-Log "Backup failed: $_" 'ERROR'
        return $false
    }
}

function Get-FileSha256 {
    param([Parameter(Mandatory = $true)][string]$FilePath)

    return (Get-FileHash -LiteralPath $FilePath -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Sync-Skill {
    param(
        [Parameter(Mandatory = $true)][string]$SkillName,
        [Parameter(Mandatory = $true)][string]$SourceRoot,
        [Parameter(Mandatory = $true)][string]$TargetRoot,
        [bool]$DryRun = $true
    )

    $source = Join-Path $SourceRoot $SkillName
    $target = Join-Path $TargetRoot $SkillName

    if (-not (Test-Skill $source)) {
        return $false
    }

    if (-not $DryRun -and (Test-Path -LiteralPath $target)) {
        [void](New-SkillBackup -Source $target -SkillName $SkillName)
    }

    $changes = [System.Collections.Generic.List[string]]::new()

    foreach ($file in @(Get-ChildItem -LiteralPath $source -File -Recurse -Force)) {
        $relativeDirectory = [System.IO.Path]::GetRelativePath($source, $file.DirectoryName)
        $targetFile = Join-Path (Join-Path $target $relativeDirectory) $file.Name
        $displayPath = "$relativeDirectory/$($file.Name)"

        if (-not (Test-Path -LiteralPath $targetFile)) {
            [void]$changes.Add("ADD $displayPath")
        }
        elseif ((Get-FileSha256 $file.FullName) -ne (Get-FileSha256 $targetFile)) {
            [void]$changes.Add("UPDATE $displayPath")
        }
    }

    if ($DryRun) {
        Write-Log "DRY-RUN: $SkillName - $($changes.Count) changes"
        foreach ($change in $changes) {
            Write-Log "  $change"
        }
        return $true
    }

    Write-Log "SYNC: $SkillName - Applying $($changes.Count) changes"
    Copy-DirectoryContents -Source $source -Destination $target -IgnoreGit $true
    Write-Log "SYNC: $SkillName - Complete"
    return $true
}

function Show-Usage {
    [Console]::Out.WriteLine('usage: sync_clawhub_git.ps1 --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]')
}

$skill = $null
$direction = $null
$dryRun = $false
$force = $false
$parseError = $null
$rawArgs = @($args)

for ($i = 0; $i -lt $rawArgs.Count; $i++) {
    $argument = [string]$rawArgs[$i]

    if ($argument -eq '-h' -or $argument -eq '--help') {
        Show-Usage
        [Console]::Out.WriteLine('Bidirektionaler Sync ClawHub ↔ Git')
        exit 0
    }

    $option = $argument
    $inlineValue = $null
    $equalsIndex = $argument.IndexOf('=')
    if ($equalsIndex -ge 0) {
        $option = $argument.Substring(0, $equalsIndex)
        $inlineValue = $argument.Substring($equalsIndex + 1)
    }

    switch ($option) {
        '--skill' {
            if ($null -ne $inlineValue) {
                $skill = $inlineValue
            }
            elseif ($i + 1 -lt $rawArgs.Count) {
                $i++
                $skill = [string]$rawArgs[$i]
            }
            else {
                $parseError = "argument --skill: expected one argument"
            }
        }
        '--direction' {
            if ($null -ne $inlineValue) {
                $direction = $inlineValue
            }
            elseif ($i + 1 -lt $rawArgs.Count) {
                $i++
                $direction = [string]$rawArgs[$i]
            }
            else {
                $parseError = "argument --direction: expected one argument"
            }
        }
        '--dry-run' {
            if ($null -ne $inlineValue) {
                $parseError = "argument --dry-run: does not take a value"
            }
            else {
                $dryRun = $true
            }
        }
        '--force' {
            if ($null -ne $inlineValue) {
                $parseError = "argument --force: does not take a value"
            }
            else {
                $force = $true
            }
        }
        default {
            $parseError = "unrecognized arguments: $argument"
        }
    }

    if ($null -ne $parseError) {
        break
    }
}

if ($null -eq $parseError -and [string]::IsNullOrEmpty($skill)) {
    $parseError = 'the following arguments are required: --skill'
}
if ($null -eq $parseError -and [string]::IsNullOrEmpty($direction)) {
    $parseError = 'the following arguments are required: --direction'
}
if ($null -eq $parseError -and $direction -notin @('to-git', 'to-clawhub')) {
    $parseError = "argument --direction: invalid choice: '$direction' (choose from 'to-git', 'to-clawhub')"
}

if ($null -ne $parseError) {
    [Console]::Error.WriteLine("sync_clawhub_git.ps1: error: $parseError")
    Show-Usage
    exit 2
}

Write-Log "Starting sync: $skill ($direction)"

if ($direction -eq 'to-git') {
    $success = Sync-Skill -SkillName $skill -SourceRoot $CLAWHUB_DIR -TargetRoot $GIT_DIR -DryRun $dryRun
}
else {
    $success = Sync-Skill -SkillName $skill -SourceRoot $GIT_DIR -TargetRoot $CLAWHUB_DIR -DryRun $dryRun
}

if (-not $success) {
    Write-Log 'Sync failed' 'ERROR'
    exit 1
}

Write-Log 'Sync completed'
