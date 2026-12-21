#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "7fd79016db51235f0d6031881219cd6406f09eb78b17e1b74ec5d60b0c5ac760", "source_sha256": "5aa602a80e57cbc63f54485d4cd66e205c54bd9f32bc03434218ff9bd388b3ab", "target_language": "powershell"}
# collect_compare_bundle.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/collect_compare_bundle.sh
# auch in: OpenClaw@gateway2:scripts/collect_compare_bundle.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

$ErrorActionPreference = 'Stop'

$ROOT = '/home/openclaw/.openclaw'
$OUT_DIR = Join-Path $ROOT 'workspace/vscode/compare'
$TRANSFER_DIR = Join-Path $OUT_DIR 'transfer'
$MD_FILE = Join-Path $OUT_DIR 'local-gateway-config.md'
$TREE_FILE = Join-Path $OUT_DIR 'tree.txt'
$BACKUP_FILE = '/home/openclaw/openclaw-backup.tar.gz'

$dateCommand = Get-Command date -CommandType Application -ErrorAction SilentlyContinue
if ($dateCommand) {
    $NOW_LOCAL = (& $dateCommand.Source '+%Y-%m-%d %H:%M:%S %Z').Trim()
    if ($LASTEXITCODE -ne 0) {
        throw 'Fehler beim Ermitteln der lokalen Zeit.'
    }
    $NOW_UTC = (& $dateCommand.Source -u '+%Y-%m-%dT%H:%M:%SZ').Trim()
    if ($LASTEXITCODE -ne 0) {
        throw 'Fehler beim Ermitteln der UTC-Zeit.'
    }
}
else {
    $now = Get-Date
    $zone = [System.TimeZoneInfo]::Local
    $zoneName = if ($zone.IsDaylightSavingTime($now)) { $zone.DaylightName } else { $zone.StandardName }
    $zoneAbbreviation = if ($zone.Id -match '^(UTC|Etc/UTC|GMT)$') {
        'UTC'
    }
    else {
        (($zoneName -split '\s+') | ForEach-Object { $_[0] }) -join ''
    }
    $NOW_LOCAL = '{0} {1}' -f $now.ToString('yyyy-MM-dd HH:mm:ss'), $zoneAbbreviation
    $NOW_UTC = [DateTime]::UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'")
}

$HOST = $null
$hostnameCommand = Get-Command hostname -CommandType Application -ErrorAction SilentlyContinue
if ($hostnameCommand) {
    $HOST = (& $hostnameCommand.Source -f 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $HOST) {
        $HOST = (& $hostnameCommand.Source 2>$null)
    }
}
if (-not $HOST) {
    $HOST = [System.Net.Dns]::GetHostName()
}
$HOST = ($HOST | Select-Object -First 1).ToString().Trim()

$OPENCLAW_JSON = Join-Path $ROOT 'openclaw.json'
$EXEC_APPROVALS_JSON = Join-Path $ROOT 'exec-approvals.json'
$GATEWAY_SYSTEMD_ENV = Join-Path $ROOT 'gateway.systemd.env'
$DOT_ENV = Join-Path $ROOT '.env'
$CONFIG_DIR = Join-Path $ROOT '.config'
$AGENTS_DIR = Join-Path $ROOT 'agents'

[void](New-Item -ItemType Directory -Path $OUT_DIR -Force)
[void](New-Item -ItemType Directory -Path $TRANSFER_DIR -Force)

$treeCommand = Get-Command tree -CommandType Application -ErrorAction SilentlyContinue
if (-not $treeCommand) {
    Write-Output "Fehler: 'tree' ist nicht installiert."
    exit 1
}

$script:md = [System.Text.StringBuilder]::new()

function Add-MdText {
    param([AllowEmptyString()][string]$Text)
    [void]$script:md.Append($Text)
}

function Add-MdLine {
    param([AllowEmptyString()][string]$Text = '')
    [void]$script:md.Append($Text)
    [void]$script:md.Append("`n")
}

function Add-FileVerbatim {
    param(
        [string]$Label,
        [string]$Path,
        [string]$Language = 'text'
    )

    Add-MdLine
    Add-MdLine "## $Label"
    Add-MdLine
    Add-MdLine "Pfad: ``$Path``"
    Add-MdLine
    Add-MdLine "````$Language"
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        Add-MdText ([System.IO.File]::ReadAllText($Path))
    }
    else {
        Add-MdLine "[FEHLT] $Path"
    }
    Add-MdLine
    Add-MdLine '````'
}

function Add-EnvironmentVerbatim {
    Add-MdLine
    Add-MdLine '## Umgebungsvariablen (env)'
    Add-MdLine
    Add-MdLine '```text'
    foreach ($entry in [System.Environment]::GetEnvironmentVariables().GetEnumerator()) {
        Add-MdLine ('{0}={1}' -f $entry.Key, $entry.Value)
    }
    Add-MdLine '```'
}

function Add-DirectoryFilesVerbatim {
    param(
        [string]$Section,
        [string]$Directory
    )

    Add-MdLine
    Add-MdLine "## $Section"
    Add-MdLine

    if (-not (Test-Path -LiteralPath $Directory -PathType Container)) {
        Add-MdLine "[FEHLT] $Directory"
        return
    }

    Add-MdLine "Basisverzeichnis: ``$Directory``"

    $files = @(
        Get-ChildItem -LiteralPath $Directory -File -Recurse -Force |
            Where-Object { -not ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) }
    )
    [Array]::Sort($files, [System.Comparer[System.IO.FileInfo]]::Create(
        [System.Comparison[System.IO.FileInfo]]{
            param($left, $right)
            [System.StringComparer]::Ordinal.Compare($left.FullName, $right.FullName)
        }
    ))

    foreach ($file in $files) {
        Add-MdLine
        Add-MdLine "### Datei: ``$($file.FullName)``"
        Add-MdLine
        Add-MdLine '```text'
        Add-MdText ([System.IO.File]::ReadAllText($file.FullName))
        Add-MdLine
        Add-MdLine '```'
    }
}

Add-MdLine '# Lokaler Gateway-Konfigurationsstand'
Add-MdLine
Add-MdLine "Generiert: $NOW_LOCAL"
Add-MdLine "UTC: $NOW_UTC"
Add-MdLine "Host: $HOST"
Add-MdLine
Add-MdLine 'Diese Datei enthaelt den lokalen Stand mit unveraenderten Inhalten.'

Add-FileVerbatim 'openclaw.json' $OPENCLAW_JSON 'json'
Add-FileVerbatim 'exec-approvals.json' $EXEC_APPROVALS_JSON 'json'
Add-FileVerbatim 'gateway.systemd.env' $GATEWAY_SYSTEMD_ENV 'dotenv'
Add-FileVerbatim '.env' $DOT_ENV 'dotenv'
Add-EnvironmentVerbatim
Add-DirectoryFilesVerbatim '.config (alle Dateien rekursiv)' $CONFIG_DIR
Add-DirectoryFilesVerbatim 'agents (alle Dateien rekursiv)' $AGENTS_DIR

[System.IO.File]::WriteAllText($MD_FILE, $script:md.ToString(), [System.Text.UTF8Encoding]::new($false))

& $treeCommand.Source -a -L 6 $ROOT | Out-File -LiteralPath $TREE_FILE -Encoding utf8
if ($LASTEXITCODE -ne 0) {
    throw "Fehler beim Erstellen der Verzeichnisstruktur mit 'tree'."
}

$openclawCommand = Get-Command openclaw -CommandType Application -ErrorAction Stop
& $openclawCommand.Source backup create --output $BACKUP_FILE --verify
if ($LASTEXITCODE -ne 0) {
    throw "Der Befehl 'openclaw backup create' ist fehlgeschlagen."
}

Copy-Item -LiteralPath $BACKUP_FILE -Destination $OUT_DIR -Force

Write-Output 'OK'
Write-Output 'Erzeugt:'
Write-Output "- $MD_FILE"
Write-Output "- $TREE_FILE"
Write-Output "- $BACKUP_FILE"
Write-Output "- $TRANSFER_DIR (leer)"
