#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "cea880ad7fab2e467b5be67297e9e02c74cf5e929e8a8dfafef1db3fae1eeaf7", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "shell"}
# run_sync_agent.py — portiert nach shell
# Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Sandbox-Wrapper für sync_agent.py: mappt hartcodierte Host-Pfade auf /workspace.

# Füge Python-Pfade hinzu
export PYTHONPATH="/workspace/scripts:/workspace/skills/clawhub-git-sync-agent/scripts:$PYTHONPATH"

# Setze Umgebungsvariablen für sync_agent
export CLAWHUB_DIR="/workspace/skills"
export GIT_DIR="/workspace/git/skills"
export STATE_FILE="/workspace/db/sync_state.json"

# Führe sync_agent.py aus
python3 /workspace/skills/clawhub-git-sync-agent/scripts/sync_agent.py "$@"
