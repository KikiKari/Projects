#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "b7959e78af96db72e58f10fe28dcda13633a49e399ef5b368eb18fbcdbd73991", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "powershell"}
# sync_agent_cron.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
# auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

<#
ClawHub ↔ Git Sync Agent - Cron Version mit Dry-Run + Auto-Sync
#>

$ErrorActionPreference = "Stop"

# Konfiguration
$CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
$GIT_DIR = "/home/openclaw/.openclaw/workspace/git/skills"
$LOG_FILE = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"
$STATE_FILE = "/home/openclaw/.openclaw/workspace/db/sync_state.json"

# Hilfsfunktionen
function Get-FileMTime([string]$Path) {
    try {
        $files = Get-ChildItem -Path $Path -Recurse -File | Where-Object { $_.FullName -notlike "*.git*" }
        if ($files.Count -eq 0) { return 0 }
        $latest = ($files | Measure-Object -Property LastWriteTime -Maximum).Maximum
        return [double]([DateTimeOffset]$latest).ToUnixTimeSeconds()
    } catch {
        return 0
    }
}

function Write-ToLog([string]$Message, [string]$Level = "INFO") {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $entry = "[$timestamp] [$Level] $Message"
    Write-Host $entry
    Add-Content -Path $LOG_FILE -Value $entry
}

# Importieren der externen Funktionen (Annahme: Diese sind als PowerShell-Funktionen verfügbar)
# In PowerShell müssten diese Funktionen entweder direkt implementiert oder als Module geladen werden
# Für diese Übersetzung gehe ich davon aus, dass sie als Funktionen im gleichen Skript oder in einem geladenen Modul vorhanden sind

# Dummy-Implementierungen für externe Funktionen (müssen entsprechend ersetzt werden)
function sync_to_git($skill, $dry_run) { 
    # Implementierung hier einfügen
    return $true
}
function sync_to_clawhub($skill, $dry_run) { 
    # Implementierung hier einfügen
    return $true
}
function validate_skill($path) { 
    # Implementierung hier einfügen
    return Test-Path $path
}

# Hauptlog-Funktion überschreiben
# In PowerShell erfolgt dies durch direkte Nutzung der Write-ToLog Funktion

Write-ToLog ("=" * 70)
Write-ToLog "CLAWHUB ↔ GIT SYNC AGENT - CRON LAUF"
Write-ToLog "Zeitstempel: $(Get-Date -Format o)"
Write-ToLog ("=" * 70)

# Sammle Skill-Verzeichnisse
$clawhubSkills = Get-ChildItem -Path $CLAWHUB_DIR -Directory | Where-Object { !$_.Name.StartsWith('.') } | ForEach-Object { $_.Name }
$gitSkills = Get-ChildItem -Path $GIT_DIR -Directory | Where-Object { !$_.Name.StartsWith('.') } | ForEach-Object { $_.Name }

# DRY-RUN: Erkenne Änderungen
Write-ToLog ""
Write-ToLog "[DRY-RUN] Analysiere Änderungen..."

$changesDetected = @{
    new_in_clawhub = @()
    new_in_git = @()
    clawhub_newer = @()
    git_newer = @()
    synced = @()
}

# 1. Neue Skills
$newInClawhub = Compare-Object $clawhubSkills $gitSkills | Where-Object { $_.SideIndicator -eq "<=" } | ForEach-Object { $_.InputObject } | Sort-Object
$newInGit = Compare-Object $clawhubSkills $gitSkills | Where-Object { $_.SideIndicator -eq "=>" } | ForEach-Object { $_.InputObject } | Sort-Object

$changesDetected.new_in_clawhub = $newInClawhub
$changesDetected.new_in_git = $newInGit

# 2. Existierende prüfen
$inBoth = Compare-Object $clawhubSkills $gitSkills -IncludeEqual -ExcludeDifferent | ForEach-Object { $_.InputObject } | Sort-Object

foreach ($skill in $inBoth) {
    $cMtime = Get-FileMTime "$CLAWHUB_DIR/$skill"
    $gMtime = Get-FileMTime "$GIT_DIR/$skill"
    $diff = $cMtime - $gMtime
    
    if ([Math]::Abs($diff) -gt 60) {
        if ($diff -gt 0) {
            $changesDetected.clawhub_newer += ,@($skill, $diff)
        } else {
            $changesDetected.git_newer += ,@($skill, [Math]::Abs($diff))
        }
    } else {
        $changesDetected.synced += $skill
    }
}

# Report
$totalChanges = $newInClawhub.Count + $newInGit.Count + $changesDetected.clawhub_newer.Count + $changesDetected.git_newer.Count
Write-ToLog "Neu in ClawHub: $($newInClawhub.Count)"
Write-ToLog "Neu in Git: $($newInGit.Count)"
Write-ToLog "ClawHub neuer: $($changesDetected.clawhub_newer.Count)"
Write-ToLog "Git neuer: $($changesDetected.git_newer.Count)"
Write-ToLog "Synchron: $($changesDetected.synced.Count)"

if ($totalChanges -eq 0) {
    Write-ToLog ""
    Write-ToLog "✅ Keine Änderungen erkannt. Sync nicht nötig."
    Write-ToLog ("=" * 70)
    exit 0
}

Write-ToLog ""
Write-ToLog "🔄 $totalChanges Änderungen erkannt - starte Synchronisation..."

# ECHTE SYNCHRONISATION
$results = @{
    synced_to_git = @()
    synced_to_clawhub = @()
    up_to_date = @()
    errors = @()
}

# 1. NEU in ClawHub → zu Git
foreach ($skill in $newInClawhub) {
    try {
        if (validate_skill "$CLAWHUB_DIR/$skill") {
            Write-ToLog "→ Synchronisiere $skill zu Git..."
            if (sync_to_git $skill $false) {
                $gitPath = "$GIT_DIR/$skill"
                Set-Location $gitPath
                git init -q 2>$null
                git add . -f 2>$null
                $commitMsg = "Initial: $skill"
                git commit -m $commitMsg -q 2>$null
                $results.synced_to_git += $skill
                Write-ToLog "  ✓ $skill synchronisiert"
            }
        } else {
            $results.errors += "$skill (invalid)"
        }
    } catch {
        Write-ToLog "  ✗ ERROR: $skill - $_" "ERROR"
        $results.errors += "$skill"
    }
}

# 2. NEU in Git → zu ClawHub
foreach ($skill in $newInGit) {
    try {
        if (validate_skill "$GIT_DIR/$skill") {
            Write-ToLog "→ Synchronisiere $skill zu ClawHub..."
            if (sync_to_clawhub $skill $false) {
                $results.synced_to_clawhub += $skill
                Write-ToLog "  ✓ $skill synchronisiert"
            }
        } else {
            $results.errors += "$skill (invalid)"
        }
    } catch {
        Write-ToLog "  ✗ ERROR: $skill - $_" "ERROR"
        $results.errors += "$skill"
    }
}

# 3. Updates
foreach ($item in $changesDetected.clawhub_newer) {
    $skill, $diff = $item
    try {
        Write-ToLog "→ Update $skill (ClawHub +$([Math]::Round($diff))s neuer)..."
        if (sync_to_git $skill $false) {
            $gitPath = "$GIT_DIR/$skill"
            Set-Location $gitPath
            git add . -f 2>$null
            $dt = Get-Date -Format "yyyy-MM-dd HH:mm"
            $commitMsg = "Sync from ClawHub: $dt"
            git commit -m $commitMsg -q 2>$null
            $results.synced_to_git += $skill
            Write-ToLog "  ✓ $skill aktualisiert"
        }
    } catch {
        Write-ToLog "  ✗ ERROR: $skill - $_" "ERROR"
        $results.errors += "$skill"
    }
}

foreach ($item in $changesDetected.git_newer) {
    $skill, $diff = $item
    try {
        Write-ToLog "→ Update $skill (Git +$([Math]::Round($diff))s neuer)..."
        if (sync_to_clawhub $skill $false) {
            $results.synced_to_clawhub += $skill
            Write-ToLog "  ✓ $skill aktualisiert"
        }
    } catch {
        Write-ToLog "  ✗ ERROR: $skill - $_" "ERROR"
        $results.errors += "$skill"
    }
}

$results.up_to_date = $changesDetected.synced

# ZUSAMMENFASSUNG
Write-ToLog ""
Write-ToLog ("=" * 70)
Write-ToLog "SYNCHRONISATION ABGESCHLOSSEN"
Write-ToLog ("=" * 70)
Write-ToLog "Zu Git synchronisiert:     $($results.synced_to_git.Count)"
Write-ToLog "Zu ClawHub synchronisiert: $($results.synced_to_clawhub.Count)"
Write-ToLog "Bereits aktuell:           $($results.up_to_date.Count)"
Write-ToLog "Fehler:                    $($results.errors.Count)"
if ($results.errors.Count -gt 0) {
    Write-ToLog "  Fehlerhafte: $($results.errors -join ', ')"
}
Write-ToLog ("=" * 70)

# State speichern
$stateDir = Split-Path $STATE_FILE -Parent
if (!(Test-Path $stateDir)) {
    New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
}

$state = @{
    last_run = (Get-Date).ToString("o")
    results = $results
    changes_detected = @{
        new_in_clawhub = $changesDetected.new_in_clawhub.Count
        new_in_git = $changesDetected.new_in_git.Count
        clawhub_newer = $changesDetected.clawhub_newer.Count
        git_newer = $changesDetected.git_newer.Count
        synced = $changesDetected.synced.Count
    }
}

$state | ConvertTo-Json -Depth 10 | Out-File -FilePath $STATE_FILE -Encoding utf8
Write-ToLog "State gespeichert: $STATE_FILE"
