#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "4ab0334ffe78b77703d26dcef105320dd50cb564bdfd66c084412abc59163694", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "powershell"}
# sync_clawhub_git.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
# auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

<#
Bidirektionale ClawHub ↔ Git Synchronisation
#>

$ErrorActionPreference = 'Stop'

$script:WorkspaceRoot = Split-Path -Parent $PSScriptRoot
$script:ClawHubDir = Join-Path $script:WorkspaceRoot 'skills'
$script:GitDir = Join-Path $script:WorkspaceRoot 'git/skills'
$script:BackupDir = Join-Path $script:WorkspaceRoot 'backups/sync'
$script:LogFile = Join-Path $script:WorkspaceRoot 'logs/sync-agent.log'

$script:IgnoredNames = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
@('.git', '.clawhub', 'node_modules', '__pycache__', '.pytest_cache') | ForEach-Object {
    [void]$script:IgnoredNames.Add($_)
}

$script:ReservedSkillNames = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
@('github-clones', 'skills', 'backups', '.restore', 'git', 'Abstraktionen') | ForEach-Object {
    [void]$script:ReservedSkillNames.Add($_)
}

$script:PreservedTargetNames = $script:IgnoredNames
$script:Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

foreach ($directory in @($script:GitDir, $script:BackupDir, (Split-Path -Parent $script:LogFile))) {
    [void](New-Item -ItemType Directory -Path $directory -Force)
}

function Write-Log {
    param(
        [Parameter(Mandatory)]
        [string]$Message,
        [string]$Level = 'INFO'
    )

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = "[$timestamp] [$Level] $Message"
    Write-Host $entry
    [System.IO.File]::AppendAllText($script:LogFile, $entry + [Environment]::NewLine, $script:Utf8NoBom)
}

function Test-Skill {
    param(
        [Parameter(Mandatory)]
        [string]$SkillDir
    )

    $skillName = Split-Path -Leaf $SkillDir
    if ($script:ReservedSkillNames.Contains($skillName)) {
        Write-Log "$skillName is reserved and must not be synced as a skill" 'ERROR'
        return $false
    }

    if (-not (Test-Path -LiteralPath (Join-Path $SkillDir 'SKILL.md'))) {
        Write-Log "$skillName missing SKILL.md" 'ERROR'
        return $false
    }

    return $true
}

function Test-IgnoredPath {
    param(
        [string[]]$Parts
    )

    foreach ($part in $Parts) {
        if ($script:IgnoredNames.Contains($part) -or [System.IO.Path]::GetExtension($part) -ceq '.pyc') {
            return $true
        }
    }

    return $false
}

function Test-GeneratedDuplicatePath {
    param(
        [Parameter(Mandatory)]
        [string]$RootName,
        [string[]]$Parts
    )

    if ($Parts.Count -eq 0) {
        return $false
    }

    if ([string]::Equals($Parts[0], $RootName, [StringComparison]::Ordinal)) {
        return $true
    }

    for ($index = 1; $index -lt $Parts.Count; $index++) {
        if ([string]::Equals($Parts[$index], $Parts[$index - 1], [StringComparison]::Ordinal)) {
            return $true
        }
    }

    return $false
}

function Visit-SyncDirectory {
    param(
        [Parameter(Mandatory)]
        [string]$CurrentPath,
        [Parameter(Mandatory)]
        [string]$RootName,
        [string[]]$RelativeParts = @()
    )

    $entries = @(Get-ChildItem -LiteralPath $CurrentPath -Force)
    foreach ($entry in $entries) {
        if ($entry.PSIsContainer) {
            continue
        }

        $parts = @($RelativeParts) + @($entry.Name)
        if ($script:IgnoredNames.Contains($entry.Name) -or [System.IO.Path]::GetExtension($entry.Name) -ceq '.pyc') {
            continue
        }

        if (Test-IgnoredPath -Parts $parts) {
            continue
        }

        if (Test-GeneratedDuplicatePath -RootName $RootName -Parts $parts) {
            continue
        }

        if ([string]::Equals($entry.Name, 'SKILL.md', [StringComparison]::Ordinal) -and $parts.Count -ne 1) {
            continue
        }

        if (-not $entry.PSIsContainer) {
            $relativePath = [string]::Join([System.IO.Path]::DirectorySeparatorChar, $parts)
            [PSCustomObject]@{
                FullPath     = $entry.FullName
                RelativePath = $relativePath
            }
        }
    }

    foreach ($entry in $entries) {
        if (-not $entry.PSIsContainer) {
            continue
        }

        if ($script:IgnoredNames.Contains($entry.Name) -or $entry.Name.StartsWith('__pycache__', [StringComparison]::Ordinal)) {
            continue
        }

        if (($entry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            continue
        }

        $parts = @($RelativeParts) + @($entry.Name)
        if (Test-GeneratedDuplicatePath -RootName $RootName -Parts $parts) {
            continue
        }

        Visit-SyncDirectory -CurrentPath $entry.FullName -RootName $RootName -RelativeParts $parts
    }
}

function Get-SyncFiles {
    param(
        [Parameter(Mandatory)]
        [string]$Root
    )

    $rootInfo = Get-Item -LiteralPath $Root
    Visit-SyncDirectory -CurrentPath $rootInfo.FullName -RootName $rootInfo.Name -RelativeParts @()
}

function Reset-SyncTarget {
    param(
        [Parameter(Mandatory)]
        [string]$Target
    )

    [void](New-Item -ItemType Directory -Path $Target -Force)

    foreach ($child in @(Get-ChildItem -LiteralPath $Target -Force)) {
        if ($script:PreservedTargetNames.Contains($child.Name)) {
            continue
        }

        if ($child.PSIsContainer -and (($child.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0)) {
            Remove-Item -LiteralPath $child.FullName -Recurse -Force
        }
        else {
            Remove-Item -LiteralPath $child.FullName -Force
        }
    }
}

function Copy-SyncFiles {
    param(
        [Parameter(Mandatory)]
        [string]$Source,
        [Parameter(Mandatory)]
        [string]$Target
    )

    Reset-SyncTarget -Target $Target

    foreach ($file in @(Get-SyncFiles -Root $Source)) {
        $destination = Join-Path $Target $file.RelativePath
        $destinationDirectory = Split-Path -Parent $destination
        [void](New-Item -ItemType Directory -Path $destinationDirectory -Force)
        Copy-Item -LiteralPath $file.FullPath -Destination $destination -Force
        [System.IO.File]::SetLastWriteTimeUtc(
            $destination,
            [System.IO.File]::GetLastWriteTimeUtc($file.FullPath)
        )
    }
}

function Copy-BackupTree {
    param(
        [Parameter(Mandatory)]
        [string]$Source,
        [Parameter(Mandatory)]
        [string]$Destination
    )

    [void](New-Item -ItemType Directory -Path $Destination -Force)

    foreach ($entry in @(Get-ChildItem -LiteralPath $Source -Force)) {
        if ($script:IgnoredNames.Contains($entry.Name) -or [System.IO.Path]::GetExtension($entry.Name) -ceq '.pyc') {
            continue
        }

        $targetPath = Join-Path $Destination $entry.Name
        if ($entry.PSIsContainer -and (($entry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0)) {
            Copy-BackupTree -Source $entry.FullName -Destination $targetPath
        }
        else {
            Copy-Item -LiteralPath $entry.FullName -Destination $targetPath -Force
            if (-not $entry.PSIsContainer) {
                [System.IO.File]::SetLastWriteTimeUtc(
                    $targetPath,
                    [System.IO.File]::GetLastWriteTimeUtc($entry.FullName)
                )
            }
        }
    }
}

function New-SkillBackup {
    param(
        [Parameter(Mandatory)]
        [string]$Source,
        [Parameter(Mandatory)]
        [string]$SkillName
    )

    $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $backupPath = Join-Path $script:BackupDir "${SkillName}_${timestamp}"

    if (Test-Path -LiteralPath $backupPath) {
        try {
            Remove-Item -LiteralPath $backupPath -Recurse -Force
            Write-Log "Removed existing backup: $backupPath"
        }
        catch {
            Write-Log "Failed to remove existing backup $backupPath`: $($_.Exception.Message)" 'ERROR'
            return $false
        }
    }

    try {
        Copy-BackupTree -Source $Source -Destination $backupPath
        Write-Log "Backup created: $backupPath"
        return $true
    }
    catch {
        Write-Log "Backup failed: $($_.Exception.Message)" 'ERROR'
        return $false
    }
}

function Get-FileHash {
    param(
        [Parameter(Mandatory)]
        [string]$FilePath
    )

    if (-not (Test-Path -LiteralPath $FilePath -PathType Leaf)) {
        return ''
    }

    $stream = $null
    $hasher = $null
    try {
        $hasher = [System.Security.Cryptography.SHA256]::Create()
        $stream = [System.IO.File]::OpenRead($FilePath)
        $bytes = $hasher.ComputeHash($stream)
        return [Convert]::ToHexString($bytes).ToLowerInvariant()
    }
    catch {
        Write-Log "Failed to hash ${FilePath}: $($_.Exception.Message)" 'ERROR'
        return ''
    }
    finally {
        if ($null -ne $stream) {
            $stream.Dispose()
        }
        if ($null -ne $hasher) {
            $hasher.Dispose()
        }
    }
}

function Invoke-SkillSync {
    param(
        [Parameter(Mandatory)]
        [string]$SkillName,
        [Parameter(Mandatory)]
        [ValidateSet('to-git', 'to-clawhub')]
        [string]$Direction,
        [bool]$DryRun = $true
    )

    if ($Direction -ceq 'to-git') {
        $source = Join-Path $script:ClawHubDir $SkillName
        $target = Join-Path $script:GitDir $SkillName
    }
    else {
        $source = Join-Path $script:GitDir $SkillName
        $target = Join-Path $script:ClawHubDir $SkillName
    }

    if (-not (Test-Skill -SkillDir $source)) {
        return $false
    }

    if (-not $DryRun -and (Test-Path -LiteralPath $target)) {
        [void](New-SkillBackup -Source $target -SkillName $SkillName)
    }

    $changes = [System.Collections.Generic.List[string]]::new()
    foreach ($file in @(Get-SyncFiles -Root $source)) {
        $targetFile = Join-Path $target $file.RelativePath
        if (-not (Test-Path -LiteralPath $targetFile)) {
            $changes.Add("ADD $($file.RelativePath)")
        }
        elseif ((Get-FileHash -FilePath $file.FullPath) -cne (Get-FileHash -FilePath $targetFile)) {
            $changes.Add("UPDATE $($file.RelativePath)")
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
    Copy-SyncFiles -Source $source -Target $target
    Write-Log "SYNC: $SkillName - Complete"
    return $true
}

function Write-Usage {
    [Console]::Out.WriteLine('usage: sync_clawhub_git.ps1 --skill SKILL --direction {to-git,to-clawhub} [--dry-run] [--force]')
}

function Main {
    $skillName = $null
    $direction = $null
    $dryRun = $false
    $showHelp = $false
    $arguments = @($script:CliArgs)

    for ($index = 0; $index -lt $arguments.Count; $index++) {
        $argument = [string]$arguments[$index]

        if ($argument -ceq '--help' -or $argument -ceq '-h') {
            $showHelp = $true
            continue
        }
        elseif ($argument -ceq '--dry-run') {
            $dryRun = $true
            continue
        }
        elseif ($argument -ceq '--force') {
            continue
        }
        elseif ($argument.StartsWith('--skill=', [StringComparison]::Ordinal)) {
            $skillName = $argument.Substring('--skill='.Length)
            continue
        }
        elseif ($argument.StartsWith('--direction=', [StringComparison]::Ordinal)) {
            $direction = $argument.Substring('--direction='.Length)
            continue
        }
        elseif ($argument -ceq '--skill' -or $argument -ceq '--direction') {
            if ($index + 1 -ge $arguments.Count) {
                [Console]::Error.WriteLine("argument $argument`: expected one argument")
                Write-Usage
                exit 2
            }

            $index++
            if ($argument -ceq '--skill') {
                $skillName = [string]$arguments[$index]
            }
            else {
                $direction = [string]$arguments[$index]
            }
            continue
        }
        else {
            [Console]::Error.WriteLine("unrecognized arguments: $argument")
            Write-Usage
            exit 2
        }
    }

    if ($showHelp) {
        Write-Usage
        [Console]::Out.WriteLine()
        [Console]::Out.WriteLine('Bidirektionaler Sync ClawHub ↔ Git')
        exit 0
    }

    if ($null -eq $skillName) {
        [Console]::Error.WriteLine('the following arguments are required: --skill')
        Write-Usage
        exit 2
    }

    if ($null -eq $direction) {
        [Console]::Error.WriteLine('the following arguments are required: --direction')
        Write-Usage
        exit 2
    }

    if ($direction -cnotin @('to-git', 'to-clawhub')) {
        [Console]::Error.WriteLine("argument --direction: invalid choice: '$direction' (choose from 'to-git', 'to-clawhub')")
        Write-Usage
        exit 2
    }

    Write-Log "Starting sync: $skillName ($direction)"
    $success = Invoke-SkillSync -SkillName $skillName -Direction $direction -DryRun $dryRun

    if (-not $success) {
        Write-Log 'Sync failed' 'ERROR'
        exit 1
    }

    Write-Log 'Sync completed'
}

$script:CliArgs = @($args)
Main
