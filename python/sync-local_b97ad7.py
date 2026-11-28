#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "0c11fd16adff32becbbb30d8bd1fe041950a6319d4455aca2b5d7cc3874a1037", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "python"}
# sync-local.ps1 — portiert nach python
# Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

"""
.SYNOPSIS
  Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.

.DESCRIPTION
  Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
  der Diff, was nötig ist:
    - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
    - package.json / package-lock.json  -> Frontend-Container neu starten
                                           (Entrypoint installiert Dependencies nur
                                           bei geändertem Lockfile-Hash nach)
    - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
    - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
  Es wird nie „blind" der ganze Branch neu gebaut.

.EXAMPLE
  python3 scripts/sync-local.py                # Dauerbetrieb, 20-s-Intervall
  python3 scripts/sync-local.py --once         # genau ein Sync-Durchlauf
  python3 scripts/sync-local.py --branch main  # anderen Branch verfolgen
"""

import argparse
import subprocess
import os
import sys
import time
from pathlib import Path
from typing import List, Set

def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}")

def invoke_compose(compose_file: str, compose_args: List[str]) -> None:
    cmd = ["docker", "compose", "-f", compose_file] + compose_args
    try:
        subprocess.run(cmd, check=True, capture_output=True, text=True)
    except subprocess.CalledProcessError as e:
        log(f"WARNUNG: docker compose {' '.join(compose_args)} fehlgeschlagen (Exit {e.returncode})")

def run_git(args: List[str], cwd: str = ".", quiet: bool = False) -> str:
    cmd = ["git"] + args
    result = subprocess.run(
        cmd, 
        cwd=cwd,
        capture_output=True, 
        text=True
    )
    if result.returncode != 0 and not quiet:
        raise RuntimeError(f"Git command failed: {' '.join(cmd)}\n{result.stderr}")
    return result.stdout.strip()

def main():
    parser = argparse.ArgumentParser(description="Sync local dev stack with GitHub")
    parser.add_argument("--branch", default="claude/onboarding-persistent-sandbox-vjfmcx", help="Branch to track")
    parser.add_argument("--interval-seconds", type=int, default=20, help="Polling interval in seconds")
    parser.add_argument("--compose-file", default="docker-compose.dev.yml", help="Docker compose file")
    parser.add_argument("--once", action="store_true", help="Run only once")

    args = parser.parse_args()

    repo_root = Path(__file__).parent.parent.resolve()
    os.chdir(repo_root)

    # Sicherstellen, dass der Ziel-Branch ausgecheckt ist.
    current = run_git(["rev-parse", "--abbrev-ref", "HEAD"])
    if current != args.branch:
        log(f"Wechsle von '{current}' auf '{args.branch}' …")
        run_git(["fetch", "origin", args.branch])
        try:
            run_git(["switch", args.branch], quiet=True)
        except:
            try:
                run_git(["switch", "-c", args.branch, "--track", f"origin/{args.branch}"])
            except:
                raise RuntimeError(f"Branch '{args.branch}' konnte nicht ausgecheckt werden.")

    log(f"Sync aktiv: origin/{args.branch} -> {repo_root} (Intervall {args.interval_seconds}s, Compose: {args.compose_file})")

    while True:
        try:
            run_git(["fetch", "origin", args.branch, "--quiet"])
        except:
            log(f"Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in {args.interval_seconds}s")
        else:
            local = run_git(["rev-parse", "HEAD"])
            remote = run_git(["rev-parse", f"origin/{args.branch}"])

            if local != remote:
                # Prüfen ob lokaler Stand Vorfahre des Remotes ist
                try:
                    run_git(["merge-base", "--is-ancestor", local, remote])
                except:
                    log("ACHTUNG: Lokaler Stand ist von origin/{} abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.".format(args.branch))
                else:
                    changed_files = run_git(["diff", "--name-only", f"{local}..{remote}"]).splitlines()
                    run_git(["merge", "--ff-only", remote, "--quiet"])
                    log(f"Aktualisiert {local[:7]} -> {remote[:7]} ({len(changed_files)} Datei(en))")

                    frontend_deps = [f for f in changed_files if f in ("package.json", "package-lock.json")]
                    backend_image = [f for f in changed_files if f.startswith("backend/") and (f.endswith("Dockerfile") or "requirements" in f and f.endswith(".txt"))]
                    compose_changed = [f for f in changed_files if f == args.compose_file]

                    if compose_changed:
                        log("Compose-Datei geändert — erzeuge Dev-Stack neu …")
                        invoke_compose(args.compose_file, ["up", "-d"])
                    
                    if backend_image:
                        log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …")
                        invoke_compose(args.compose_file, ["up", "-d", "--build", "backend"])
                    
                    if frontend_deps:
                        log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …")
                        invoke_compose(args.compose_file, ["restart", "frontend"])
                    
                    if not (compose_changed or backend_image or frontend_deps):
                        log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.")

        if args.once:
            break
            
        time.sleep(args.interval_seconds)

if __name__ == "__main__":
    main()
