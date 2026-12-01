#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "802fc41a5e79a2aa8ccab290a8a761ac5cedf9bd615c8ad063057532467bf98d", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "shell"}
# test_sync.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
# auch in: OpenClaw@gateway2:scripts/test_sync.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Test für Sync-Script

# Füge das Verzeichnis zum Pfad hinzu (in Bash nicht notwendig, da wir direkt aufrufen)

# Test: db-maintainer ClawHub → Git (DRY-RUN)
echo "=== TEST: db-maintainer sync (DRY-RUN) ==="

skill="db-maintainer"
# In Bash rufen wir das Python-Skript direkt auf und überprüfen den Exit-Status
if /home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.py "$skill" --dry-run; then
    echo "Result: SUCCESS"
else
    echo "Result: FAILED"
fi

echo -e "\n=== LOG-Inhalt ==="
# Zeige den Inhalt der Log-Datei an
cat "/home/openclaw/.openclaw/workspace/logs/sync.log"
