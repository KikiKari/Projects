#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "9d8ba5e1cc1033a021c558097cedcc4c6243b42ae52c43de35e99c34eeb178ad", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "python"}
# sandbox-vpn.sh — portiert nach python
# Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import subprocess
import time
import re

def log(message):
    print(f'[sandbox-vpn] {message}')

def read_auth_key():
    """Liest den TAILSCALE_AUTH_KEY aus .env (ohne die gesamte .env zu sourcen)"""
    env_file = '.env'
    if not os.path.exists(env_file):
        return ""
    
    with open(env_file, 'r') as f:
        for line in f:
            match = re.match(r'^TAILSCALE_AUTH_KEY="(.*)"', line.strip())
            if match:
                return match.group(1)
    return ""

def is_command_available(command):
    """Prüft, ob ein Kommando verfügbar ist"""
    try:
        subprocess.run(['which', command], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        return True
    except subprocess.CalledProcessError:
        return False

def run_command(command, check=True, capture_output=False):
    """Führt ein Shell-Kommando aus"""
    try:
        result = subprocess.run(command, shell=True, check=check, stdout=subprocess.PIPE if capture_output else None, stderr=subprocess.PIPE if capture_output else None, text=True)
        return result.stdout.strip() if capture_output else None
    except subprocess.CalledProcessError:
        if check:
            raise
        return None

def main():
    # Arbeitsverzeichnis wechseln
    script_dir = os.path.dirname(os.path.abspath(__file__))
    os.chdir(os.path.join(script_dir, '..'))

    # Auth-Key aus .env lesen
    key = read_auth_key()
    if not key:
        log("kein TAILSCALE_AUTH_KEY in .env — überspringe VPN")
        sys.exit(0)

    # Tailscale installieren, falls nicht vorhanden
    if not is_command_available('tailscale'):
        log("installiere Tailscale …")
        try:
            subprocess.run("curl -fsSL https://tailscale.com/install.sh | sh", shell=True, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except subprocess.CalledProcessError:
            log("WARNUNG: Tailscale-Install fehlgeschlagen")
            sys.exit(0)

    # tailscaled im userspace-Modus starten
    try:
        run_command('tailscale status', check=True)
    except subprocess.CalledProcessError:
        log("starte tailscaled (userspace, SOCKS5 localhost:1055) …")
        os.makedirs('/var/lib/tailscale', exist_ok=True)
        
        # Starte tailscaled im Hintergrund
        with open('/tmp/tailscaled.log', 'w') as logfile:
            subprocess.Popen([
                'tailscaled',
                '--tun=userspace-networking',
                '--socks5-server=localhost:1055',
                '--outbound-http-proxy-listen=localhost:1056',
                '--statedir=/var/lib/tailscale'
            ], stdout=logfile, stderr=logfile)
        
        time.sleep(4)

    # Ins Tailnet, mit Tailscale-SSH aktiviert
    try:
        status_output = run_command('tailscale status 2>/dev/null', capture_output=True)
        if 'claude-sandbox' not in status_output:
            log("tailscale up (hostname=claude-sandbox, --ssh) …")
            run_command(f'tailscale up --authkey="{key}" --hostname=claude-sandbox --ssh --accept-routes', check=True)
        else:
            run_command('tailscale set --ssh', check=False)
    except subprocess.CalledProcessError:
        log("WARNUNG: tailscale up fehlgeschlagen")

    # Status anzeigen
    try:
        run_command('tailscale status', check=True)
        ip_output = run_command('tailscale ip -4 2>/dev/null', capture_output=True)
        ip = ip_output.split('\n')[0] if ip_output else "?"
        log(f"im Tailnet: claude-sandbox {ip} · SSH aktiv · SOCKS5 localhost:1055")
    except subprocess.CalledProcessError:
        pass

    sys.exit(0)

if __name__ == '__main__':
    main()
