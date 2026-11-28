#!/bin/bash
# abstraction-provenance: {"artifact_sha256": "762a2aadf0cede5be3c11de81a4beceae94f59691b67dcb1bdab3ce92419595c", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "shell"}
# post-nodes-report.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# Pfade
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DASHBOARD_PATH="$SCRIPT_DIR/../dashboards/nodes-overview.md"
REPORT_LOG="$SCRIPT_DIR/../logs/nodes-report.log"

# Farbcodes
readonly GREEN=$'\x1b[32m'
readonly YELLOW=$'\x1b[33m'
readonly RED=$'\x1b[31m'
readonly RESET=$'\x1b[0m'

post_report() {
  local content
  if ! content=$(cat "$DASHBOARD_PATH" 2>/dev/null); then
    echo "${RED}❌ Fehler beim Lesen der Dashboard-Datei:${RESET}" >&2
    echo "Cannot read file: $DASHBOARD_PATH" >&2
    return 1
  fi

  # Nachricht über OpenClaw message senden
  # JSON-kompatiblen String erstellen und Zeilenumbrüche escapen
  local escaped_content
  escaped_content=$(printf '%s' "$content" | sed 's/"/\\"/g; s/\\/\\\\/g; s/$/\\n/' | tr -d '\n')
  local message_cmd="openclaw message send --target=main --message \"$escaped_content\""

  if output=$(eval "$message_cmd" 2>&1); then
    echo "${GREEN}✅ Report erfolgreich im 'main'-Channel gepostet.${RESET}"
    echo "[$(date -Iseconds)] Report posted." >> "$REPORT_LOG"
  else
    echo "${RED}❌ Fehler beim Senden der Nachricht:${RESET}" >&2
    echo "$output" >&2
    echo "[$(date -Iseconds)] Failed to post: $output" >> "$REPORT_LOG"
  fi
}

# Hauptausführung
echo "${YELLOW}📤 Sende Nodes-Übersicht in 'main'...${RESET}"
post_report
