#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "089fa67b11826b9c72837091d649f68e444466aa9eb733fd1f645b805ebc265d", "source_sha256": "0a55a33f11db266892b50c887fd8d01783f387e3072c8c5b9ed86ca6788a8c52", "target_language": "powershell"}
# gen_tree.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway2:scripts/gen_tree.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Replicates `tree -a -L 6` output for /workspace into important/openclaw-tree.txt
# (used because the `tree` binary is unavailable in this sandbox).

$ROOT = "/workspace"
$OUT = "/workspace/important/openclaw-tree.txt"
$MAX_DEPTH = 6

function Collect-Tree {
    param(
        [string]$Path,
        [string]$Prefix = "",
        [int]$Depth = 1
    )
    $lines = [System.Collections.Generic.List[string]]::new()
    try {
        $entries = [System.IO.Directory]::GetFileSystemEntries($Path)
    }
    catch {
        return
    }
    [Array]::Sort($entries, [System.StringComparer]::Ordinal)
    $total = $entries.Length
    for ($i = 0; $i -lt $total; $i++) {
        $full = $entries[$i]
        $name = [System.IO.Path]::GetFileName($full)
        $isLast = ($i -eq $total - 1)
        $connector = if ($isLast) { "└── " } else { "├── " }
        $lines.Add($Prefix + $connector + $name)
        if ($Depth -lt $MAX_DEPTH -and [System.IO.Directory]::Exists($full)) {
            $item = Get-Item -LiteralPath $full -Force -ErrorAction SilentlyContinue
            $isLink = [bool]($item -and $item.LinkType)
            if (-not $isLink) {
                $nextPrefix = $Prefix + $(if ($isLast) { "    " } else { "│   " })
                $child = @(Collect-Tree -Path $full -Prefix $nextPrefix -Depth ($Depth + 1))
                if ($child.Count -gt 0) {
                    $lines.AddRange([string[]]$child)
                }
            }
        }
    }
    return $lines
}

$body = @(Collect-Tree -Path $ROOT)
$timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss.ffffff")
$header = "# OpenClaw Workspace Tree`n" +
          "# Generiert: $timestamp`n" +
          "# Befehl: tree -a -L 6 $ROOT (emuliert via gen_tree.py)`n" +
          "# Diese Datei wird automatisch von db-maintainer aktualisiert`n`n"
$content = $header + ".`n" + ($body -join "`n") + "`n"

[System.IO.File]::WriteAllText($OUT, $content, [System.Text.UTF8Encoding]::new($false))

Write-Output "written ${OUT}: $($body.Count + 1) lines, $($content.Length) bytes"
