#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "182f80e50598ad0105462a1595913d94912ff9e03f6362d9598eefd42c6a60e0", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "powershell"}
# sync_bulk.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$script:ClawHubDir = '/home/openclaw/.openclaw/workspace/skills'
$script:GitDir = '/home/openclaw/.openclaw/workspace/git/skills'
$script:ScriptsDir = '/home/openclaw/.openclaw/workspace/scripts'

$dependencyScript = Join-Path $script:ScriptsDir 'sync_clawhub_git.ps1'
$dependencyModule = Join-Path $script:ScriptsDir 'sync_clawhub_git.psm1'

if (Test-Path -LiteralPath $dependencyScript -PathType Leaf) {
    . $dependencyScript
}
elseif (Test-Path -LiteralPath $dependencyModule -PathType Leaf) {
    Import-Module -Name $dependencyModule -Force
}
else {
    throw "Could not find sync_clawhub_git.ps1 or sync_clawhub_git.psm1 in $script:ScriptsDir"
}

foreach ($functionName in @('sync_to_git', 'sync_to_clawhub', 'log', 'validate_skill')) {
    if (-not (Get-Command -Name $functionName -CommandType Function -ErrorAction SilentlyContinue)) {
        throw "Required function '$functionName' was not defined by the sync_clawhub_git script."
    }
}

function Get-LatestFileMtime {
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [switch] $ExcludeGitPaths
    )

    $files = @(Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction Stop |
        Where-Object {
            -not $ExcludeGitPaths -or $_.FullName -notlike '*\.git*'
        })

    if ($files.Count -eq 0) {
        throw "max() arg is an empty sequence"
    }

    $latest = [double]::NegativeInfinity
    foreach ($file in $files) {
        $mtime = [DateTimeOffset]::new($file.LastWriteTimeUtc).ToUnixTimeMilliseconds() / 1000.0
        if ($mtime -gt $latest) {
            $latest = $mtime
        }
    }

    return $latest
}

function Sync-All-Skills {
    param(
        [bool] $DryRun = $true
    )

    # Alle Skills finden
    $allSkills = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)

    if (Test-Path -LiteralPath $script:ClawHubDir -PathType Container) {
        foreach ($directory in Get-ChildItem -LiteralPath $script:ClawHubDir -Directory -Force) {
            if (-not $directory.Name.StartsWith('.')) {
                [void] $allSkills.Add($directory.Name)
            }
        }
    }

    if (Test-Path -LiteralPath $script:GitDir -PathType Container) {
        foreach ($directory in Get-ChildItem -LiteralPath $script:GitDir -Directory -Force) {
            if (-not $directory.Name.StartsWith('.')) {
                [void] $allSkills.Add($directory.Name)
            }
        }
    }

    log "Bulk Sync: $($allSkills.Count) Skills gefunden"

    $results = @{
        synced  = [System.Collections.Generic.List[string]]::new()
        skipped = [System.Collections.Generic.List[string]]::new()
        failed  = [System.Collections.Generic.List[string]]::new()
    }

    $sortedSkills = [System.Collections.Generic.List[string]]::new()
    foreach ($skillName in $allSkills) {
        $sortedSkills.Add($skillName)
    }
    $sortedSkills.Sort([System.StringComparer]::Ordinal)

    foreach ($skill in $sortedSkills) {
        $clawhubPath = Join-Path $script:ClawHubDir $skill
        $gitPath = Join-Path $script:GitDir $skill

        try {
            $clawhubExists = Test-Path -LiteralPath $clawhubPath
            $gitExists = Test-Path -LiteralPath $gitPath

            # Nur in ClawHub → zu Git
            if ($clawhubExists -and -not $gitExists) {
                if (validate_skill $clawhubPath) {
                    log "Syncing $skill to Git..."
                    if (sync_to_git $skill $DryRun) {
                        $results.synced.Add("$skill → Git")
                    }
                    else {
                        $results.failed.Add($skill)
                    }
                }
                else {
                    $results.skipped.Add("$skill (validation failed)")
                }
            }

            # Nur in Git → zu ClawHub
            elseif ($gitExists -and -not $clawhubExists) {
                if (validate_skill $gitPath) {
                    log "Syncing $skill to ClawHub..."
                    if (sync_to_clawhub $skill $DryRun) {
                        $results.synced.Add("$skill → ClawHub")
                    }
                    else {
                        $results.failed.Add($skill)
                    }
                }
                else {
                    $results.skipped.Add("$skill (validation failed)")
                }
            }

            # In beiden - prüfe ob Update nötig
            elseif ($clawhubExists -and $gitExists) {
                # Vereinfachte Prüfung
                $clawhubMtime = Get-LatestFileMtime -Path $clawhubPath
                $gitMtime = Get-LatestFileMtime -Path $gitPath -ExcludeGitPaths

                if ([Math]::Abs($clawhubMtime - $gitMtime) -gt 60) {
                    if ($clawhubMtime -gt $gitMtime) {
                        log "Updating $skill in Git..."
                        if (sync_to_git $skill $DryRun) {
                            $results.synced.Add("$skill → Git (update)")
                        }
                        else {
                            $results.failed.Add($skill)
                        }
                    }
                    else {
                        log "Updating $skill in ClawHub..."
                        if (sync_to_clawhub $skill $DryRun) {
                            $results.synced.Add("$skill → ClawHub (update)")
                        }
                        else {
                            $results.failed.Add($skill)
                        }
                    }
                }
                else {
                    $results.skipped.Add("$skill (already synced)")
                }
            }
        }
        catch {
            log "Error processing ${skill}: $($_.Exception.Message)" 'ERROR'
            $results.failed.Add($skill)
        }
    }

    # Zusammenfassung
    Write-Host ''
    Write-Host ('=' * 60)
    $runMode = if ($DryRun) { 'DRY-RUN' } else { 'EXECUTED' }
    Write-Host "Bulk Sync $runMode - Zusammenfassung"
    Write-Host ('=' * 60)
    Write-Host "✅ Synchronisiert: $($results.synced.Count)"
    foreach ($item in $results.synced) {
        Write-Host "   - $item"
    }
    Write-Host ''
    Write-Host "⏭️  Übersprungen: $($results.skipped.Count)"
    if ($results.skipped.Count -le 10) {
        foreach ($item in $results.skipped) {
            Write-Host "   - $item"
        }
    }
    else {
        Write-Host "   - $($results.skipped.Count) Skills (bereits synchron oder Validierung fehlgeschlagen)"
    }
    Write-Host ''
    Write-Host "❌ Fehlgeschlagen: $($results.failed.Count)"
    foreach ($item in $results.failed) {
        Write-Host "   - $item"
    }
    Write-Host ('=' * 60)
}

function Main {
    $dryRun = $false
    $execute = $false

    foreach ($argument in $args) {
        switch -Exact ($argument) {
            '--dry-run' { $dryRun = $true }
            '--execute' { $execute = $true }
            '-h' {
                Write-Host 'usage: sync_bulk.ps1 [--dry-run] [--execute]'
                Write-Host 'Bulk Sync für alle Skills'
                Write-Host '  --dry-run  Nur Änderungen anzeigen'
                Write-Host '  --execute  Sync ausführen'
                exit 0
            }
            '--help' {
                Write-Host 'usage: sync_bulk.ps1 [--dry-run] [--execute]'
                Write-Host 'Bulk Sync für alle Skills'
                Write-Host '  --dry-run  Nur Änderungen anzeigen'
                Write-Host '  --execute  Sync ausführen'
                exit 0
            }
            default {
                [Console]::Error.WriteLine('usage: sync_bulk.ps1 [--dry-run] [--execute]')
                [Console]::Error.WriteLine("sync_bulk.ps1: error: unrecognized arguments: $argument")
                exit 2
            }
        }
    }

    if (-not $dryRun -and -not $execute) {
        Write-Host 'Bitte --dry-run oder --execute angeben'
        exit 1
    }

    Sync-All-Skills -DryRun $dryRun
}

if ($MyInvocation.InvocationName -ne '.') {
    Main
}
