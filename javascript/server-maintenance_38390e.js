#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "c06c983bc0164c7dcc5292ebef3c34c04037c453107d59f960438dba15ba929b", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "javascript"}
// server-maintenance.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
// auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Server Maintenance Script
// RAM: 8GB, Uhr: Europe/Berlin

const fs = require('fs');
const { execSync } = require('child_process');

const LOG_FILE = "/var/log/server-maintenance.log";
const DATE = new Date().toLocaleString("en-GB", { timeZone: "Europe/Berlin" });
const HOST = require('os').hostname();

// Farben für Terminal
const RED = '\x1b[31m';
const GREEN = '\x1b[32m';
const YELLOW = '\x1b[33m';
const NC = '\x1b[0m';

function log(message) {
    const logMessage = `[${DATE}] ${message}`;
    console.log(logMessage);
    fs.appendFileSync(LOG_FILE, logMessage + '\n');
}

log("=== Server Maintenance Check ===");

// 1. APT Update Check
log("Checking for updates...");
try {
    const aptUpdateOutput = execSync('apt update -qq 2>&1', { encoding: 'utf-8' });
    const lastLines = aptUpdateOutput.split('\n').slice(-6).join('\n');
    log(lastLines);
    
    const upgradablePackages = execSync('apt list --upgradable 2>/dev/null', { encoding: 'utf-8' });
    const UPDATES = upgradablePackages.trim() ? upgradablePackages.split('\n').length - 1 : 0;
    
    if (UPDATES > 0) {
        log(`⚠️ ${UPDATES} packages can be upgraded`);
    }
} catch (error) {
    log(`Error checking for updates: ${error.message}`);
}

// 2. RAM Check (8GB total)
log("Checking RAM usage...");
const RAM_TOTAL = 8192; // 8GB in MB
const freeOutput = execSync('free -m', { encoding: 'utf-8' });
const memLine = freeOutput.split('\n')[1];
const RAM_USED = parseInt(memLine.split(/\s+/)[2]);
const RAM_PERCENT = Math.round((RAM_USED / RAM_TOTAL) * 100);

log(`RAM: ${RAM_USED}MB / ${RAM_TOTAL}MB (${RAM_PERCENT}%)`);

if (RAM_PERCENT > 90) {
    log("🔴 WARNING: RAM usage > 90%!");
} else if (RAM_PERCENT > 80) {
    log("🟡 WARNING: RAM usage > 80%");
}

// 3. Disk Space Check
log("Checking disk space...");
const dfOutput = execSync('df -h /', { encoding: 'utf-8' });
const diskInfo = dfOutput.split('\n')[1].split(/\s+/);
const diskUsed = diskInfo[2];
const diskTotal = diskInfo[1];
const DISK_PERCENT = parseInt(diskInfo[4]);

log(`Disk: ${diskUsed} / ${diskTotal} (${DISK_PERCENT}% used)`);

if (DISK_PERCENT > 90) {
    log("🔴 WARNING: Disk > 90%!");
} else if (DISK_PERCENT > 80) {
    log("🟡 WARNING: Disk > 80%");
}

// 4. NTP Check
log("Checking NTP sync...");
try {
    const ntpStatus = execSync('timedatectl status', { encoding: 'utf-8' });
    if (ntpStatus.includes("NTP synchronized: yes")) {
        log("✅ NTP synchronized");
    } else {
        log("⚠️ NTP not synchronized");
    }
} catch (error) {
    log(`Error checking NTP status: ${error.message}`);
}

// 5. OpenClaw Gateway Status
log("Checking OpenClaw Gateway...");
try {
    execSync('systemctl is-active --quiet openclaw-gateway');
    log("✅ OpenClaw Gateway running");
} catch (error) {
    log("🔴 OpenClaw Gateway NOT running!");
    try {
        execSync('systemctl restart openclaw-gateway');
    } catch (restartError) {
        log(`Failed to restart OpenClaw Gateway: ${restartError.message}`);
    }
}

// 6. Load Average
const uptimeOutput = execSync('uptime', { encoding: 'utf-8' });
const LOAD = uptimeOutput.split('load average:')[1].trim().split(',')[0].replace(',', '');
log(`Load Average: ${LOAD}`);

log("=== Maintenance Complete ===\n");
