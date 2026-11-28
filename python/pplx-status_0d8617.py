#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "c79838d083bc00214a374c79d1a6c653af4820b5b42b0221312f01c67d5deeeb", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "python"}
# pplx-status.sh — portiert nach python
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Quick status of the codespace Perplexity daemon session.
import os
import sys
import json
import subprocess

CFG = os.environ.get('PERPLEXITY_CONFIG_DIR', os.path.expanduser('~/.perplexity-mcp'))
PROFILE = os.environ.get('PERPLEXITY_PROFILE', 'codespace')
STAT = os.path.join(CFG, 'profiles', PROFILE, 'daemon-status.json')

if os.path.isfile(STAT):
    with open(STAT, 'r') as f:
        data = json.load(f)
    print(json.dumps(data, indent=2))
else:
    print(f"no daemon-status.json at {STAT}")

print("--- recent auth lines ---")
try:
    result = subprocess.run(['grep', '-iE', 'Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in', f"{CFG}/daemon.log"], 
                           capture_output=True, text=True, stderr=subprocess.DEVNULL)
    if result.returncode in [0, 1]:  # grep returns 1 when no matches found, which is ok
        lines = result.stdout.strip().split('\n') if result.stdout else []
        for line in lines[-6:]:
            print(line)
except FileNotFoundError:
    pass
except Exception:
    pass
