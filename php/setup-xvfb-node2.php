<?php
// abstraction-provenance: {"artifact_sha256": "c1ed366115c93d1443dd675e47de3dc725e64be1706e89ba2aa38d532bcf2cb3", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "php"}
// setup-xvfb-node2.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Xvfb Setup für Node 2 (Netcup VPS)
// Erstellt: 2026-04-09

echo "=== Xvfb + Chromium Setup für Node 2 ===\n";

// Update & Install
exec('sudo apt-get update', $output, $returnCode);
if ($returnCode !== 0) {
    die("Fehler beim Aktualisieren der Paketliste\n");
}

$packages = [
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

$packageList = implode(' ', $packages);
exec("sudo apt-get install -y $packageList", $output, $returnCode);
if ($returnCode !== 0) {
    die("Fehler beim Installieren der Pakete\n");
}

// Xvfb Systemd Service erstellen
$xvfbService = <<<EOF
[Unit]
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
EOF;

file_put_contents('/tmp/xvfb.service', $xvfbService);
exec('sudo mv /tmp/xvfb.service /etc/systemd/system/xvfb.service', $output, $returnCode);
if ($returnCode !== 0) {
    die("Fehler beim Erstellen der Xvfb Service-Datei\n");
}

// Service aktivieren
exec('sudo systemctl daemon-reload', $output, $returnCode);
if ($returnCode !== 0) {
    die("Fehler beim Neuladen des Systemd-Daemons\n");
}

exec('sudo systemctl enable xvfb', $output, $returnCode);
if ($returnCode !== 0) {
    die("Fehler beim Aktivieren des Xvfb-Services\n");
}

exec('sudo systemctl start xvfb', $output, $returnCode);
if ($returnCode !== 0) {
    die("Fehler beim Starten des Xvfb-Services\n");
}

echo "=== Xvfb läuft auf DISPLAY :99 ===\n";
echo "Chromium Version:\n";

exec('chromium-browser --version', $chromiumVersion, $returnCode);
if ($returnCode === 0) {
    echo implode("\n", $chromiumVersion) . "\n";
} else {
    echo "Chromium nicht gefunden\n";
}

echo "=== Setup abgeschlossen ===\n";
?>
