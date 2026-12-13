#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "904db714a8a896b775e62c4e3a11a40b8a657a705bd3de892bc973a3d365e9cb", "source_sha256": "cb7e96de4df6c3d99fc312df6c72552241d20087b9d97b885f58f93f9973f873", "target_language": "ruby"}
# update-nodes-report.js — portiert nach ruby
# Quelle: javascript, OpenClaw@gateway1:scripts/update-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/update-nodes-report.js
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require 'json'
require 'open3'

# Pfade
DASHBOARD_PATH = File.join(__dir__, '../dashboards/nodes-overview.md')

# Farbcodes für Konsole
C = {
  green: "\x1b[32m",
  yellow: "\x1b[33m",
  red: "\x1b[31m",
  blue: "\x1b[34m",
  reset: "\x1b[0m"
}.freeze

def format_de(time)
  "#{time.day}.#{time.month}.#{time.year}, #{time.strftime('%H:%M:%S')}"
end

def now_berlin
  old_tz = ENV['TZ']
  ENV['TZ'] = 'Europe/Berlin'
  Time.now
ensure
  ENV['TZ'] = old_tz
end

def get_node_status
  stdout, stderr, status = Open3.capture3('openclaw', 'nodes', 'status', '--json')
  raise "Command failed: #{stderr}" unless status.success?

  JSON.parse(stdout)
rescue StandardError => err
  warn "#{C[:red]}❌ Fehler beim Abrufen des Node-Status:#{C[:reset]} #{err.message}"
  []
end

def update_dashboard(nodes)
  now = format_de(now_berlin)

  # Manuelle Ergänzung statischer Konfigurationen (da nicht alle Infos über CLI)
  node_config = {
    '1' => { name: 'Gateway',       os: 'Ubuntu 22.04', ip: '152.53.145.65', wg: '10.10.0.1', tunnel: '–', mode: 'Gateway' },
    '2' => { name: 'Netcup Server', os: 'Ubuntu 22.04', ip: '78.46.123.10',  wg: '10.10.0.2', tunnel: '–', mode: 'Node' },
    '3' => { name: 'xNetX VPS',     os: 'Debian 11',    ip: '5.45.105.20',   wg: '–',        tunnel: 'Port 18794', mode: 'Node' },
    '4' => { name: 'Webhosting',    os: 'Shared Linux', ip: '–',             wg: '–',        tunnel: '–', mode: '–' },
    '5' => { name: 'Redmi Note 11', os: 'Android',      ip: '–',             wg: '10.10.0.5', tunnel: '–', mode: 'Node' },
    '6' => { name: 'Lenovo (Win)',  os: 'Windows 11',   ip: '–',             wg: '–',        tunnel: '–', mode: 'Node' }
  }

  rows = []
  node_config.each do |node_id, cfg|
    node = nodes.find do |n|
      n['nodeId'] == node_id || (n['name'] && n['name'].include?(cfg[:name].split(' ')[0]))
    end

    status_vpn = node ? (node['status'] == 'paired' ? '✅' : '🔴') : '⚠️'
    status_ssh = cfg[:tunnel] != '–' ? '✅' : '❌'
    ssh_key = ['2', '3'].include?(node_id) ? '❌ (Pending)' : (node_id == '1' ? 'Local (id_ed25519)' : '❌')

    last_check = if node
                   if node['lastSeen'].nil?
                     'Invalid Date'
                   else
                     format_de(Time.at(node['lastSeen'].to_i))
                   end
                 else
                   '–'
                 end

    rows << "| #{node_id}    | #{cfg[:name]} | #{cfg[:os]} | #{cfg[:ip]} | #{cfg[:mode]}       | #{cfg[:wg]}             | #{cfg[:tunnel]} | #{status_vpn} | #{status_ssh} | #{ssh_key} | #{last_check} |"
  end

  content = <<~CONTENT
    # Nodes Overview (Network Status)

    | Node | Name          | OS           | IP             | Mode       | Primär WG IP       | Sekundär/SSH Tunnel | StatusVPN | StatusSSH | SSH Key (Deployed) | Letzter Check       |
    |------|---------------|--------------|----------------|------------|--------------------|---------------------|-----------|-----------|---------------------|---------------------|
    #{rows.join("\n")}

    > 💡 **Legende:** 
    > - **Primär WG IP**: Die WireGuard-VPN-IP des Nodes
    > - **Sekundär/SSH Tunnel**: Fallback-Mechanismus (z. B. Reverse-Tunnel)
    > - **StatusVPN**: Verbunden über OpenClaw/WireGuard
    > - **StatusSSH**: SSH-Zugriff via Reverse-Tunnel aktiv
    > - **SSH Key (Deployed)**: Zeigt an, ob der Gateway-Schlüssel (`id_ed25519`) auf dem Ziel bereitgestellt ist
    > - Letzter Stand: **#{now} CET**

    *Größe: ~1.8 KB | Automatisch aktualisiert via `update-nodes-report.js`*
  CONTENT
  content = content.chomp

  begin
    File.write(DASHBOARD_PATH, content)
    puts "#{C[:green]}✅ Dashboard aktualisiert:#{C[:reset]} #{DASHBOARD_PATH}"
  rescue StandardError => err
    warn "#{C[:red]}❌ Fehler beim Schreiben der Datei:#{C[:reset]} #{err.message}"
  end
end

# Hauptausführung
puts "#{C[:blue]}🔄 Aktualisiere Nodes-Übersicht...#{C[:reset]}"
nodes = get_node_status
update_dashboard(nodes)
