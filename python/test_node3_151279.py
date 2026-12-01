#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "f8805d4eca518d65a1e72c6d97eb82c4f2a271922e7e3c4f3c95e9d59cf3ab42", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "python"}
# test_node3.sh — portiert nach python
# Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
# auch in: OpenClaw@gateway2:scripts/test_node3.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

import os
import subprocess
import sys

# Test Node 3 Connection
os.environ['OPENCLAW_ALLOW_INSECURE_PRIVATE_WS'] = '1'
print("Starting node connection test...")

try:
    result = subprocess.run(
        ['/usr/local/bin/openclaw', 'node', 'run', '--host', '152.53.145.65', '--port', '18789'],
        timeout=15,
        capture_output=True,
        text=True
    )
    print(result.stdout, end='')
    if result.stderr:
        print(result.stderr, end='', file=sys.stderr)
    print(f"Exit code: {result.returncode}")
except subprocess.TimeoutExpired as e:
    if e.stdout:
        print(e.stdout.decode(), end='')
    if e.stderr:
        print(e.stderr.decode(), end='', file=sys.stderr)
    print("Exit code: 124")  # Standard timeout exit code
except Exception as e:
    print(f"Error occurred: {e}", file=sys.stderr)
    print("Exit code: 1")
