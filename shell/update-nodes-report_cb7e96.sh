#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "5a00775f617adeb51f6a0f366ec9e1a67dac9972634328608b0a1e014fce3de7", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "shell"}
# update-nodes-report.js — portiert nach shell
# Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DASHBOARD_PATH="${SCRIPT_DIR}/../dashboards/nodes-overview.md"

GREEN=$'\033[32m'
YELLOW=$'\033[33m'
RED=$'\033[31m'
BLUE=$'\033[34m'
RESET=$'\033[0m'

get_node_status() {
  local output

  if ! output=$(openclaw nodes status --json 2>&1); then
    printf '%s❌ Fehler beim Abrufen des Node-Status:%s %s\n' "$RED" "$RESET" "$output" >&2
    printf '[]'
    return
  fi

  if ! jq -e 'type == "array"' >/dev/null 2>&1 <<<"$output"; then
    printf '%s❌ Fehler beim Abrufen des Node-Status:%s Ungültige JSON-Antwort\n' "$RED" "$RESET" >&2
    printf '[]'
    return
  fi

  printf '%s' "$output"
}

update_dashboard() {
  local nodes_json=$1
  local now
  local rows_text=""
  local content
  local node_id node_name node_os node_ip node_wg node_tunnel node_mode
  local first_word node node_status status_vpn status_ssh ssh_key last_check
  local last_seen

  now=$(TZ=Europe/Berlin date '+%-d.%-m.%Y, %H:%M:%S')

  local -a ids=('1' '2' '3' '4' '5' '6')
  local -a names=('Gateway' 'Netcup Server' 'xNetX VPS' 'Webhosting' 'Redmi Note 11' 'Lenovo (Win)')
  local -a systems=('Ubuntu 22.04' 'Ubuntu 22.04' 'Debian 11' 'Shared Linux' 'Android' 'Windows 11')
  local -a ips=('152.53.145.65' '78.46.123.10' '5.45.105.20' '–' '–' '–')
  local -a wg_ips=('10.10.0.1' '10.10.0.2' '–' '–' '10.10.0.5' '–')
  local -a tunnels=('–' '–' 'Port 18794' '–' '–' '–')
  local -a modes=('Gateway' 'Node' 'Node' '–' 'Node' 'Node')

  for i in "${!ids[@]}"; do
    node_id=${ids[$i]}
    node_name=${names[$i]}
    node_os=${systems[$i]}
    node_ip=${ips[$i]}
    node_wg=${wg_ips[$i]}
    node_tunnel=${tunnels[$i]}
    node_mode=${modes[$i]}
    first_word=${node_name%% *}

    node=$(jq -c --arg id "$node_id" --arg first "$first_word" \
      '[.[] | select(.nodeId == $id or ((.name? | type == "string") and (.name | contains($first))))] | .[0] // empty' \
      <<<"$nodes_json")

    if [[ -n $node ]]; then
      node_status=$(jq -r '.status // ""' <<<"$node")
      if [[ $node_status == paired ]]; then
        status_vpn='✅'
      else
        status_vpn='🔴'
      fi

      if jq -e 'has("lastSeen")' >/dev/null <<<"$node"; then
        last_seen=$(jq -r '.lastSeen // 0' <<<"$node")
        if [[ $last_seen =~ ^-?[0-9]+([.][0-9]+)?$ ]]; then
          last_check=$(date -d "@$last_seen" '+%-d.%-m.%Y, %H:%M:%S' 2>/dev/null || printf 'Invalid Date')
        else
          last_check='Invalid Date'
        fi
      else
        last_check='Invalid Date'
      fi
    else
      status_vpn='⚠️'
      last_check='–'
    fi

    if [[ $node_tunnel != '–' ]]; then
      status_ssh='✅'
    else
      status_ssh='❌'
    fi

    case $node_id in
      2|3) ssh_key='❌ (Pending)' ;;
      1) ssh_key='Local (id_ed25519)' ;;
      *) ssh_key='❌' ;;
    esac

    rows_text+="| ${node_id}    | ${node_name} | ${node_os} | ${node_ip} | ${node_mode}       | ${node_wg}             | ${node_tunnel} | ${status_vpn} | ${status_ssh} | ${ssh_key} | ${last_check} |"
    if (( i < ${#ids[@]} - 1 )); then
      rows_text+=$'\n'
    fi
  done

  content="# Nodes Overview (Network Status)

| Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |
|------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|
${rows_text}

> 💡 **Legende:** 
> - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes
> - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)
> - **StatusVPN**: Verbunden über OpenClaw/WireGuard
> - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv
> - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (\`id_ed25519\`) auf dem Ziel bereitgestellt ist
> - Letzter Stand: **${now} CET**

*Größe: ~1.8 KB | Automatisch aktualisiert via \`update-nodes-report.js\`*"

  if printf '%s' "$content" >"$DASHBOARD_PATH"; then
    printf '%s✅ Dashboard aktualisiert:%s %s\n' "$GREEN" "$RESET" "$DASHBOARD_PATH"
  else
    printf '%s❌ Fehler beim Schreiben der Datei:%s %s\n' "$RED" "$RESET" "Schreibvorgang fehlgeschlagen" >&2
  fi
}

printf '%s🔄 Aktualisiere Nodes-Übersicht...%s\n' "$BLUE" "$RESET"
nodes=$(get_node_status)
update_dashboard "$nodes"
