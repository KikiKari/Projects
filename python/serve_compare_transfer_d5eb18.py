#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "edbe6711e882c0d1eaba93588fe797bd6c141bfedc3cf3882930707b759028a5", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "python"}
# serve_compare_transfer.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import subprocess
import http.server
import socketserver
from pathlib import Path

COMPARE_DIR = Path("/home/openclaw/.openclaw/workspace/vscode/compare")
TRANSFER_DIR = Path("/home/openclaw/.openclaw/workspace/vscode/compare/transfer")
HOST_IP = "152.53.145.65"
PORT = "80"
SELF_PATH = Path(__file__).resolve()

# Finde alle Dateien im Vergleichsverzeichnis, aber nicht das Skript selbst
files = [
    f for f in COMPARE_DIR.iterdir()
    if f.is_file() and f != SELF_PATH
]
files.sort()

if not files:
    print(f"Keine Dateien in {COMPARE_DIR} gefunden.")
    sys.exit(1)

print()
print(f"Bereitgestellte Dateien aus {COMPARE_DIR}:")
for src in files:
    print(f"- {src.name}")

print()
print(f"Copy/Paste auf anderem Gateway (Download nach {TRANSFER_DIR}):")
for src in files:
    file = src.name
    print(f"curl -fL --retry 3 --connect-timeout 10 -o {TRANSFER_DIR}/{file} http://{HOST_IP}:{PORT}/{file}")

print()
print(f"Server auf Port {PORT} aktiv. Beenden mit STRG+C.")
print()

# Wechsle ins Verzeichnis und starte HTTP-Server
os.chdir(COMPARE_DIR)

handler = http.server.SimpleHTTPRequestHandler
with socketserver.TCPServer(("0.0.0.0", int(PORT)), handler) as httpd:
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nServer gestoppt.")
        sys.exit(0)
