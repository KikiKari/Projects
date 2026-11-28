#!/usr/bin/tclsh
# abstraction-provenance: {"artifact_sha256": "7416bfb045769651ecfe60cc3234c4f284c53a81ab9c4d94850518b38bcc4b2f", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "tcl"}
# setup-xvfb-node3.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
# auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Xvfb Setup für Node 3 (xNetX VPS)
# Erstellt: 2026-04-09
# Hinweis: Altes VNC-Setup wird entfernt

puts "=== Xvfb + Chromium Setup für Node 3 ==="
puts "=== Entferne altes VNC-Setup ==="

# Altes VNC stoppen & entfernen (falls vorhanden)
catch {exec sudo systemctl stop vncserver@*}
catch {exec sudo systemctl disable vncserver@*}
catch {exec sudo apt-get remove -y tightvncserver tigervnc-standalone-server}
catch {exec sudo rm -rf ~/.vnc /tmp/.X11-unix/X*}

puts "=== Installiere Xvfb + Chromium ==="

# Update & Install
exec sudo apt-get update
exec sudo apt-get install -y \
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
    xdg-utils

# Xvfb Systemd Service erstellen
set serviceFile "/etc/systemd/system/xvfb.service"
set serviceContent {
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
}

# Schreibe den Service-Inhalt in die Datei
if {[catch {open "|sudo tee $serviceFile" w} fd]} {
    error "Konnte Service-Datei nicht erstellen: $fd"
}
puts $fd $serviceContent
close $fd

# Service aktivieren
exec sudo systemctl daemon-reload
exec sudo systemctl enable xvfb
exec sudo systemctl start xvfb

puts "=== Xvfb läuft auf DISPLAY :99 ==="
puts "Chromium Version:"
if {[catch {exec chromium --version} version]} {
    puts "Chromium nicht gefunden"
} else {
    puts $version
}

puts "=== Setup abgeschlossen ==="
puts "=== Altes VNC-Setup wurde entfernt ==="
