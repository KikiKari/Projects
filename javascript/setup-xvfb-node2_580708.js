#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "5f9def2b367d63bf22bd86127df72a294a60bf62ba9f4b7f808d9de9f0d6ccad", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "javascript"}
// setup-xvfb-node2.sh — portiert nach javascript
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Xvfb Setup für Node 2 (Netcup VPS)
// Erstellt: 2026-04-09

import { execSync } from 'child_process';
import { writeFileSync } from 'fs';

console.log('=== Xvfb + Chromium Setup für Node 2 ===');

try {
  // Update & Install
  execSync('sudo apt-get update', { stdio: 'inherit' });
  
  const packages = [
    'xvfb',
    'chromium-browser',
    'chromium-chromedriver',
    'fonts-liberation',
    'libappindicator3-1',
    'libasound2',
    'libatk-bridge2.0-0',
    'libatk1.0-0',
    'libcups2',
    'libgtk-3-0',
    'libnspr4',
    'libnss3',
    'libxss1',
    'xdg-utils'
  ];
  
  execSync(`sudo apt-get install -y ${packages.join(' ')}`, { stdio: 'inherit' });

  // Xvfb Systemd Service erstellen
  const serviceContent = `[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=openclaw
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
`;

  writeFileSync('/etc/systemd/system/xvfb.service', serviceContent);

  // Service aktivieren
  execSync('sudo systemctl daemon-reload', { stdio: 'inherit' });
  execSync('sudo systemctl enable xvfb', { stdio: 'inherit' });
  execSync('sudo systemctl start xvfb', { stdio: 'inherit' });

  console.log('=== Xvfb läuft auf DISPLAY :99 ===');
  console.log('Chromium Version:');

  try {
    execSync('chromium-browser --version', { stdio: 'inherit' });
  } catch (error) {
    console.log('Chromium nicht gefunden');
  }

  console.log('=== Setup abgeschlossen ===');

} catch (error) {
  console.error('Fehler beim Setup:', error.message);
  process.exit(1);
}
