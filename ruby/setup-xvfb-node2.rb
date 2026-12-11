#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "8a7507ba913f6171e9fe3b1fe347d0d978f969431697cc54c539205b172be277", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "ruby"}
# setup-xvfb-node2.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
# auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

# Xvfb Setup für Node 2 (Netcup VPS)
# Erstellt: 2026-04-09

# Entspricht "set -e": bei Fehler wird abgebrochen
def run(*cmd)
  return true if system(*cmd)
  abort("Fehlgeschlagen: #{cmd.join(' ')}")
end

puts "=== Xvfb + Chromium Setup für Node 2 ==="

# Update & Install
run("sudo", "apt-get", "update")
run("sudo", "apt-get", "install", "-y",
    "xvfb",
    "chromium-browser",
    "chromium-chromedriver",
    "fonts-liberation",
    "libappindicator3-1",
    "libasound2",
    "libatk-bridge2.0-0",
    "libatk1.0-0",
    "libcups2",
    "libgtk-3-0",
    "libnspr4",
    "libnss3",
    "libxss1",
    "xdg-utils")

# Xvfb Systemd Service erstellen
service_unit = <<~'EOF'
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
EOF

IO.popen(["sudo", "tee", "/etc/systemd/system/xvfb.service"], "w") do |io|
  io.write(service_unit)
end
abort("Fehlgeschlagen: sudo tee /etc/systemd/system/xvfb.service") unless $?.success?

# Service aktivieren
run("sudo", "systemctl", "daemon-reload")
run("sudo", "systemctl", "enable", "xvfb")
run("sudo", "systemctl", "start", "xvfb")

puts "=== Xvfb läuft auf DISPLAY :99 ==="
puts "Chromium Version:"
puts "Chromium nicht gefunden" unless system("chromium-browser", "--version")

puts "=== Setup abgeschlossen ==="
