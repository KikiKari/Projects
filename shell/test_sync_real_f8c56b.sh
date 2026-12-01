#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "849499c436046212fe92866c5fc5aea5468639cd7f71a3ba646aa2a91600fdc1", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "shell"}
# test_sync_real.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
# auch in: OpenClaw@gateway2:scripts/test_sync_real.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Test echte Synchronisation

# Test: db-maintainer ClawHub → Git (ECHT)
echo "=== TEST: db-maintainer sync (REAL) ==="
skill="db-maintainer"

# Führe sync_clawhub_git.sh aus und speichere das Ergebnis
# Wir erwarten dass sync_clawhub_git.sh im selben Verzeichnis liegt
if ./sync_clawhub_git.sh "$skill"; then
    result=0
    echo "Result: SUCCESS"
else
    result=1
    echo "Result: FAILED"
fi

# Prüfe Ergebnis
target="/home/openclaw/.openclaw/workspace/git/skills/db-maintainer"
if [[ -d "$target" ]]; then
    echo -e "\n✅ Git-Repo erstellt: $target"
    
    # Baumstruktur ähnlich wie os.walk ausgeben
    # Finde alle Dateien und Ordner und sortiere sie nach Tiefe
    find "$target" -type d -o -type f | while IFS= read -r line; do
        # Entferne den Basispfad um die Tiefe zu bestimmen
        relative_path="${line#$target}"
        if [[ "$relative_path" == "" ]]; then
            # Das ist der Wurzelordner
            echo "$(basename "$target")/"
        else
            # Zähle die Schrägstriche um die Tiefe zu bestimmen
            depth=$(grep -o "/" <<< "${relative_path#/}" | wc -l)
            indent=$(printf "%*s" $((depth * 2)) "")
            
            # Wenn es ein Verzeichnis ist, füge am Ende einen / hinzu
            if [[ -d "$line" ]]; then
                echo "${indent%/}$(basename "$line")/"
            else
                # Für Dateien, rücke nochmal ein
                file_indent=$(printf "%*s" $(((depth + 1) * 2)) "")
                echo "${file_indent}$(basename "$line")"
            fi
        fi
    done | sort -k1
else
    echo "Verzeichnis $target existiert nicht"
fi

exit $result
