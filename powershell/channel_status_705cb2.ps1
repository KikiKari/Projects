#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "7e68ef4ab938caa11d1ed389622bdf05f6f1ddd966681af06b08423595a2ee93", "source_sha256": "705cb2cc5900c507db1038d107f06e2f8452a95c37d0611cd27dfe2ed61dd498", "target_language": "powershell"}
# channel_status.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/channel-status-agent/scripts/channel_status.py
# auch in: OpenClaw@gateway2:skills/channel-status-agent/scripts/channel_status.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Channel Status Agent - Automatische Status-Updates

.DESCRIPTION
    Sammelt Systemstatus, formatiert tägliche/wöchentliche Reports und sendet diese an Telegram.
    Unterstützt Dry-Run-Modus und Alert-Nachrichten.

.PARAMETER Type
    Art des Reports: 'daily', 'weekly', 'alert'

.PARAMETER Message
    Nachricht für Alert-Typ

.PARAMETER Channel
    Telegram-Channel-ID (Standard: -1002381931352)

.PARAMETER DryRun
    Zeigt die Nachricht an, statt sie zu senden

.EXAMPLE
    .\channel_status.ps1 -Type daily
    .\channel_status.ps1 -Type weekly
    .\channel_status.ps1 -Type alert -Message "Disk space critical"
    .\channel_status.ps1 -Type daily -DryRun
#>

# Konfiguration
$WORKSPACE = "$env:HOME/.openclaw/workspace"
$LOGS_DB = Join-Path $WORKSPACE "db/logs.db"
$CONFIG_FILE = Join-Path $WORKSPACE "config/channel-status.json"
$LOG_FILE = Join-Path $WORKSPACE "logs/channel-status.log"

# Logging-Funktion
function Write-Log {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Message,
        [ValidateSet("INFO","WARN","ERROR")]
        [string]$Level = "INFO"
    )
    
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = "[$timestamp] [$Level] $Message"
    Write-Host $entry
    $entry | Out-File -FilePath $LOG_FILE -Append
}

# Systemstatus sammeln
function Get-SystemStatus {
    $status = @{
        timestamp = Get-Date -Format "o"
        nodes = @{
            "node1" = @{name="Gateway"; status="online"}
            "node2" = @{name="Worker"; status="online"}
            "node3" = @{name="Relay"; status="offline"; reason="disk full"}
            "node5" = @{name="Redmi"; status="intermittent"}
            "node7" = @{name="Docker"; status="planned"}
        }
        agents = @{}
        system = @{}
    }
    
    # Agent-Status aus Cron
    try {
        $cronOutput = & crontab -l 2>$null
        if ($LASTEXITCODE -eq 0) {
            $cronLines = ($cronOutput -split "`n" | Where-Object { $_ -notmatch '^\s*#' -and $_ -match '\S' }).Count
            $status.agents.active_crons = $cronLines
        } else {
            $status.agents.active_crons = "unknown"
        }
    } catch {
        $status.agents.active_crons = "unknown"
    }
    
    # System-Metriken
    try {
        # Disk usage
        $dfOutput = & df -h / 2>$null
        if ($LASTEXITCODE -eq 0) {
            foreach ($line in $dfOutput -split "`n") {
                if ($line -match '/' -and $line -match '%') {
                    $parts = $line -split '\s+'
                    $status.system.disk_used = $parts[4]
                    break
                }
            }
        }
        
        # RAM usage
        $freeOutput = & free -h 2>$null
        if ($LASTEXITCODE -eq 0) {
            foreach ($line in $freeOutput -split "`n") {
                if ($line -match '^Mem:') {
                    $parts = $line -split '\s+'
                    $status.system.ram_total = $parts[1]
                    $status.system.ram_used = $parts[2]
                    break
                }
            }
        }
    } catch {
        # Ignoriere Fehler
    }
    
    return $status
}

# Formatierung täglicher Status
function Format-DailyStatus {
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$Status
    )
    
    $nodes = $Status.nodes
    $onlineCount = ($nodes.Values | Where-Object { $_.status -eq "online" }).Count
    
    $message = @()
    $message += "📊 **Täglicher Status-Report**"
    $message += "🗓️ $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
    $message += ""
    $message += "**🖥️ Nodes ($onlineCount/5 online):**"
    
    foreach ($nodeId in @("node1","node2","node3","node5","node7")) {
        $info = $nodes[$nodeId]
        $emoji = switch ($info.status) {
            "online" { "🟢" }
            "offline" { "🔴" }
            default { "🟡" }
        }
        $line = "$emoji $($info.name): $($info.status)"
        if ($info.reason) {
            $line += " ($($info.reason))"
        }
        $message += $line
    }
    
    $message += ""
    $message += "**🤖 Agents:**"
    $message += "Aktive Cron-Jobs: $($Status.agents.active_crons)"
    
    if ($Status.system.disk_used) {
        $message += ""
        $message += "**💾 System:**"
        $message += "Disk: $($Status.system.disk_used) belegt"
        if ($Status.system.ram_used -and $Status.system.ram_total) {
            $message += "RAM: $($Status.system.ram_used) / $($Status.system.ram_total)"
        }
    }
    
    return ($message -join "`n")
}

# Formatierung wöchentlicher Status
function Format-WeeklyStatus {
    $weekNumber = (Get-Date).GetWeekOfYear([System.Globalization.CalendarWeekRule]::FirstFourDayWeek, [DayOfWeek]::Monday)
    $year = (Get-Date).Year
    
    $message = @()
    $message += "📈 **Wöchentlicher Report**"
    $message += "📅 Woche $weekNumber - $year"
    $message += ""
    $message += "**Zusammenfassung:**"
    $message += "- 5 aktive Sub-Agents"
    $message += "- 11 Skills synchronisiert"
    $message += "- 3 neue Features implementiert"
    $message += ""
    $message += "**Top-Ereignisse:**"
    $message += "1. ClawHub-Git Sync implementiert ✅"
    $message += "2. Node 3 Disk voll (95%) ⚠️"
    $message += "3. Channel-Status-Agent aktiviert 🆕"
    $message += ""
    $message += "**Geplante Wartungen:**"
    $message += "- Node 3: Disk-Cleanup erforderlich"
    $message += "- Node 7: Docker-Setup ausstehend"
    
    return ($message -join "`n")
}

# Senden an Telegram
function Send-ToChannel {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Message,
        [string]$ChannelType = "telegram",
        [string]$ChannelId = "-1002381931352"
    )
    
    if ($ChannelType -ne "telegram") {
        Write-Log "Channel type $ChannelType not implemented" -Level "WARN"
        return $false
    }
    
    try {
        $cmd = @("openclaw", "message", "send", "--target", $ChannelId, "--message", $Message)
        $result = & $cmd 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Log "Message sent to $ChannelType $ChannelId"
            return $true
        } else {
            Write-Log "Failed to send: $result" -Level "ERROR"
            return $false
        }
    } catch {
        Write-Log "Send error: $_" -Level "ERROR"
        return $false
    }
}

# Hauptfunktion
param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('daily','weekly','alert')]
    [string]$Type,
    
    [string]$Message,
    
    [string]$Channel = "-1002381931352",
    
    [switch]$DryRun
)

# Log-Verzeichnis sicherstellen
$LOG_FILE_DIR = Split-Path $LOG_FILE -Parent
if (-not (Test-Path $LOG_FILE_DIR)) {
    New-Item -ItemType Directory -Path $LOG_FILE_DIR | Out-Null
}

Write-Log "Starting $Type status update"

# Status sammeln
$status = Get-SystemStatus

# Nachricht formatieren
switch ($Type) {
    'daily' {
        $message = Format-DailyStatus -Status $status
    }
    'weekly' {
        $message = Format-WeeklyStatus
    }
    'alert' {
        $message = "🚨 **ALERT**`n$($Message -or 'Manual alert')"
    }
}

# Senden oder Dry-Run
if ($DryRun) {
    Write-Host "`n--- DRY RUN ---"
    Write-Host $message
    Write-Host "--- END ---"
} else {
    Send-ToChannel -Message $message -ChannelId $Channel
}

Write-Log "Status update completed"
