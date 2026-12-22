#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "fec5a1b2319ccb29a9009ce744337b79dce3452d15fd7996c8f3c170cfb05dd5", "source_sha256": "8cb73cb9ea3a2ccee09205fcea5d8d2e1f29c369b21a3dfcf948b8029436a339", "target_language": "powershell"}
# node_health.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/node-health-monitor/scripts/node_health.py
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

<#
.SYNOPSIS
    Node Health Monitor - Multi-Node Gesundheitsüberwachung
.DESCRIPTION
    Überwacht Erreichbarkeit, SSH-Zugang und Systemmetriken mehrerer Nodes.
#>

param(
    [Parameter()]
    [ValidateSet('all', 'node1', 'node2', 'node3', 'node5')]
    [string]$Node = 'all',

    [Parameter()]
    [ValidateSet('ping', 'ssh', 'metrics', 'all')]
    [string]$Check = 'all',

    [Parameter()]
    [switch]$Alert
)

# Konfiguration
$WORKSPACE = "/home/openclaw/.openclaw/workspace"
$HEALTH_DB = Join-Path $WORKSPACE "db/health.db"
$LOG_FILE = Join-Path $WORKSPACE "logs/node-health.log"

# Node-Definitionen
$NODES = @{
    node1 = @{
        name      = "Gateway"
        host      = "localhost"
        user      = "openclaw"
        critical  = $true
    }
    node2 = @{
        name      = "Worker"
        host      = "100.92.155.34"
        user      = "root"
        ssh_key   = "~/.ssh/id_rsa"
    }
    node3 = @{
        name           = "Relay"
        host           = "185.242.xxx.xxx"
        user           = "root"
        disk_warning   = 85
    }
    node5 = @{
        name     = "Redmi"
        host     = "192.168.1.x"
        user     = "openclaw"
        optional = $true
    }
}

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet('INFO','WARN','ERROR')]
        [string]$Level = "INFO"
    )
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = "[$timestamp] [$Level] $Message"
    Write-Host $entry
    $logDir = Split-Path $LOG_FILE -Parent
    if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
    Add-Content -Path $LOG_FILE -Value $entry -Encoding utf8
}

function Test-Ping {
    param(
        [string]$Host,
        [int]$Timeout = 5
    )
    try {
        $result = Test-Connection -ComputerName $Host -Count 1 -TimeoutSeconds $Timeout -Quiet -ErrorAction Stop
        return $result
    }
    catch {
        return $false
    }
}

function Test-SSH {
    param(
        [hashtable]$NodeConfig
    )
    $host = $NodeConfig.host
    $user = $NodeConfig.GetValueOrDefault("user", "root")
    $sshKey = $NodeConfig.GetValueOrDefault("ssh_key", $null)

    $cmd = @("ssh", "-o", "ConnectTimeout=10", "-o", "BatchMode=yes")
    if ($sshKey) { $cmd += "-i", $sshKey }
    $cmd += "$user@$host", 'echo "OK"'

    try {
        $result = & $cmd 2>&1
        return ($LASTEXITCODE -eq 0) -and ($result -like "*OK*")
    }
    catch {
        return $false
    }
}

function Get-NodeMetrics {
    param(
        [hashtable]$NodeConfig
    )
    $host = $NodeConfig.host
    $user = $NodeConfig.GetValueOrDefault("user", "root")

    $metrics = @{
        timestamp       = (Get-Date).ToString("o")
        available       = $false
        cpu             = $null
        ram             = $null
        disk            = $null
        load            = $null
        gateway_status  = $null
    }

    $sshCmd = @"
ssh -o ConnectTimeout=10 $user@$host '
    # CPU
    echo "CPU:$(top -bn1 | grep "Cpu(s)" | awk "{print \\$2}" | cut -d"%" -f1)"

    # RAM
    echo "RAM:$(free | grep Mem | awk "{print (\\$3/\\$2) * 100.0}")"

    # Disk
    echo "DISK:$(df -h / | tail -1 | awk "{print \\$5}" | tr -d "%")"

    # Load
    echo "LOAD:$(uptime | awk -F"load average:" "{print \\$2}" | awk "{print \\$1}" | tr -d ",")"

    # Gateway Status
    if command -v openclaw >/dev/null 2>&1; then
        systemctl is-active openclaw-gateway 2>/dev/null || echo "GATEWAY:inactive"
    fi
'
"@

    try {
        $result = Invoke-Expression $sshCmd -ErrorAction Stop
        $exitCode = $LASTEXITCODE

        if ($exitCode -eq 0) {
            $metrics.available = $true
            foreach ($line in $result -split "`n") {
                $line = $line.Trim()
                if ($line -match '^([^:]+):(.+)$') {
                    $key = $matches[1]
                    $value = $matches[2]
                    switch ($key) {
                        "CPU"    { $metrics.cpu = [double]$value }
                        "RAM"    { $metrics.ram = [double]$value }
                        "DISK"   { $metrics.disk = [int]$value }
                        "LOAD"   { $metrics.load = [double]$value }
                        "GATEWAY" { $metrics.gateway_status = $value }
                    }
                }
            }
        }
    }
    catch {
        if ($_.Exception.GetType().Name -eq "TimeoutException") {
            Write-Log "SSH timeout for $($NodeConfig.name)" "WARN"
        }
        else {
            Write-Log "Error checking $($NodeConfig.name): $($_.Exception.Message)" "ERROR"
        }
    }

    return $metrics
}

function Check-Alerts {
    param(
        [string]$NodeId,
        [hashtable]$NodeConfig,
        [hashtable]$Metrics
    )
    $alerts = @()

    if (-not $Metrics.available) {
        if (-not $NodeConfig.GetValueOrDefault("optional", $false)) {
            $alerts += @{
                level   = "CRITICAL"
                message = "Node $($NodeConfig.name) nicht erreichbar!"
            }
        }
    }
    else {
        if ($Metrics.cpu -and $Metrics.cpu -gt 90) {
            $alerts += @{
                level   = "WARNING"
                message = "Node $($NodeConfig.name): CPU bei $("{0:F1}" -f $Metrics.cpu)%"
            }
        }

        if ($Metrics.ram -and $Metrics.ram -gt 90) {
            $alerts += @{
                level   = "WARNING"
                message = "Node $($NodeConfig.name): RAM bei $("{0:F1}" -f $Metrics.ram)%"
            }
        }

        $diskThreshold = $NodeConfig.GetValueOrDefault("disk_warning", 85)
        if ($Metrics.disk -and $Metrics.disk -gt $diskThreshold) {
            $level = if ($Metrics.disk -gt 95) { "CRITICAL" } else { "WARNING" }
            $alerts += @{
                level   = $level
                message = "Node $($NodeConfig.name): Disk bei $($Metrics.disk)%"
            }
        }

        if ($NodeConfig.GetValueOrDefault("critical", $false) -and $Metrics.gateway_status -eq "inactive") {
            $alerts += @{
                level   = "CRITICAL"
                message = "Node $($NodeConfig.name): OpenClaw Gateway nicht aktiv!"
            }
        }
    }

    return $alerts
}

function Send-Alert {
    param(
        [hashtable]$Alert
    )
    try {
        $scriptPath = Join-Path $WORKSPACE "skills/channel-status-agent/scripts/channel_status.py"
        & python3 $scriptPath --type alert --message "$($Alert.level): $($Alert.message)"
        Write-Log "Alert sent: $($Alert.message)"
    }
    catch {
        Write-Log "Failed to send alert: $($_.Exception.Message)" "ERROR"
    }
}

# Hauptlogik
$nodesToCheck = if ($Node -eq 'all') { $NODES.GetEnumerator() } else { @(,$NODES[$Node]) }

$allAlerts = @()

foreach ($kvp in $nodesToCheck) {
    $nodeId = $kvp.Key
    $nodeConfig = $kvp.Value
    Write-Log "Checking $($nodeConfig.name) ($nodeId)"

    if ($Check -in @('ping', 'all') -and $nodeConfig.host -ne 'localhost') {
        $pingOk = Test-Ping -Host $nodeConfig.host
        Write-Log "  Ping: $(if ($pingOk) { 'OK' } else { 'FAILED' })"
    }

    if ($Check -in @('ssh', 'all')) {
        $sshOk = Test-SSH -NodeConfig $nodeConfig
        Write-Log "  SSH: $(if ($sshOk) { 'OK' } else { 'FAILED' })"
    }

    if ($Check -in @('metrics', 'all')) {
        $metrics = Get-NodeMetrics -NodeConfig $nodeConfig

        if ($metrics.available) {
            Write-Log "  CPU: $(if ($metrics.cpu) { "{0:F1}%" -f $metrics.cpu } else { 'N/A' })"
            Write-Log "  RAM: $(if ($metrics.ram) { "{0:F1}%" -f $metrics.ram } else { 'N/A' })"
            Write-Log "  Disk: $(if ($metrics.disk) { "$($metrics.disk)%" } else { 'N/A' })"
            Write-Log "  Load: $(if ($metrics.load) { $metrics.load } else { 'N/A' })"
        }
        else {
            Write-Log "  Metrics: UNAVAILABLE"
        }

        $alerts = Check-Alerts -NodeId $nodeId -NodeConfig $nodeConfig -Metrics $metrics
        $allAlerts += $alerts
    }
}

if ($Alert -and $allAlerts.Count -gt 0) {
    Write-Log "`nSending $($allAlerts.Count) alerts..."
    foreach ($alert in $allAlerts) {
        Send-Alert -Alert $alert
    }
}
elseif ($allAlerts.Count -gt 0) {
    Write-Log "`n$($allAlerts.Count) alerts found (use -Alert to send)"
}
else {
    Write-Log "`nAll nodes healthy!"
}
