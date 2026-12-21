#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "59e18543be9bf5ebb5a1c0f3d6a62c38789456a018bf5a369b76533cb11aa4be", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "python"}
# update-nodes-report.js — portiert nach python
# Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import json
import subprocess
import sys
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

DASHBOARD_PATH = Path(__file__).resolve().parent.parent / "dashboards" / "nodes-overview.md"

# Farbcodes für Konsole
C = {
    "green": "\x1b[32m",
    "yellow": "\x1b[33m",
    "red": "\x1b[31m",
    "blue": "\x1b[34m",
    "reset": "\x1b[0m",
}


def get_node_status():
    try:
        result = subprocess.run(
            ["openclaw", "nodes", "status", "--json"],
            check=True,
            capture_output=True,
            text=True,
            encoding="utf-8",
        )
        return json.loads(result.stdout)
    except Exception as err:
        print(
            f"{C['red']}❌ Fehler beim Abrufen des Node-Status:{C['reset']} {err}",
            file=sys.stderr,
        )
        return []


def format_date(value, timezone=None):
    try:
        if value is None:
            timestamp = 0
        elif isinstance(value, bool):
            timestamp = int(value)
        else:
            timestamp = float(value)

        milliseconds = timestamp * 1000
        if not (-8.64e15 <= milliseconds <= 8.64e15):
            return "Invalid Date"

        dt = datetime.fromtimestamp(timestamp, tz=timezone)
        return dt.strftime("%d.%m.%Y, %H:%M:%S")
    except (TypeError, ValueError, OverflowError, OSError):
        return "Invalid Date"


def update_dashboard(nodes):
    now = datetime.now(ZoneInfo("Europe/Berlin")).strftime("%d.%m.%Y, %H:%M:%S")

    # Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
    node_config = {
        "1": {
            "name": "Gateway",
            "os": "Ubuntu 22.04",
            "ip": "152.53.145.65",
            "wg": "10.10.0.1",
            "tunnel": "–",
            "mode": "Gateway",
        },
        "2": {
            "name": "Netcup Server",
            "os": "Ubuntu 22.04",
            "ip": "78.46.123.10",
            "wg": "10.10.0.2",
            "tunnel": "–",
            "mode": "Node",
        },
        "3": {
            "name": "xNetX VPS",
            "os": "Debian 11",
            "ip": "5.45.105.20",
            "wg": "–",
            "tunnel": "Port 18794",
            "mode": "Node",
        },
        "4": {
            "name": "Webhosting",
            "os": "Shared Linux",
            "ip": "–",
            "wg": "–",
            "tunnel": "–",
            "mode": "–",
        },
        "5": {
            "name": "Redmi Note 11",
            "os": "Android",
            "ip": "–",
            "wg": "10.10.0.5",
            "tunnel": "–",
            "mode": "Node",
        },
        "6": {
            "name": "Lenovo (Win)",
            "os": "Windows 11",
            "ip": "–",
            "wg": "–",
            "tunnel": "–",
            "mode": "Node",
        },
    }

    rows = []
    for node_id, cfg in node_config.items():
        node = None
        for candidate in nodes:
            if candidate is None:
                raise TypeError("Cannot read properties of null")
            node_id_matches = (
                isinstance(candidate, dict) and candidate.get("nodeId") == node_id
            )
            name = candidate.get("name") if isinstance(candidate, dict) else None
            name_matches = (
                name is not None
                and cfg["name"].split(" ")[0] in name
            )
            if node_id_matches or name_matches:
                node = candidate
                break

        status = node.get("status") if isinstance(node, dict) else None
        status_vpn = "✅" if node is not None and status == "paired" else (
            "🔴" if node is not None else "⚠️"
        )
        status_ssh = "✅" if cfg["tunnel"] != "–" else "❌"

        if node_id in ("2", "3"):
            ssh_key = "❌ (Pending)"
        elif node_id == "1":
            ssh_key = "Local (id_ed25519)"
        else:
            ssh_key = "❌"

        if node is not None:
            last_seen = node.get("lastSeen") if isinstance(node, dict) else None
            if isinstance(node, dict) and "lastSeen" not in node:
                last_check = "Invalid Date"
            else:
                last_check = format_date(last_seen)
        else:
            last_check = "–"

        rows.append(
            f"| {node_id}    | {cfg['name']} | {cfg['os']} | {cfg['ip']} | "
            f"{cfg['mode']}       | {cfg['wg']}             | {cfg['tunnel']} | "
            f"{status_vpn} | {status_ssh} | {ssh_key} | {last_check} |"
        )

    content = (
        "# Nodes Overview (Network Status)\n\n"
        "| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |\n"
        "|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|\n"
        + "\n".join(rows)
        + "\n\n"
        "> 💡 **Legende:** \n"
        "> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes\n"
        "> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)\n"
        "> - **StatusVPN**: Verbunden über OpenClaw/WireGuard\n"
        "> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv\n"
        "> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist\n"
        f"> - Letzter Stand: **{now} CET**\n\n"
        "*Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*"
    )

    try:
        DASHBOARD_PATH.write_text(content, encoding="utf-8")
        print(f"{C['green']}✅ Dashboard aktualisiert:{C['reset']} {DASHBOARD_PATH}")
    except Exception as err:
        print(
            f"{C['red']}❌ Fehler beim Schreiben der Datei:{C['reset']} {err}",
            file=sys.stderr,
        )


# Hauptausführung
print(f"{C['blue']}🔄 Aktualisiere Nodes-Übersicht...{C['reset']}")
nodes = get_node_status()
update_dashboard(nodes)
