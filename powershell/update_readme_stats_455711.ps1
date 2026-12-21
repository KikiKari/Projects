#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "b90db0c1b4d2d0e950d62d512a866cbcaac841fe2e624a5216df701ef054fefb", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "powershell"}
# update_readme_stats.py — portiert nach powershell
# Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Ruft ClawHub-Statistiken ab und aktualisiert Downloadzahlen und Sicherheitsstatus in README.md.

$ErrorActionPreference = 'Stop'

$ApiBase = 'https://clawhub.ai/api/v1'
$Token = if ($env:CLAWHUB_TOKEN) { $env:CLAWHUB_TOKEN } else { '' }

$Skills = @(
    [PSCustomObject]@{ Name = 'Cluster Gateway';            Slug = 'cluster-gateway' }
    [PSCustomObject]@{ Name = 'MCP Tool Utils';             Slug = 'mcp-tool-utils' }
    [PSCustomObject]@{ Name = 'Reports Creator';            Slug = 'reports-creator' }
    [PSCustomObject]@{ Name = 'Relay Node';                 Slug = 'relay-node' }
    [PSCustomObject]@{ Name = 'JSON Utils';                  Slug = 'json-utils' }
    [PSCustomObject]@{ Name = 'Log Collector';              Slug = 'log-collector' }
    [PSCustomObject]@{ Name = 'TikTok Live Monitor';        Slug = 'tiktok-live-monitor' }
    [PSCustomObject]@{ Name = 'Doc Scraper';                Slug = 'doc-scraper' }
    [PSCustomObject]@{ Name = 'Workspace Database Manager'; Slug = 'workspace-database-manager' }
    [PSCustomObject]@{ Name = 'Scripting Utils';             Slug = 'scripting-utils' }
)

function Fetch-Skill {
    param([string]$Slug)

    $headers = @{ Accept = 'application/json' }
    if ($Token) {
        $headers.Authorization = "Bearer $Token"
    }

    Invoke-RestMethod -Uri "$ApiBase/skills/$Slug" -Headers $headers -TimeoutSec 10
}

function Parse-Skill {
    param($Data)

    $skill = $Data.skill
    $stats = if ($null -ne $skill) { $skill.stats } else { $null }

    $version = '1.0.0'
    if ($null -ne $Data.latestVersion) {
        $versionProperty = $Data.latestVersion.PSObject.Properties['version']
        if ($null -ne $versionProperty) {
            $version = $versionProperty.Value
        }
    }

    $moderation = $Data.moderation
    $downloads = if ($null -ne $stats -and $null -ne $stats.downloads) {
        $stats.downloads
    } else {
        0
    }

    if ($null -eq $moderation) {
        $security = '✅ Pass'
    } elseif ($moderation.isMalwareBlocked) {
        $security = '🚫 Blocked'
    } else {
        $security = '🔍 Review'
    }

    $versionText = [string]$version
    if ($versionText.StartsWith('v', [System.StringComparison]::Ordinal)) {
        $displayVersion = $versionText
    } else {
        $displayVersion = "v$versionText"
    }

    return @{
        downloads = $downloads
        version   = $displayVersion
        security  = $security
    }
}

$statsBySlug = @{}
$errors = 0

foreach ($item in $Skills) {
    try {
        $data = Fetch-Skill -Slug $item.Slug
        $skillStats = Parse-Skill -Data $data
        $statsBySlug[$item.Slug] = $skillStats
        Write-Output "  OK  $($item.Slug): $($skillStats.downloads) downloads, $($skillStats.version), $($skillStats.security)"
    } catch {
        [Console]::Error.WriteLine("  ERR $($item.Slug): $($_.Exception.Message)")
        $errors++
    }
}

if ($statsBySlug.Count -eq 0) {
    [Console]::Error.WriteLine('No data fetched — aborting.')
    exit 1
}

$content = [System.IO.File]::ReadAllText('README.md', [System.Text.Encoding]::UTF8)

foreach ($item in $Skills) {
    if (-not $statsBySlug.ContainsKey($item.Slug)) {
        continue
    }

    $downloads = $statsBySlug[$item.Slug].downloads
    $escapedName = [regex]::Escape($item.Name)
    $pattern = "(\|\s*\[?$escapedName\]?[^|]*\|[^|]*\|)\s*\d+\s*(\|)"
    $replacement = '$1 ' + [string]$downloads + ' $2'
    $newContent = [regex]::Replace(
        $content,
        $pattern,
        $replacement,
        [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
    )

    if ($newContent -cne $content) {
        $content = $newContent
        Write-Output "  Updated: $($item.Name) -> $downloads"
    }
}

$utf8WithoutBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText('README.md', $content, $utf8WithoutBom)
Write-Output "Done: $($statsBySlug.Count) skills, $errors errors."
