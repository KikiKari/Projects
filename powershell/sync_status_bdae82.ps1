#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "634e9fc91784c814c5ac877d04aa5677b7efff642ad3415af67c7fbb457c04d8", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "powershell"}
# sync_status.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

<#
Sync Status - Zeigt Status aller Skills
#>

# Import der Sync-Funktionen
# (get_file_hash aus sync_clawhub_git wird in diesem Skript nicht verwendet)

$CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills'
$GIT_DIR     = '/home/openclaw/.openclaw/workspace/git/skills'
$STATE_FILE  = '/home/openclaw/.openclaw/workspace/db/sync_state.json'

function Get-MaxFileTime {
    <#
    .SYNOPSIS
    Ermittelt die neueste Änderungszeit aller Dateien unterhalb eines Pfades.
    #>
    param(
        [Parameter(Mandatory)][string]$Path,
        [switch]$ExcludeGit
    )

    $files = Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue
    if ($ExcludeGit) {
        $files = $files | Where-Object { $_.FullName -notlike '*.git*' }
    }

    $max = $null
    foreach ($f in $files) {
        if ($null -eq $max -or $f.LastWriteTimeUtc -gt $max) {
            $max = $f.LastWriteTimeUtc
        }
    }

    if ($null -eq $max) {
        throw "Keine Dateien gefunden unter: $Path"
    }

    return $max
}

function Get-SkillStatus {
    <#
    .SYNOPSIS
    Prüft Status eines Skills
    #>
    param([Parameter(Mandatory)][string]$SkillName)

    $clawhubPath = Join-Path $CLAWHUB_DIR $SkillName
    $gitPath     = Join-Path $GIT_DIR $SkillName

    $status = [ordered]@{
        name          = $SkillName
        in_clawhub    = (Test-Path -LiteralPath $clawhubPath)
        in_git        = (Test-Path -LiteralPath $gitPath)
        has_git_repo  = $false
        status        = 'unknown'
        last_modified = @{}
    }

    if ($status.in_git) {
        $status.has_git_repo = Test-Path -LiteralPath (Join-Path $gitPath '.git')
    }

    # Status bestimmen
    if ($status.in_clawhub -and -not $status.in_git) {
        $status.status = 'only_clawhub'
    }
    elseif ($status.in_git -and -not $status.in_clawhub) {
        $status.status = 'only_git'
    }
    elseif ($status.in_clawhub -and $status.in_git) {
        # Timestamps vergleichen
        try {
            $clawhubMtime = Get-MaxFileTime -Path $clawhubPath
            $gitMtime     = Get-MaxFileTime -Path $gitPath -ExcludeGit

            $status.last_modified['clawhub'] = $clawhubMtime.ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss')
            $status.last_modified['git']     = $gitMtime.ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss')

            $diff = [Math]::Abs(($clawhubMtime - $gitMtime).TotalSeconds)
            if ($diff -lt 60) {
                $status.status = 'synced'
            }
            elseif ($clawhubMtime -gt $gitMtime) {
                $status.status = 'clawhub_newer'
            }
            else {
                $status.status = 'git_newer'
            }
        }
        catch {
            $status.status = 'error'
        }
    }

    return $status
}

function Invoke-Main {
    <#
    .SYNOPSIS
    Hauptfunktion
    #>
    Write-Output ('=' * 80)
    Write-Output 'ClawHub ↔ Git Sync Status'
    Write-Output ('=' * 80)
    Write-Output ("Zeitpunkt: {0}" -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
    Write-Output ''

    # Alle Skills finden
    $allSkills = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    if (Test-Path -LiteralPath $CLAWHUB_DIR) {
        Get-ChildItem -LiteralPath $CLAWHUB_DIR -Directory -Force |
            Where-Object { -not $_.Name.StartsWith('.') } |
            ForEach-Object { [void]$allSkills.Add($_.Name) }
    }
    if (Test-Path -LiteralPath $GIT_DIR) {
        Get-ChildItem -LiteralPath $GIT_DIR -Directory -Force |
            Where-Object { -not $_.Name.StartsWith('.') } |
            ForEach-Object { [void]$allSkills.Add($_.Name) }
    }

    # Status-Kategorien
    $categories = [ordered]@{
        synced        = [System.Collections.Generic.List[object]]::new()
        clawhub_newer = [System.Collections.Generic.List[object]]::new()
        git_newer     = [System.Collections.Generic.List[object]]::new()
        only_clawhub  = [System.Collections.Generic.List[object]]::new()
        only_git      = [System.Collections.Generic.List[object]]::new()
        error         = [System.Collections.Generic.List[object]]::new()
    }

    # Status für jeden Skill prüfen
    $sortedSkills = [System.Collections.Generic.List[string]]::new($allSkills)
    $sortedSkills.Sort([System.StringComparer]::Ordinal)

    foreach ($skill in $sortedSkills) {
        $status = Get-SkillStatus -SkillName $skill
        $categories[$status.status].Add($status)
    }

    # Ausgabe
    Write-Output ("📊 Gesamt: {0} Skills" -f $allSkills.Count)
    Write-Output ''

    # Synchronisiert
    if ($categories['synced'].Count -gt 0) {
        Write-Output ("✅ Synchronisiert ({0})" -f $categories['synced'].Count)
        foreach ($s in $categories['synced']) {
            Write-Output ("   - {0}" -f $s.name)
        }
        Write-Output ''
    }

    # ClawHub neuer
    if ($categories['clawhub_newer'].Count -gt 0) {
        Write-Output ("🔄 ClawHub neuer ({0})" -f $categories['clawhub_newer'].Count)
        foreach ($s in $categories['clawhub_newer']) {
            Write-Output ("   - {0} (ClawHub: {1})" -f $s.name, $s.last_modified['clawhub'])
        }
        Write-Output ''
    }

    # Git neuer
    if ($categories['git_newer'].Count -gt 0) {
        Write-Output ("🔄 Git neuer ({0})" -f $categories['git_newer'].Count)
        foreach ($s in $categories['git_newer']) {
            Write-Output ("   - {0} (Git: {1})" -f $s.name, $s.last_modified['git'])
        }
        Write-Output ''
    }

    # Nur in ClawHub
    if ($categories['only_clawhub'].Count -gt 0) {
        Write-Output ("📦 Nur in ClawHub ({0})" -f $categories['only_clawhub'].Count)
        foreach ($s in $categories['only_clawhub']) {
            Write-Output ("   - {0}" -f $s.name)
        }
        Write-Output ''
    }

    # Nur in Git
    if ($categories['only_git'].Count -gt 0) {
        Write-Output ("📁 Nur in Git ({0})" -f $categories['only_git'].Count)
        foreach ($s in $categories['only_git']) {
            Write-Output ("   - {0}" -f $s.name)
        }
        Write-Output ''
    }

    # Fehler
    if ($categories['error'].Count -gt 0) {
        Write-Output ("❌ Fehler ({0})" -f $categories['error'].Count)
        foreach ($s in $categories['error']) {
            Write-Output ("   - {0}" -f $s.name)
        }
        Write-Output ''
    }

    # State-File Info
    if (Test-Path -LiteralPath $STATE_FILE) {
        $state = Get-Content -LiteralPath $STATE_FILE -Raw | ConvertFrom-Json
        $lastRuns = @()
        if ($null -ne $state -and $null -ne $state.PSObject.Properties['last_sync'] -and $null -ne $state.last_sync) {
            $lastRuns = @($state.last_sync.PSObject.Properties.Name)
        }
        if ($lastRuns.Count -gt 0) {
            Write-Output ("📅 Letzter automatischer Sync: {0}" -f $lastRuns[-1])
        }
    }

    Write-Output ('=' * 80)
}

Invoke-Main
