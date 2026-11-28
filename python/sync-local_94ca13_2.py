#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "8fc26f2e6a9fd9e21d26cdacec3749642ac4ea33593232285be97b68c0b7428b", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "python"}
# sync-local.sh — portiert nach python
# Quelle: shell, Onboarding@main:scripts/sync-local.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import argparse
import subprocess
import time
import os
import sys
from pathlib import Path
from datetime import datetime

def log(message):
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {message}")

def compose(args, compose_file):
    try:
        subprocess.run(["docker", "compose", "-f", compose_file] + args, check=True)
    except subprocess.CalledProcessError:
        log("WARNUNG: docker compose {} fehlgeschlagen".format(" ".join(args)))

def main():
    parser = argparse.ArgumentParser(description="Inkrementeller Git-Sync für den Dev-Stack.")
    parser.add_argument("--branch", default="claude/onboarding-persistent-sandbox-vjfmcx")
    parser.add_argument("--interval", type=int, default=20)
    parser.add_argument("--once", action="store_true")
    args = parser.parse_args()

    compose_file = "docker-compose.dev.yml"
    
    # Change to script's parent directory
    os.chdir(Path(__file__).parent.parent)

    # Check current branch
    result = subprocess.run(["git", "rev-parse", "--abbrev-ref", "HEAD"], 
                          capture_output=True, text=True, check=True)
    current = result.stdout.strip()
    
    if current != args.branch:
        log(f"Wechsle von '{current}' auf '{args.branch}' …")
        subprocess.run(["git", "fetch", "origin", args.branch], check=True)
        try:
            subprocess.run(["git", "switch", args.branch], check=True)
        except subprocess.CalledProcessError:
            subprocess.run(["git", "switch", "-c", args.branch, "--track", f"origin/{args.branch}"], check=True)

    log(f"Sync aktiv: origin/{args.branch} -> {os.getcwd()} (Intervall {args.interval}s, Compose: {compose_file})")

    while True:
        try:
            subprocess.run(["git", "fetch", "origin", args.branch], check=True, capture_output=True)
        except subprocess.CalledProcessError:
            log(f"Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in {args.interval}s")
        else:
            # Get local and remote revisions
            local_result = subprocess.run(["git", "rev-parse", "HEAD"], 
                                        capture_output=True, text=True, check=True)
            local_rev = local_result.stdout.strip()
            
            remote_result = subprocess.run(["git", "rev-parse", f"origin/{args.branch}"], 
                                         capture_output=True, text=True, check=True)
            remote_rev = remote_result.stdout.strip()
            
            if local_rev != remote_rev:
                # Check if local is ancestor of remote
                ancestor_check = subprocess.run([
                    "git", "merge-base", "--is-ancestor", local_rev, remote_rev
                ])
                
                if ancestor_check.returncode != 0:
                    log("ACHTUNG: Lokaler Stand von origin/{} abgewichen — kein automatischer Merge, bitte manuell auflösen.".format(args.branch))
                else:
                    # Get changed files
                    diff_result = subprocess.run([
                        "git", "diff", "--name-only", f"{local_rev}..{remote_rev}"
                    ], capture_output=True, text=True, check=True)
                    changed_files = diff_result.stdout.strip().split('\n') if diff_result.stdout.strip() else []
                    
                    # Fast-forward merge
                    subprocess.run([
                        "git", "merge", "--ff-only", remote_rev
                    ], check=True, capture_output=True)
                    
                    log(f"Aktualisiert {local_rev[:7]} -> {remote_rev[:7]} ({len(changed_files)} Datei(en))")

                    needs_none = True
                    
                    # Check for compose file changes
                    if compose_file in changed_files:
                        log("Compose-Datei geändert — erzeuge Dev-Stack neu …")
                        compose(["up", "-d"], compose_file)
                        needs_none = False
                    
                    # Check for backend changes
                    backend_files = [f for f in changed_files if f.startswith('backend/') and 
                                   (f.endswith('Dockerfile') or 'requirements' in f)]
                    if backend_files:
                        log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …")
                        compose(["up", "-d", "--build", "backend"], compose_file)
                        needs_none = False
                    
                    # Check for frontend dependency changes
                    frontend_deps = ['package.json', 'package-lock.json']
                    if any(f in frontend_deps for f in changed_files):
                        log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …")
                        compose(["restart", "frontend"], compose_file)
                        needs_none = False
                    
                    if needs_none:
                        log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.")

        if args.once:
            break
            
        time.sleep(args.interval)

if __name__ == "__main__":
    main()
