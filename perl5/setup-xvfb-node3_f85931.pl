#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "ec46196944bec84561c82b20864a78d96c4577f715980ca6f72c907e70c880a2", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "perl5"}
# setup-xvfb-node3.sh — portiert nach perl5
# Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
# auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

print "=== Xvfb + Chromium Setup für Node 3 ===\n";
print "=== Entferne altes VNC-Setup ===\n";

# Altes VNC stoppen & entfernen (falls vorhanden)
system("sudo systemctl stop vncserver@* 2>/dev/null") == 0 or print "Warning: Failed to stop vncserver\n";
system("sudo systemctl disable vncserver@* 2>/dev/null") == 0 or print "Warning: Failed to disable vncserver\n";
system("sudo apt-get remove -y tightvncserver tigervnc-standalone-server 2>/dev/null") == 0 or print "Warning: Failed to remove VNC packages\n";
system("sudo rm -rf ~/.vnc /tmp/.X11-unix/X* 2>/dev/null") == 0 or print "Warning: Failed to remove VNC files\n";

print "=== Installiere Xvfb + Chromium ===\n";

# Update & Install
system("sudo apt-get update");
system("sudo apt-get install -y xvfb chromium chromium-driver fonts-liberation libappindicator3-1 libasound2 libatk-bridge2.0-0 libatk1.0-0 libcups2 libgtk-3-0 libnspr4 libnss3 libxss1 xdg-utils");

# Xvfb Systemd Service erstellen
open(my $fh, '>', '/etc/systemd/system/xvfb.service') or die "Could not open file '/etc/systemd/system/xvfb.service' $!";
print $fh <<'EOF';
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
EOF
close $fh;

# Service aktivieren
system("sudo systemctl daemon-reload");
system("sudo systemctl enable xvfb");
system("sudo systemctl start xvfb");

print "=== Xvfb läuft auf DISPLAY :99 ===\n";
print "Chromium Version:\n";
system("chromium --version") == 0 or print "Chromium nicht gefunden\n";

print "=== Setup abgeschlossen ===\n";
print "=== Altes VNC-Setup wurde entfernt ===\n";
