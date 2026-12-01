#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "3f4bfa65c33efe3f08dc0ccf34701cc1f323cd4c543bf0c581a15a71de3f6586", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "powershell"}
# test_sync_real.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
# auch in: OpenClaw@gateway2:scripts/test_sync_real.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
Test echte Synchronisation

.DESCRIPTION
Führt einen echten Synchronisationstest für den db-maintainer Skill durch
und überprüft das Ergebnis.
#>

# Füge das Skriptverzeichnis zum Suchpfad hinzu
$env:PYTHONPATH = "/home/openclaw/.openclaw/workspace/scripts"

# Importiere die benötigten Funktionen
# In PowerShell müssen wir Python-Funktionen über einen Python-Aufruf verwenden
function Invoke-PythonSync {
    param(
        [string]$Skill,
        [bool]$DryRun = $false
    )
    
    $pythonCode = @"
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import sync_to_git
result = sync_to_git('$Skill', dry_run=$DryRun)
print(f"RESULT:{result}")
"@
    
    $output = python -c $pythonCode 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Python script failed with exit code $LASTEXITCODE"
        return $false
    }
    
    # Extrahiere das Ergebnis aus der Ausgabe
    $resultLine = $output | Where-Object { $_ -match "^RESULT:" }
    if ($resultLine) {
        $result = $resultLine -replace "^RESULT:", ""
        return [System.Convert]::ToBoolean($result)
    }
    
    return $false
}

# Test: db-maintainer ClawHub → Git (ECHT)
Write-Host "=== TEST: db-maintainer sync (REAL) ==="
$skill = "db-maintainer"
$result = Invoke-PythonSync -Skill $skill -DryRun $false
Write-Host "Result: $(if ($result) { 'SUCCESS' } else { 'FAILED' })"

# Prüfe Ergebnis
$target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer"
if (Test-Path $target) {
    Write-Host "`n✅ Git-Repo erstellt: $target"
    
    # Zeige Verzeichnisstruktur an
    Get-ChildItem -Path $target -Recurse | ForEach-Object {
        $relativePath = $_.FullName.Replace($target, "")
        $level = ($relativePath -split "/").Count - 1
        if ($level -gt 0) {
            $indent = " " * (2 * ($level - 1))
            if ($_.PSIsContainer) {
                Write-Host "${indent}$($_.Name)/"
            } else {
                $subindent = " " * (2 * $level)
                Write-Host "${subindent}$($_.Name)"
            }
        } else {
            Write-Host "$($_.Name)/"
        }
    }
}
