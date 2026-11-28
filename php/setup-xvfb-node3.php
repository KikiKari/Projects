<?php
// abstraction-provenance: {"artifact_sha256": "374591839751b7340f7131e6cfce5a70417fa7231673440ab170817f9f56762b", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "php"}
// setup-xvfb-node3.sh — portiert nach php
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py
// Xvfb Setup für Node 3 (xNetX VPS)
// Erstellt: 2026-04-09
// Hinweis: Altes VNC-Setup wird entfernt

echo "=== Xvfb + Chromium Setup für Node 3 ===\n";
echo "=== Entferne altes VNC-Setup ===\n";

// Altes VNC stoppen & entfernen (falls vorhanden)
executeCommand("sudo systemctl stop vncserver@* 2>/dev/null || true");
executeCommand("sudo systemctl disable vncserver@* 2>/dev/null || true");
executeCommand("sudo apt-get remove -y tightvncserver tigervnc-standalone-server 2>/dev/null || true");
executeCommand("sudo rm -rf ~/.vnc /tmp/.X11-unix/X* 2>/dev/null || true");

echo "=== Installiere Xvfb + Chromium ===\n";

// Update & Install
executeCommand("sudo apt-get update");
executeCommand("sudo apt-get install -y xvfb chromium chromium-driver fonts-liberation libappindicator3-1 libasound2 libatk-bridge2.0-0 libatk1.0-0 libcups2 libgtk-3-0 libnspr4 libnss3 libxss1 xdg-utils");

// Xvfb Systemd Service erstellen
$xvfbServiceContent = <<<EOF
[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF;

file_put_contents("/tmp/xvfb.service", $xvfbServiceContent);
executeCommand("sudo mv /tmp/xvfb.service /etc/systemd/system/xvfb.service");

// Service aktivieren
executeCommand("sudo systemctl daemon-reload");
executeCommand("sudo systemctl enable xvfb");
executeCommand("sudo systemctl start xvfb");

echo "=== Xvfb läuft auf DISPLAY :99 ===\n";
echo "Chromium Version:\n";
executeCommand("chromium --version || echo 'Chromium nicht gefunden'");

echo "=== Setup abgeschlossen ===\n";
echo "=== Altes VNC-Setup wurde entfernt ===\n";

function executeCommand($command) {
    $output = [];
    $returnCode = 0;
    exec($command, $output, $returnCode);
    
    foreach ($output as $line) {
        echo $line . "\n";
    }
    
    if ($returnCode !== 0 && strpos($command, '|| true') === false) {
        exit($returnCode);
    }
}
?>
