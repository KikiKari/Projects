#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "849fe3c23f7f574cbb86705dcf4fd292201e0f7777942bc4b03973d0bacf2529", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "powershell"}
# secret-scan.mjs — portiert nach powershell
# Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

$root = Split-Path $PSScriptRoot -Parent
$skipped = @(
  "node_modules"
  ".next"
  ".git"
  ".pytest_cache"
  "__pycache__"
  "media-production/raw"
  "media-production/private"
)
$patterns = @(
  [regex] 'sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}'
  [regex] '(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}'
  [regex] 'ELEVENLABS_API_KEY\s*=\s*["'']?[A-Za-z0-9]{20,}'
  [regex] 'WAVESPEED_API_KEY\s*=\s*["'']?[A-Za-z0-9]{20,}'
)
$findings = @()

function Walk-Directory($url, $relative = "") {
  $items = Get-ChildItem -Path $url -Force
  foreach ($item in $items) {
    $rel = Join-Path $relative $item.Name
    if (
      $item.Name -eq ".env" -or
      ($item.Name.StartsWith(".env.") -and $item.Name -ne ".env.example") -or
      ($skipped | Where-Object { $rel -eq $_ -or $rel.StartsWith("$_\") -or $rel.Split([System.IO.Path]::DirectorySeparatorChar) -contains $_ })
    ) { continue }
    
    if ($item.PSIsContainer) {
      Walk-Directory -url $item.FullName -relative $rel
    } else {
      if ($item.Length -lt 2MB) {
        try {
          $content = Get-Content -Path $item.FullName -Raw -ErrorAction Stop
          foreach ($pattern in $patterns) {
            if ($content -match $pattern) {
              $findings += $rel
              break
            }
          }
        } catch {
          # Ignore files that can't be read
        }
      }
    }
  }
}

Walk-Directory -url $root

$uniqueFindings = $findings | Sort-Object -Unique
if ($uniqueFindings.Count -gt 0) {
  $errorMessage = "Secret-Scan fehlgeschlagen: $($uniqueFindings -join ', ')"
  Write-Error $errorMessage
  exit 1
}
Write-Host "Secret-Scan bestanden."
