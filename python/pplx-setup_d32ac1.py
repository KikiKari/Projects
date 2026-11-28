#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "81cfc09a138254f1adc42ba295b6aa8993df76d000396c5fbff376c9c266c8ad", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "python"}
# pplx-setup.sh — portiert nach python
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

import os
import subprocess
import sys
from pathlib import Path

# One-time (idempotent): make sure the Perplexity VS Code extension daemon can
# find a Chromium. The daemon uses its OWN bundled patchright, which pins a
# specific chromium revision; install exactly that revision.
def main():
    # Find the latest patchright directory
    ext_pattern = os.path.expanduser("~/.vscode-remote/extensions/nskha.perplexity-vscode-*/dist/node_modules/patchright")
    try:
        ext_paths = sorted(Path(os.path.expanduser("~/.vscode-remote/extensions")).glob("nskha.perplexity-vscode-*/dist/node_modules/patchright"))
        if not ext_paths:
            print("[setup] extension patchright not found — is the Perplexity extension installed?")
            return 0
        
        # Get the last (highest version) path
        EXTPR = str(ext_paths[-1])
    except Exception:
        print("[setup] extension patchright not found — is the Perplexity extension installed?")
        return 0

    # Try to get the executable path
    EXP = None
    try:
        result = subprocess.run([
            "node", "-e", 
            f"const {{chromium}}=require('{EXTPR}');console.log(chromium.executablePath())"
        ], capture_output=True, text=True)
        
        if result.returncode == 0 and result.stdout.strip():
            EXP = result.stdout.strip()
    except Exception:
        pass

    # Check if browser already exists and is executable
    if EXP and os.path.isfile(EXP) and os.access(EXP, os.X_OK):
        print(f"[setup] daemon browser already present: {EXP}")
        return 0

    # Install chromium
    print(f"[setup] installing matching chromium for the extension daemon (expected: {EXP or 'unknown'})...")
    try:
        subprocess.run(["node", f"{EXTPR}/cli.js", "install", "chromium"], check=True)
        print("[setup] done.")
    except subprocess.CalledProcessError as e:
        print(f"[setup] failed to install chromium: {e}")
        return 1
    
    return 0

if __name__ == "__main__":
    sys.exit(main())
