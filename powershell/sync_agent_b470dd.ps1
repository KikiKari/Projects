#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "c3eeb5934f987cc584f4c2eb7712e092446c017cee40b1353383dc8a94072728", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "powershell"}
# sync_agent.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

<#
Permanenter ClawHub ↔ Git Sync Agent
Multi-Node fähig, stündliche Ausführung
#>

$script:ClawHubDir = '/home/openclaw/.openclaw/workspace/skills'
$script:GitDir = '/home/openclaw/.openclaw/workspace/git/skills'
$script:StateFile = '/home/openclaw/.openclaw/workspace/db/sync_state.json'

$syncScript = Join-Path $PSScriptRoot 'sync_clawhub_git.ps1'
if (-not (Test-Path -LiteralPath $syncScript -PathType Leaf)) {
    $syncScript = '/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.ps1'
}
if (-not (Test-Path -LiteralPath $syncScript -PathType Leaf)) {
    throw "Sync-Funktionen nicht gefunden: $syncScript"
}
. $syncScript

function Load-State {
    # Lädt den Sync-State
    if (Test-Path -LiteralPath $script:StateFile -PathType Leaf) {
        return Get-Content -LiteralPath $script:StateFile -Raw | ConvertFrom-Json -AsHashtable
    }

    return @{
        sync_history = @()
        pending      = @()
    }
}

function Save-State {
    param(
        [Parameter(Mandatory)]
        $State
    )

    # Erstellt das übergeordnete Verzeichnis, falls es noch nicht existiert.
    $parent = Split-Path -Parent $script:StateFile
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    $State | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $script:StateFile -Encoding utf8
}

function Get-All-Skills {
    # Findet alle Skills in beiden Verzeichnissen
    $skills = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)

    foreach ($directory in @($script:ClawHubDir, $script:GitDir)) {
        foreach ($item in Get-ChildItem -LiteralPath $directory -Directory -Force -ErrorAction Stop) {
            if (
                -not $item.Name.StartsWith('.') -and
                $item.Name -notin $RESERVED_SKILL_NAMES -and
                (Test-Path -LiteralPath (Join-Path $item.FullName 'SKILL.md') -PathType Leaf)
            ) {
                [void]$skills.Add($item.Name)
            }
        }
    }

    return @($skills)
}

function Initialize-GitRepo {
    param(
        [Parameter(Mandatory)]
        [string]$SkillPath,

        [Parameter(Mandatory)]
        [string]$SkillName
    )

    # Initialisiert das Git-Repository, falls nötig.
    $gitDir = Join-Path $SkillPath '.git'
    if (-not (Test-Path -LiteralPath $gitDir)) {
        Set-Location -LiteralPath $SkillPath
        & git init 2>&1 | Out-Null
        & git add . 2>&1 | Out-Null
        & git commit -m "Initial commit: $SkillName skill" 2>&1 | Out-Null
        log "Git initialized for $SkillName"
    }
}

function Get-SyncEntryParts {
    param(
        [Parameter(Mandatory)]
        $Entry
    )

    if ($Entry -is [System.Array] -or $Entry -is [System.Collections.IList]) {
        return @($Entry[0], $Entry[1])
    }

    $filePathProperty = $Entry.PSObject.Properties['FilePath']
    if (-not $filePathProperty) {
        $filePathProperty = $Entry.PSObject.Properties['Path']
    }

    $relativePathProperty = $Entry.PSObject.Properties['RelativePath']
    if (-not $relativePathProperty) {
        $relativePathProperty = $Entry.PSObject.Properties['RelPath']
    }

    if (-not $filePathProperty -or -not $relativePathProperty) {
        throw 'iter_sync_files muss Datei- und relativen Pfad zurückgeben.'
    }

    return @($filePathProperty.Value, $relativePathProperty.Value)
}

function Get-Hashes {
    param(
        [Parameter(Mandatory)]
        [string]$SkillDir
    )

    # Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner.
    $hashes = @{}
    foreach ($entry in iter_sync_files $SkillDir) {
        $parts = Get-SyncEntryParts $entry
        $hashes[[string]$parts[1]] = get_file_hash $parts[0]
    }

    return $hashes
}

function Preview-Changes {
    param(
        [Parameter(Mandatory)]
        [string]$SourceDir,

        [Parameter(Mandatory)]
        [string]$TargetDir
    )

    # Berechnet Sync-Änderungen in einer Richtung, ohne zu schreiben.
    $changes = [System.Collections.Generic.List[string]]::new()
    foreach ($entry in iter_sync_files $SourceDir) {
        $parts = Get-SyncEntryParts $entry
        $sourceFile = [string]$parts[0]
        $relativePath = [string]$parts[1]
        $targetFile = Join-Path $TargetDir $relativePath

        if (-not (Test-Path -LiteralPath $targetFile -PathType Leaf)) {
            $changes.Add("ADD $relativePath")
        }
        elseif ((get_file_hash $sourceFile) -ne (get_file_hash $targetFile)) {
            $changes.Add("UPDATE $relativePath")
        }
    }

    return ,$changes.ToArray()
}

function Get-NewestMtime {
    param(
        [Parameter(Mandatory)]
        [string]$SkillDir
    )

    # Ermittelt die neueste mtime über alle relevanten Dateien.
    $newest = 0.0
    foreach ($entry in iter_sync_files $SkillDir) {
        $parts = Get-SyncEntryParts $entry
        $file = Get-Item -LiteralPath ([string]$parts[0]) -ErrorAction Stop
        $mtime = ($file.LastWriteTimeUtc - [datetime]::UnixEpoch).TotalSeconds
        if ($mtime -gt $newest) {
            $newest = $mtime
        }
    }

    return $newest
}

function Sync-SkillBidirectional {
    param(
        [Parameter(Mandatory)]
        [string]$SkillName
    )

    # Bidirektionale Synchronisation eines Skills
    $clawhubPath = Join-Path $script:ClawHubDir $SkillName
    $gitPath = Join-Path $script:GitDir $SkillName

    # Fall 1: Nur in ClawHub → zu Git
    if ((Test-Path -LiteralPath $clawhubPath) -and -not (Test-Path -LiteralPath $gitPath)) {
        log "NEW in ClawHub: $SkillName → syncing to Git"
        if (sync_to_git $SkillName $false) {
            Initialize-GitRepo $gitPath $SkillName
            return 'synced_to_git'
        }
    }
    # Fall 2: Nur in Git → zu ClawHub
    elseif ((Test-Path -LiteralPath $gitPath) -and -not (Test-Path -LiteralPath $clawhubPath)) {
        log "NEW in Git: $SkillName → syncing to ClawHub"
        if (sync_to_clawhub $SkillName $false) {
            return 'synced_to_clawhub'
        }
    }
    # Fall 3: In beiden vorhanden
    elseif ((Test-Path -LiteralPath $clawhubPath) -and (Test-Path -LiteralPath $gitPath)) {
        if (-not (validate_skill $clawhubPath)) {
            log "Validation failed for ClawHub skill: $SkillName" 'ERROR'
            return 'error'
        }
        if (-not (validate_skill $gitPath)) {
            log "Validation failed for Git skill: $SkillName" 'ERROR'
            return 'error'
        }

        $clawhubChanges = @(Preview-Changes $clawhubPath $gitPath)
        $gitChanges = @(Preview-Changes $gitPath $clawhubPath)

        if ($clawhubChanges.Count -eq 0 -and $gitChanges.Count -eq 0) {
            log "Content is identical for: $SkillName"
            return 'no_change'
        }

        if ($clawhubChanges.Count -gt 0 -and $gitChanges.Count -eq 0) {
            log "Content difference detected for: $SkillName"
            log "UPDATE: $SkillName ClawHub content is newer or different → syncing to Git"
            if (sync_to_git $SkillName $false) {
                Set-Location -LiteralPath $gitPath
                & git add . 2>&1 | Out-Null
                $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm'
                & git commit -m "Sync from ClawHub content diff: $timestamp" 2>&1 | Out-Null
                return 'updated_git'
            }
            log "Failed to sync $SkillName to Git after content diff" 'ERROR'
            return 'error'
        }

        if ($gitChanges.Count -gt 0 -and $clawhubChanges.Count -eq 0) {
            log "Content difference detected for: $SkillName"
            log "UPDATE: $SkillName Git content is newer or different → syncing to ClawHub"
            if (sync_to_clawhub $SkillName $false) {
                return 'updated_clawhub'
            }
            log "Failed to sync $SkillName to ClawHub after content diff" 'ERROR'
            return 'error'
        }

        log "Content difference detected for: $SkillName"
        if ((Get-NewestMtime $clawhubPath) -ge (Get-NewestMtime $gitPath)) {
            log "UPDATE: $SkillName ClawHub content is newer or different → syncing to Git"
            if (sync_to_git $SkillName $false) {
                Set-Location -LiteralPath $gitPath
                & git add . 2>&1 | Out-Null
                $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm'
                & git commit -m "Sync from ClawHub content diff: $timestamp" 2>&1 | Out-Null
                return 'updated_git'
            }
        }
        else {
            log "UPDATE: $SkillName Git content is newer or different → syncing to ClawHub"
            if (sync_to_clawhub $SkillName $false) {
                return 'updated_clawhub'
            }
        }

        log "Failed to resolve content diff for $SkillName" 'ERROR'
        return 'error'
    }

    return 'no_change'
}

function Invoke-Main {
    # Hauptfunktion des Sync-Agents mit Dry-Run-Phase
    log '=== ClawHub ↔ Git Sync Agent gestartet ==='

    # Vorherigen Zustand laden
    $state = Load-State
    $allSkills = @(Get-All-Skills)
    log "Gefundene Skills: $($allSkills.Count)"

    # Dry-Run-Phase: Änderungen nur melden, nicht tatsächlich ausführen.
    log '--- Dry-Run Phase Start ---'
    foreach ($skill in ($allSkills | Sort-Object -CaseSensitive)) {
        # Führt einen Dry-Run-Sync in beide Richtungen aus, um mögliche Änderungen zu erfassen.
        sync_to_git $skill $true | Out-Null
        sync_to_clawhub $skill $true | Out-Null
    }
    log '--- Dry-Run Phase End ---'

    $results = @{
        synced_to_git     = [System.Collections.Generic.List[string]]::new()
        synced_to_clawhub = [System.Collections.Generic.List[string]]::new()
        updated_git       = [System.Collections.Generic.List[string]]::new()
        updated_clawhub   = [System.Collections.Generic.List[string]]::new()
        no_change         = [System.Collections.Generic.List[string]]::new()
        errors            = [System.Collections.Generic.List[string]]::new()
    }

    # Tatsächliche Synchronisierungsphase
    foreach ($skill in ($allSkills | Sort-Object -CaseSensitive)) {
        try {
            $result = Sync-SkillBidirectional $skill
            $results[$result].Add($skill)
        }
        catch {
            log "ERROR syncing ${skill}: $_" 'ERROR'
            $results['errors'].Add($skill)
        }
    }

    # Zusammenfassung
    log "`n=== SYNC ZUSAMMENFASSUNG ==="
    log "Neu in Git: $($results['synced_to_git'].Count) - $($results['synced_to_git'] -join ', ')"
    log "Neu in ClawHub: $($results['synced_to_clawhub'].Count) - $($results['synced_to_clawhub'] -join ', ')"
    log "Git aktualisiert: $($results['updated_git'].Count) - $($results['updated_git'] -join ', ')"
    log "ClawHub aktualisiert: $($results['updated_clawhub'].Count) - $($results['updated_clawhub'] -join ', ')"
    log "Keine Änderung: $($results['no_change'].Count)"
    log "Fehler: $($results['errors'].Count) - $($results['errors'] -join ', ')"

    # Zustand speichern
    if (-not $state.Contains('sync_history')) {
        $state['sync_history'] = @()
    }

    $historyEntry = @{
        timestamp = [datetime]::Now.ToString('o')
        results   = @{
            synced_to_git     = @($results['synced_to_git'].ToArray())
            synced_to_clawhub = @($results['synced_to_clawhub'].ToArray())
            updated_git       = @($results['updated_git'].ToArray())
            updated_clawhub   = @($results['updated_clawhub'].ToArray())
            no_change         = @($results['no_change'].ToArray())
            errors            = @($results['errors'].ToArray())
        }
    }

    $history = @($state['sync_history']) + @($historyEntry)
    if ($history.Count -gt 100) {
        $history = @($history | Select-Object -Last 100)
    }
    $state['sync_history'] = $history
    Save-State $state

    log "=== Sync Agent beendet ===`n"
}

if ($MyInvocation.InvocationName -ne '.') {
    Invoke-Main
}
