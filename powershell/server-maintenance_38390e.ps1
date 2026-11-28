#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "a79fdcbadd8ddbe00548d014731a0dcffa304493e565b091d55313c48f014d00", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "powershell"}
# server-maintenance.sh — portiert nach powershell
# Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
# auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Server Maintenance Script
# RAM: 8GB, Uhr: Europe/Berlin

$LOG_FILE = "/var/log/server-maintenance.log"
$DATE = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$HOST = hostname

# Farben für Terminal
$RED = "`e[0;31m"
$GREEN = "`e[0;32m"
$YELLOW = "`e[1;33m"
$NC = "`e[0m"

function Write-Log {
    param([string]$Message)
    "$Message" | Tee-Object -FilePath $LOG_FILE -Append
}

Write-Log "[$DATE] === Server Maintenance Check ==="

# 1. APT Update Check
Write-Log "[$DATE] Checking for updates..."
try {
    apt update -qq 2>&1 | Select-Object -Last 5 | Tee-Object -FilePath $LOG_FILE -Append
    $UPDATES = (apt list --upgradable 2>$null | Measure-Object).Count
    if ($UPDATES -gt 1) {
        Write-Log "[$DATE] ⚠️ $UPDATES packages can be upgraded"
    }
} catch {}

# 2. RAM Check (8GB total)
Write-Log "[$DATE] Checking RAM usage..."
$RAM_TOTAL = 8192  # 8GB in MB
$RAM_USED = (Get-CimInstance Win32_OperatingSystem).TotalVisibleMemorySize / 1024 - (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024
$RAM_PERCENT = [Math]::Round(($RAM_USED * 100) / $RAM_TOTAL)
Write-Log "[$DATE] RAM: $([Math]::Round($RAM_USED))MB / ${RAM_TOTAL}MB (${RAM_PERCENT}%)"
if ($RAM_PERCENT -gt 90) {
    Write-Log "[$DATE] 🔴 WARNING: RAM usage > 90%!"
} elseif ($RAM_PERCENT -gt 80) {
    Write-Log "[$DATE] 🟡 WARNING: RAM usage > 80%"
}

# 3. Disk Space Check
Write-Log "[$DATE] Checking disk space..."
$DiskInfo = Get-PSDrive -Name "/"
$DiskUsed = $DiskInfo.Used / 1GB
$DiskFree = $DiskInfo.Free / 1GB
$DiskTotal = $DiskUsed + $DiskFree
$DiskPercent = [Math]::Round(($DiskUsed / $DiskTotal) * 100)
$DiskDisplay = "{0:N1}GB / {1:N1}GB ({2}% used)" -f $DiskUsed, $DiskTotal, $DiskPercent
Write-Log "[$DATE] Disk: $DiskDisplay"
if ($DiskPercent -gt 90) {
    Write-Log "[$DATE] 🔴 WARNING: Disk > 90%!"
} elseif ($DiskPercent -gt 80) {
    Write-Log "[$DATE] 🟡 WARNING: Disk > 80%"
}

# 4. NTP Check
Write-Log "[$DATE] Checking NTP sync..."
$NtpStatus = timedatectl status 2>$null
if ($NtpStatus -match "NTP synchronized: yes") {
    Write-Log "[$DATE] ✅ NTP synchronized"
} else {
    Write-Log "[$DATE] ⚠️ NTP not synchronized"
}

# 5. OpenClaw Gateway Status
Write-Log "[$DATE] Checking OpenClaw Gateway..."
$ServiceStatus = systemctl is-active openclaw-gateway 2>$null
if ($ServiceStatus -eq "active") {
    Write-Log "[$DATE] ✅ OpenClaw Gateway running"
} else {
    Write-Log "[$DATE] 🔴 OpenClaw Gateway NOT running!"
    try {
        systemctl restart openclaw-gateway
    } catch {}
}

# 6. Load Average
$LOAD = (uptime)[0].Split(":")[-1].Trim().Split(",")[0]
Write-Log "[$DATE] Load Average: $LOAD"

Write-Log "[$DATE] === Maintenance Complete ==="
Write-Log ""
