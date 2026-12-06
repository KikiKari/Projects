#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "f3a7b25ff06d0935e18c0b9b46241e121e074aed59871a06f0876d9c44e57752", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "powershell"}
# tree_fallback.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

<#
Fallback tree generator for when the `tree` binary is unavailable.

Produces output similar to `tree -a -L <depth>` and writes it to
important/openclaw-tree.txt with a timestamp header.
#>

$WORKSPACE = "/workspace"
$DEPTH = 6
$SKIP = @(".git", "node_modules", "__pycache__", "venv", ".cache", ".npm", ".local")
$OUT = Join-Path (Join-Path $WORKSPACE "important") "openclaw-tree.txt"

function Walk-Tree {
    param(
        [string]$Path,
        [string]$Prefix = "",
        [int]$Depth = 0
    )

    if ($Depth -ge $DEPTH) { return }

    try {
        $entries = @(Get-ChildItem -LiteralPath $Path -Force -ErrorAction Stop)
    }
    catch {
        return
    }

    $entries = @($entries | Where-Object { $SKIP -cnotcontains $_.Name })
    $entries = @($entries | Sort-Object `
        @{ Expression = { if ($_.PSIsContainer) { 0 } else { 1 } } }, `
        @{ Expression = { $_.Name } })

    for ($i = 0; $i -lt $entries.Count; $i++) {
        $entry = $entries[$i]
        $last = ($i -eq $entries.Count - 1)
        $connector = if ($last) { "└── " } else { "├── " }
        $suffix = if ($entry.PSIsContainer) { "/" } else { "" }
        "$Prefix$connector$($entry.Name)$suffix"

        $isLink = (($entry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
        if ($entry.PSIsContainer -and -not $isLink) {
            $extension = if ($last) { "    " } else { "│   " }
            Walk-Tree -Path $entry.FullName -Prefix ($Prefix + $extension) -Depth ($Depth + 1)
        }
    }
}

$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add($WORKSPACE)
foreach ($line in (Walk-Tree -Path $WORKSPACE)) {
    $lines.Add($line)
}

$body = ($lines -join "`n") + "`n"

$now = Get-Date
$iso = $now.ToString("yyyy-MM-ddTHH:mm:ss") + "." + $now.ToString("ffffff")
$header = "# OpenClaw Workspace Tree`n" +
          "# Generiert: $iso`n" +
          "# Fallback (tree binary nicht verfuegbar), Tiefe $DEPTH`n" +
          "# Diese Datei wird automatisch von db-maintainer aktualisiert`n`n"

$outDir = Split-Path -Parent $OUT
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
[System.IO.File]::WriteAllText($OUT, $header + $body, (New-Object System.Text.UTF8Encoding($false)))

Write-Output "openclaw-tree.txt aktualisiert (Fallback): $OUT ($($lines.Count) Eintraege)"
