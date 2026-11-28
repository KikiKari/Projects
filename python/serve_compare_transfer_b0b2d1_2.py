#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "41ae2ed569eec95a78ef34db970c34bbad54a8652d7a60772822157d837aa5a1", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "python"}
# serve_compare_transfer.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import subprocess
import argparse
from pathlib import Path
from http.server import HTTPServer, SimpleHTTPRequestHandler
import socket

# Konfiguration
COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare"
TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
HOST_IP = "89.58.15.220"
PORT = 80
SELF_PATH = os.path.realpath(__file__)

def get_files(compare_dir):
    """Finde alle Dateien im Vergleichsverzeichnis außer dem Skript selbst"""
    files = []
    compare_path = Path(compare_dir)
    
    if compare_path.exists():
        for item in compare_path.iterdir():
            # Überprüfe ob es eine Datei ist und nicht das aktuelle Skript
            if item.is_file() and str(item) != SELF_PATH:
                files.append(item)
    
    # Sortiere die Dateien alphabetisch
    files.sort()
    return files

def print_files(files):
    """Zeige die bereitgestellten Dateien an"""
    print()
    print(f"Bereitgestellte Dateien aus {COMPARE_DIR}:")
    for src in files:
        print(f"- {src.name}")

def print_download_commands(files):
    """Zeige die Download-Befehle für den Transfer an"""
    print()
    print(f"Copy/Paste auf anderem Gateway (Download nach {TRANSFER_DIR}):")
    for src in files:
        file_name = src.name
        print(f"curl -fL --retry 3 --connect-timeout 10 -o {TRANSFER_DIR}/{file_name} http://{HOST_IP}:{PORT}/{file_name}")

def start_server(port):
    """Starte den HTTP-Server"""
    print()
    print(f"Server auf Port {port} aktiv. Beenden mit STRG+C.")
    print()
    
    os.chdir(COMPARE_DIR)
    
    # Erstelle einen HTTP-Server, der auf allen Interfaces lauscht
    server_address = ('0.0.0.0', port)
    httpd = HTTPServer(server_address, SimpleHTTPRequestHandler)
    
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nServer gestoppt.")
        sys.exit(0)

def main():
    # Argument Parser für den Port (optional)
    parser = argparse.ArgumentParser(description='Serve and transfer comparison files')
    parser.add_argument('--port', type=int, default=PORT, help='Port number to use (default: 80)')
    args = parser.parse_args()
    
    # Hole die Dateien
    files = get_files(COMPARE_DIR)
    
    # Überprüfe ob Dateien vorhanden sind
    if len(files) == 0:
        print(f"Keine Dateien in {COMPARE_DIR} gefunden.")
        sys.exit(1)
    
    # Zeige Dateien und Download-Befehle an
    print_files(files)
    print_download_commands(files)
    
    # Starte den Server
    start_server(args.port)

if __name__ == "__main__":
    main()
