#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "d6e39e747496a13ba08588cbcaaddd9a669afa7a0c66ec9bc13ff4e4a4be3f9f", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "javascript"}
// setup-xvfb-node3.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Xvfb Setup für Node 3 (xNetX VPS)
// Erstellt: 2026-04-09
// Hinweis: Altes VNC-Setup wird entfernt

import { execSync } from 'child_process';
import fs from 'fs';
import path from 'path';

function runCommand(command, ignoreErrors = false) {
    try {
        console.log(`Ausführe: ${command}`);
        const result = execSync(command, { encoding: 'utf8' });
        console.log(result);
        return result;
    } catch (error) {
        if (ignoreErrors) {
            console.log(`Befehl fehlgeschlagen (ignoriert): ${command}`);
            return '';
        } else {
            throw error;
        }
    }
}

console.log("=== Xvfb + Chromium Setup für Node 3 ===");
console.log("=== Entferne altes VNC-Setup ===");

// Altes VNC stoppen & entfernen (falls vorhanden)
try {
    runCommand('sudo systemctl stop vncserver@*', true);
} catch (e) {}

try {
    runCommand('sudo systemctl disable vncserver@*', true);
} catch (e) {}

try {
    runCommand('sudo apt-get remove -y tightvncserver tigervnc-standalone-server', true);
} catch (e) {}

try {
    runCommand('sudo rm -rf ~/.vnc /tmp/.X11-unix/X*', true);
} catch (e) {}

console.log("=== Installiere Xvfb + Chromium ===");

// Update & Install
runCommand('sudo apt-get update');
runCommand(`sudo apt-get install -y \
    xvfb \
    chromium \
    chromium-driver \
    fonts-liberation \
    libappindicator3-1 \
    libasound2 \
    libatk-bridge2.0-0 \
    libatk1.0-0 \
    libcups2 \
    libgtk-3-0 \
    libnspr4 \
    libnss3 \
    libxss1 \
    xdg-utils`);

// Xvfb Systemd Service erstellen
const serviceContent = `[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target`;

const servicePath = '/etc/systemd/system/xvfb.service';
try {
    fs.writeFileSync(servicePath, serviceContent);
    console.log(`Service-Datei erstellt: ${servicePath}`);
} catch (error) {
    console.error(`Fehler beim Erstellen der Service-Datei: ${error.message}`);
    process.exit(1);
}

// Service aktivieren
runCommand('sudo systemctl daemon-reload');
runCommand('sudo systemctl enable xvfb');
runCommand('sudo systemctl start xvfb');

console.log("=== Xvfb läuft auf DISPLAY :99 ===");
console.log("Chromium Version:");

try {
    runCommand('chromium --version');
} catch (e) {
    console.log("Chromium nicht gefunden");
}

console.log("=== Setup abgeschlossen ===");
console.log("=== Altes VNC-Setup wurde entfernt ===");
