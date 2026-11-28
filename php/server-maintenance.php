<?php
// abstraction-provenance: {"artifact_sha256": "8184f45b19d4cd5a3c741d82129490b91790de6b33f277225b17ce143511f5fe", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "php"}
// server-maintenance.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
// auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Server Maintenance Script
// RAM: 8GB, Uhr: Europe/Berlin

$logFile = "/var/log/server-maintenance.log";
$date = date('Y-m-d H:i:s');
$host = gethostname();

// Farben für Terminal (werden in der Log-Datei nicht verwendet)
$RED = "\033[0;31m";
$GREEN = "\033[0;32m";
$YELLOW = "\033[1;33m";
$NC = "\033[0m";

logMessage("[$date] === Server Maintenance Check ===");

// 1. APT Update Check
logMessage("[$date] Checking for updates...");
exec("apt update -qq 2>&1", $updateOutput, $updateResult);
$updateLines = array_slice($updateOutput, -5);
foreach ($updateLines as $line) {
    logMessage($line);
}
exec("apt list --upgradable 2>/dev/null | wc -l", $upgradesCount);
$updates = (int)trim($upgradesCount[0]);
if ($updates > 1) {
    logMessage("[$date] ⚠️ $updates packages can be upgraded");
}

// 2. RAM Check (8GB total)
logMessage("[$date] Checking RAM usage...");
$ramTotal = 8192; // 8GB in MB
exec("free -m | awk '/^Mem:/{print \$3}'", $ramUsedOutput);
$ramUsed = (int)trim($ramUsedOutput[0]);
$ramPercent = intval($ramUsed * 100 / $ramTotal);
logMessage("[$date] RAM: {$ramUsed}MB / {$ramTotal}MB ({$ramPercent}%)");
if ($ramPercent > 90) {
    logMessage("[$date] 🔴 WARNING: RAM usage > 90%!");
} elseif ($ramPercent > 80) {
    logMessage("[$date] 🟡 WARNING: RAM usage > 80%");
}

// 3. Disk Space Check
logMessage("[$date] Checking disk space...");
exec("df -h / | tail -1", $diskOutput);
$diskInfo = trim($diskOutput[0]);
$diskParts = preg_split('/\s+/', $diskInfo);
$used = $diskParts[2];
$total = $diskParts[1];
$usage = $diskParts[4];
logMessage("[$date] Disk: $used / $total ($usage used)");
$diskPercent = intval(str_replace('%', '', $usage));
if ($diskPercent > 90) {
    logMessage("[$date] 🔴 WARNING: Disk > 90%!");
} elseif ($diskPercent > 80) {
    logMessage("[$date] 🟡 WARNING: Disk > 80%");
}

// 4. NTP Check
logMessage("[$date] Checking NTP sync...");
exec("timedatectl status", $ntpOutput);
$ntpSynced = false;
foreach ($ntpOutput as $line) {
    if (strpos($line, "NTP synchronized: yes") !== false) {
        $ntpSynced = true;
        break;
    }
}
if ($ntpSynced) {
    logMessage("[$date] ✅ NTP synchronized");
} else {
    logMessage("[$date] ⚠️ NTP not synchronized");
}

// 5. OpenClaw Gateway Status
logMessage("[$date] Checking OpenClaw Gateway...");
exec("systemctl is-active --quiet openclaw-gateway", $gatewayOutput, $gatewayStatus);
if ($gatewayStatus === 0) {
    logMessage("[$date] ✅ OpenClaw Gateway running");
} else {
    logMessage("[$date] 🔴 OpenClaw Gateway NOT running!");
    exec("systemctl restart openclaw-gateway");
}

// 6. Load Average
exec("uptime", $uptimeOutput);
$uptimeLine = trim(implode(' ', $uptimeOutput));
preg_match('/load average: ([\d\.]+)/', $uptimeLine, $matches);
$load = isset($matches[1]) ? $matches[1] : "unknown";
logMessage("[$date] Load Average: $load");

logMessage("[$date] === Maintenance Complete ===");
logMessage("");

function logMessage($message) {
    global $logFile;
    file_put_contents($logFile, $message . PHP_EOL, FILE_APPEND | LOCK_EX);
    echo $message . PHP_EOL;
}

?>
