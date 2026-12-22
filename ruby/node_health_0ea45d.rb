#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "0106ff6f6c5a158667b61433e686f45704d4cf4542a555fbfc6a7a0da821550a", "source_sha256": "0ea45de4496e55f73aa9b10188cc6a04921d74e1cadbe0ac04a948d0f2772243", "target_language": "ruby"}
# node_health.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway2:skills/node-health-monitor/scripts/node_health.py
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require 'json'
require 'open3'
require 'time'
require 'optparse'
require 'fileutils'

# Konfiguration
WORKSPACE = Pathname.new("/home/openclaw/.openclaw/workspace")
HEALTH_DB = WORKSPACE.join("db/health.db")
LOG_FILE = WORKSPACE.join("logs/node-health.log")

# Node-Definitionen
NODES = {
  "node1" => {
    "name" => "Node 1",
    "host" => "localhost",
    "user" => "openclaw",
    "critical" => true
  },
  "node2" => {
    "name" => "Node 2",
    "host" => "10.10.0.2",
    "user" => "root",
    "ssh_key" => "~/.ssh/id_rsa",
    "ssh_opts" => "-o ConnectTimeout=10 -o BatchMode=yes"
  },
  "node3" => {
    "name" => "Node 3",
    "host" => "localhost",
    "user" => "root",
    "port" => 18794,
    "ssh_opts" => "-p 18794 -o ConnectTimeout=10 -o BatchMode=yes",
    "disk_warning" => 85
  },
  "node5" => {
    "name" => "Redmi",
    "host" => "192.168.1.x",
    "user" => "openclaw",
    "optional" => true
  }
}

def log(message, level = "INFO")
  timestamp = Time.now.strftime('%Y-%m-%d %H:%M:%S')
  entry = "[#{timestamp}] [#{level}] #{message}"
  puts entry
  LOG_FILE.dirname.mkpath
  File.open(LOG_FILE, 'a') { |f| f.puts(entry) }
end

def check_ping(host, timeout = 10)
  stdout, stderr, status = Open3.capture3('ping', '-c', '1', '-W', timeout.to_s, host)
  status.success?
rescue StandardError
  false
end

def check_ssh(node_config)
  host = node_config["host"]
  user = node_config.fetch("user", "root")
  ssh_opts = node_config.fetch("ssh_opts", "")
  port = node_config["port"]

  cmd = ['ssh']
  cmd.concat(ssh_opts.split) unless ssh_opts.empty?
  cmd.concat(['-p', port.to_s]) if port
  cmd.concat(['-o', 'ConnectTimeout=10', '-o', 'BatchMode=yes', "#{user}@#{host}", 'echo', '"OK"'])

  stdout, stderr, status = Open3.capture3(*cmd)
  status.success? && stdout.include?("OK")
rescue StandardError
  false
end

def get_node_metrics(node_config)
  host = node_config["host"]
  user = node_config.fetch("user", "root")

  metrics = {
    "timestamp" => Time.now.iso8601,
    "available" => false,
    "cpu" => nil,
    "ram" => nil,
    "disk" => nil,
    "load" => nil
  }

  ssh_cmd = <<~SSH
    ssh -o ConnectTimeout=10 #{user}@#{host} '
      # CPU
      echo "CPU:$(top -bn1 | grep "Cpu(s)" | awk "{print \\$2}" | cut -d"%" -f1)"

      # RAM
      echo "RAM:$(free | grep Mem | awk "{print (\\$3/\\$2) * 100.0}")"

      # Disk
      echo "DISK:$(df -h / | tail -1 | awk "{print \\$5}" | tr -d "%")"

      # Load
      echo "LOAD:$(uptime | awk -F"load average:" "{print \\$2}" | awk "{print \\$1}" | tr -d ",")"

      # Gateway Status
      if command -v openclaw >/dev/null 2>&1; then
        systemctl is-active openclaw-gateway 2>/dev/null || echo "GATEWAY:inactive"
      fi
    '
  SSH

  begin
    stdout, stderr, status = Open3.capture3(ssh_cmd, timeout: 15)

    if status.success?
      metrics["available"] = true

      stdout.strip.each_line do |line|
        next unless line.include?(':')

        key, value = line.split(':', 2)
        case key
        when "CPU"
          metrics["cpu"] = value.to_f
        when "RAM"
          metrics["ram"] = value.to_f
        when "DISK"
          metrics["disk"] = value.to_i
        when "LOAD"
          metrics["load"] = value.to_f
        when "GATEWAY"
          metrics["gateway_status"] = value.strip
        end
      end
    end
  rescue Timeout::Error
    log("SSH timeout for #{node_config['name']}", "WARN")
  rescue StandardError => e
    log("Error checking #{node_config['name']}: #{e}", "ERROR")
  end

  metrics
end

def check_alerts(node_id, node_config, metrics)
  alerts = []

  unless metrics["available"]
    unless node_config.fetch("optional", false)
      alerts << {
        "level" => "CRITICAL",
        "message" => "Node #{node_config['name']} nicht erreichbar!"
      }
    end
  else
    # CPU
    if metrics["cpu"] && metrics["cpu"] > 90
      alerts << {
        "level" => "WARNING",
        "message" => "Node #{node_config['name']}: CPU bei #{metrics['cpu'].round(1)}%"
      }
    end

    # RAM
    if metrics["ram"] && metrics["ram"] > 90
      alerts << {
        "level" => "WARNING",
        "message" => "Node #{node_config['name']}: RAM bei #{metrics['ram'].round(1)}%"
      }
    end

    # Disk
    disk_threshold = node_config.fetch("disk_warning", 85)
    if metrics["disk"] && metrics["disk"] > disk_threshold
      level = metrics["disk"] > 95 ? "CRITICAL" : "WARNING"
      alerts << {
        "level" => level,
        "message" => "Node #{node_config['name']}: Disk bei #{metrics['disk']}%"
      }
    end

    # Gateway
    if node_config.fetch("critical", false) && metrics["gateway_status"] == "inactive"
      alerts << {
        "level" => "CRITICAL",
        "message" => "Node #{node_config['name']}: OpenClaw Gateway nicht aktiv!"
      }
    end
  end

  alerts
end

def send_alert(alert)
  cmd = [
    "python3",
    WORKSPACE.join("skills/channel-status-agent/scripts/channel_status.py").to_s,
    "--type", "alert",
    "--message", "#{alert['level']}: #{alert['message']}"
  ]

  stdout, stderr, status = Open3.capture3(*cmd)
  log("Alert sent: #{alert['message']}")
rescue StandardError => e
  log("Failed to send alert: #{e}", "ERROR")
end

def main
  options = {
    node: 'all',
    check: 'all',
    alert: false
  }

  OptionParser.new do |opts|
    opts.banner = "Usage: node_health.rb [options]"

    opts.on('--node NODE', 'Node ID oder "all"') { |v| options[:node] = v }
    opts.on('--check CHECK', ['ping', 'ssh', 'metrics', 'all'], 'Check type (ping, ssh, metrics, all)') { |v| options[:check] = v }
    opts.on('--alert', 'Sende Alerts') { options[:alert] = true }
    opts.on('-h', '--help', 'Zeige Hilfe') { puts opts; exit }
  end.parse!

  # Nodes bestimmen
  if options[:node] == 'all'
    nodes_to_check = NODES
  else
    if NODES.key?(options[:node])
      nodes_to_check = { options[:node] => NODES[options[:node]] }
    else
      log("Unknown node: #{options[:node]}", "ERROR")
      exit 1
    end
  end

  # Health-Checks durchführen
  all_alerts = []

  nodes_to_check.each do |node_id, node_config|
    log("Checking #{node_config['name']} (#{node_id})")

    # Ping
    if %w[ping all].include?(options[:check])
      if node_config["host"] != "localhost"
        ping_ok = check_ping(node_config["host"])
        log("  Ping: #{ping_ok ? 'OK' : 'FAILED'}")
      end
    end

    # SSH
    if %w[ssh all].include?(options[:check])
      ssh_ok = check_ssh(node_config)
      log("  SSH: #{ssh_ok ? 'OK' : 'FAILED'}")
    end

    # Metriken
    if %w[metrics all].include?(options[:check])
      metrics = get_node_metrics(node_config)

      if metrics["available"]
        log("  CPU: #{metrics['cpu'].round(1)}%") if metrics['cpu']
        log("  RAM: #{metrics['ram'].round(1)}%") if metrics['ram']
        log("  Disk: #{metrics['disk']}%") if metrics['disk']
        log("  Load: #{metrics['load']}") if metrics['load']
      else
        log("  Metrics: UNAVAILABLE")
      end

      # Alerts prüfen
      alerts = check_alerts(node_id, node_config, metrics)
      all_alerts.concat(alerts)
    end
  end

  # Alerts senden
  if options[:alert] && all_alerts.any?
    log("\nSending #{all_alerts.size} alerts...")
    all_alerts.each { |alert| send_alert(alert) }
  elsif all_alerts.any?
    log("\n#{all_alerts.size} alerts found (use --alert to send)")
  else
    log("\nAll nodes healthy!")
  end
end

main if __FILE__ == $PROGRAM_NAME
