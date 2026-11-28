#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "1bd047e7a2a5b2c99fddd1bed401a45c125f2fad32bd309b4af3654ae203fd4d", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "python"}
# setup-xvfb-node2.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
# auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Xvfb Setup für Node 2 (Netcup VPS)
# Erstellt: 2026-04-09

import subprocess
import sys
import os

def run_command(command):
    """Führt einen Shell-Befehl aus und gibt das Ergebnis zurück"""
    try:
        result = subprocess.run(command, shell=True, check=True, capture_output=True, text=True)
        return result.stdout.strip()
    except subprocess.CalledProcessError as e:
        print(f"Fehler beim Ausführen von '{command}': {e.stderr}", file=sys.stderr)
        return None

def main():
    print("=== Xvfb + Chromium Setup für Node 2 ===")

    # Update & Install
    print("Aktualisiere Paketliste...")
    if run_command("sudo apt-get update") is None:
        sys.exit(1)
    
    packages = [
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
        "xdg-utils"
    ]
    
    install_cmd = "sudo apt-get install -y " + " ".join(packages)
    print("Installiere benötigte Pakete...")
    if run_command(install_cmd) is None:
        sys.exit(1)

    # Xvfb Systemd Service erstellen
    service_content = """[Unit]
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
"""

    service_path = "/etc/systemd/system/xvfb.service"
    print(f"Erstelle Systemd-Service unter {service_path}...")
    
    try:
        with open("/tmp/xvfb_service.tmp", "w") as f:
            f.write(service_content)
        
        if run_command(f"sudo mv /tmp/xvfb_service.tmp {service_path}") is None:
            sys.exit(1)
            
    except Exception as e:
        print(f"Fehler beim Erstellen der Service-Datei: {e}", file=sys.stderr)
        sys.exit(1)

    # Service aktivieren
    print("Lade Systemd neu und aktiviere Xvfb-Service...")
    if run_command("sudo systemctl daemon-reload") is None:
        sys.exit(1)
        
    if run_command("sudo systemctl enable xvfb") is None:
        sys.exit(1)
        
    if run_command("sudo systemctl start xvfb") is None:
        sys.exit(1)

    print("=== Xvfb läuft auf DISPLAY :99 ===")
    
    # Chromium-Version anzeigen
    print("Chromium Version:")
    version_output = run_command("chromium-browser --version")
    if version_output is None:
        print("Chromium nicht gefunden")
    else:
        print(version_output)
        
    print("=== Setup abgeschlossen ===")

if __name__ == "__main__":
    # Prüfe ob Skript als root ausgeführt wird
    if os.geteuid() != 0:
        print("Dieses Skript benötigt Root-Rechte. Bitte mit sudo ausführen.", file=sys.stderr)
        sys.exit(1)
        
    main()
