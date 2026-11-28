#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "6b1dbf7ce9393b39a7d63121263b07e3f2758c88f64bf143c458f819a182d83f", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "python"}
# sandbox-setup.sh — portiert nach python
# Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import sys
import subprocess
import shutil
import tempfile
import time

def main():
    skip_heavy = len(sys.argv) > 1 and sys.argv[1] == "--skip-heavy"
    
    # Change to parent directory of script
    script_dir = os.path.dirname(os.path.abspath(__file__))
    os.chdir(os.path.join(script_dir, ".."))
    
    def log(message):
        print(f"[sandbox-setup] {message}")
    
    log("Node-Dependencies (npm install) …")
    try:
        subprocess.run(["npm", "install", "--no-audit", "--no-fund"], check=True, capture_output=True)
    except subprocess.CalledProcessError:
        log("FEHLER: npm install fehlgeschlagen")
        sys.exit(1)
    
    log("Python-Dependencies (backend/requirements-dev.txt) …")
    try:
        subprocess.run(["pip3", "install", "--quiet", "-r", "backend/requirements-dev.txt"], check=True, capture_output=True)
    except subprocess.CalledProcessError:
        log("FEHLER: pip install fehlgeschlagen")
        sys.exit(1)
    
    apt_updated = False
    
    def apt_install(pkg, binary):
        nonlocal apt_updated
        if shutil.which(binary):
            try:
                version_output = subprocess.run([binary, "-version"], capture_output=True, text=True)
                version_line = version_output.stderr.split('\n')[0] if version_output.stderr else "unknown version"
                log(f"{pkg} bereits vorhanden ({version_line})")
            except Exception:
                log(f"{pkg} bereits vorhanden (unknown version)")
            return True
        
        log(f"Installiere {pkg} …")
        if not apt_updated:
            env = os.environ.copy()
            env["DEBIAN_FRONTEND"] = "noninteractive"
            try:
                subprocess.run(["apt-get", "update", "-qq"], check=True, capture_output=True, env=env)
                apt_updated = True
            except subprocess.CalledProcessError:
                pass
        
        env = os.environ.copy()
        env["DEBIAN_FRONTEND"] = "noninteractive"
        try:
            subprocess.run(["apt-get", "install", "-y", "-qq", pkg], check=True, capture_output=True, env=env)
        except subprocess.CalledProcessError:
            log(f"WARNUNG: {pkg} konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt")
            return False
        return True
    
    apt_install("ffmpeg", "ffmpeg")
    apt_install("imagemagick", "convert")
    
    if not skip_heavy:
        apt_install("gimp", "gimp")
        apt_install("blender", "blender")
    
    apt_install("xvfb", "Xvfb")
    apt_install("x11-utils", "xdpyinfo")
    apt_install("libnss3-tools", "certutil")
    
    if not shutil.which("google-chrome-stable"):
        log("Installiere Google Chrome Stable …")
        with tempfile.NamedTemporaryFile(suffix=".deb", delete=False) as tmp_deb:
            tmp_deb_path = tmp_deb.name
        
        try:
            subprocess.run([
                "curl", "-fsSL", "-o", tmp_deb_path,
                "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb"
            ], check=True, capture_output=True)
            
            env = os.environ.copy()
            env["DEBIAN_FRONTEND"] = "noninteractive"
            result = subprocess.run(
                ["apt-get", "install", "-y", "-qq", tmp_deb_path],
                capture_output=True, env=env
            )
            
            if result.returncode == 0:
                try:
                    chrome_version = subprocess.run(
                        ["google-chrome-stable", "--version"],
                        capture_output=True, text=True
                    )
                    log(f"Chrome installiert: {chrome_version.stdout.strip()}")
                except Exception:
                    log("Chrome installiert: unknown version")
            else:
                log("WARNUNG: Chrome-Installation fehlgeschlagen")
        except subprocess.CalledProcessError:
            log("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)")
        finally:
            try:
                os.unlink(tmp_deb_path)
            except Exception:
                pass
    
    # Proxy-CA in Chromes NSS-DB
    if shutil.which("certutil") and os.path.exists("/root/.ccr/ca-bundle.crt"):
        nssdb_path = os.path.expanduser("~/.pki/nssdb")
        os.makedirs(nssdb_path, exist_ok=True)
        
        try:
            subprocess.run([
                "certutil", "-d", f"sql:{nssdb_path}", "-N", "--empty-password"
            ], capture_output=True)
        except Exception:
            pass
        
        try:
            list_result = subprocess.run([
                "certutil", "-d", f"sql:{nssdb_path}", "-L"
            ], capture_output=True, text=True)
            
            if "ccr-proxy-ca" not in list_result.stdout:
                subprocess.run([
                    "certutil", "-d", f"sql:{nssdb_path}", "-A",
                    "-t", "C,,", "-n", "ccr-proxy-ca", "-i", "/root/.ccr/ca-bundle.crt"
                ], capture_output=True)
                log("Proxy-CA in Chrome-NSS-Store importiert")
        except Exception:
            pass
    
    # Playwright-Node-Module
    if os.path.isdir("node_modules") and not os.path.exists("node_modules/playwright"):
        if shutil.which("npm"):
            try:
                subprocess.run([
                    "npm", "install", "--no-audit", "--no-fund", "--no-save", "playwright"
                ], check=True, capture_output=True)
                log("Playwright (Node) installiert")
            except subprocess.CalledProcessError:
                log("WARNUNG: Playwright-npm-Install fehlgeschlagen")
    
    # Git-Push-Weg
    try:
        if subprocess.run(["git", "rev-parse", "--is-inside-work-tree"], 
                          capture_output=True).returncode == 0:
            pwd = os.getcwd()
            subprocess.run([
                "git", "config", 
                "credential.https://x-access-token@github.com.helper",
                f"!{pwd}/.claude/git-credential-pat.sh"
            ])
            subprocess.run([
                "git", "remote", "set-url", "--push", "origin",
                "https://x-access-token@github.com/KikiKari/Onboarding.git"
            ])
            log("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)")
    except Exception:
        pass
    
    # Docker-Daemon
    if shutil.which("dockerd") and not is_docker_running():
        log("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …")
        daemon_config_path = "/etc/docker/daemon.json"
        os.makedirs("/etc/docker", exist_ok=True)
        
        if not os.path.exists(daemon_config_path):
            with open(daemon_config_path, "w") as f:
                f.write('{"registry-mirrors":["https://mirror.gcr.io"]}')
        
        # Start docker daemon in background
        subprocess.Popen(["dockerd"], stdout=open("/tmp/dockerd.log", "w"), 
                         stderr=subprocess.STDOUT)
        
        # Wait for docker to start
        for _ in range(15):
            if is_docker_running():
                break
            time.sleep(1)
        
        if is_docker_running():
            log("Docker-Daemon laeuft")
        else:
            log("WARNUNG: Docker-Daemon nicht gestartet")
    
    log("Fertig. Versionen:")
    try:
        node_version = subprocess.run(["node", "--version"], capture_output=True, text=True)
        print(f"[sandbox-setup]   node {node_version.stdout.strip()}")
    except Exception:
        pass
    
    try:
        python_version = subprocess.run(["python3", "--version"], capture_output=True, text=True)
        print(f"[sandbox-setup]   {python_version.stdout.strip()}")
    except Exception:
        pass
    
    binaries = [
        ("ffmpeg", "ffmpeg"),
        ("convert", "convert"),
        ("gimp", "gimp"),
        ("blender", "blender")
    ]
    
    for binary_name, binary_cmd in binaries:
        if shutil.which(binary_cmd):
            try:
                version_result = subprocess.run([binary_cmd, "-version"], 
                                               capture_output=True, text=True)
                version_line = version_result.stderr.split('\n')[0] if version_result.stderr else version_result.stdout.split('\n')[0]
                print(f"[sandbox-setup]   {version_line}")
            except Exception:
                print(f"[sandbox-setup]   {binary_cmd} installed")

def is_docker_running():
    try:
        subprocess.run(["docker", "info"], capture_output=True, check=True)
        return True
    except subprocess.CalledProcessError:
        return False

if __name__ == "__main__":
    main()
