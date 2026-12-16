#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "01310a8a32a4d7d66074d974e151f2c3a044e5ece477b37b05ca82ac217416a8", "source_sha256": "5a841c728d9c1585b5c3191e88fdd38cf887a0d51560ce803b8c0172412bef3d", "target_language": "ruby"}
# check_nodes.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/multi-nodes-utils/scripts/check_nodes.py
# auch in: OpenClaw@gateway2:skills/multi-nodes-utils/scripts/check_nodes.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Node-Status Checker - Prüft Verfügbarkeit aller Nodes

require 'json'
require 'open3'
require 'timeout'
require 'time'
require 'optparse'

# Node-Konfiguration (sollte aus config file geladen werden)
NODES = {
  "node1" => {
    "always_available" => true,
    "capacity" => "medium",
    "priority" => 2,
    "description" => "Gateway-Master"
  },
  "node2" => {
    "always_available" => true,
    "capacity" => "medium",
    "priority" => 3,
    "description" => "Stable Worker"
  },
  "node3" => {
    "always_available" => false,
    "capacity" => "medium",
    "priority" => 4,
    "description" => "Bald verfügbar (nach Reorganisation)"
  },
  "node5" => {
    "always_available" => false,
    "capacity" => "low",
    "priority" => 5,
    "device" => "Redmi Note 11S",
    "description" => "Mobile (bei Internet verfügbar)"
  },
  "node7" => {
    "always_available" => true,
    "capacity" => "high",
    "priority" => 1,
    "description" => "Docker Hauptarbeitspferd (bald verfügbar)"
  }
}.freeze

# Führt einen Befehl aus und liefert [stdout, stderr, status] zurück.
# Bricht nach timeout_seconds ab und beendet den Prozess hart.
def run_command(cmd, timeout_seconds)
  stdout = +""
  stderr = +""
  status = nil

  Open3.popen3(*cmd) do |stdin, out, err, wait_thr|
    stdin.close
    out_thread = Thread.new { stdout << out.read.to_s }
    err_thread = Thread.new { stderr << err.read.to_s }

    begin
      Timeout.timeout(timeout_seconds) { status = wait_thr.value }
    rescue Timeout::Error
      begin
        Process.kill("KILL", wait_thr.pid)
      rescue Errno::ESRCH
        # Prozess war bereits beendet
      end
      out_thread.kill
      err_thread.kill
      raise
    end

    out_thread.join
    err_thread.join
  end

  [stdout, stderr, status]
end

# Prüft Status eines einzelnen Nodes
def check_node_status(node_id)
  begin
    stdout, _stderr, status = run_command(["openclaw", "nodes", "status", node_id], 5)

    lowered = stdout.downcase
    is_online = status.success? && (lowered.include?("online") || lowered.include?("active"))

    response = stdout.empty? ? "No response" : stdout.strip[0, 100]

    {
      "id" => node_id,
      "online" => is_online,
      "available" => NODES.fetch(node_id).fetch("always_available", false),
      "response" => response
    }
  rescue Timeout::Error
    {
      "id" => node_id,
      "online" => false,
      "available" => NODES.fetch(node_id).fetch("always_available", false),
      "response" => "Timeout"
    }
  rescue StandardError => e
    {
      "id" => node_id,
      "online" => false,
      "available" => NODES.fetch(node_id).fetch("always_available", false),
      "response" => "Error: #{e.message}"
    }
  end
end

# Gibt Node-Status als Tabelle aus
def print_table(nodes_status)
  puts "\n" + "=" * 90
  puts "#{'Node'.ljust(8)} #{'Status'.ljust(12)} #{'Verfügbar'.ljust(12)} #{'Kapazität'.ljust(10)} #{'Priorität'.ljust(10)} Gerät/Beschreibung"
  puts "=" * 90

  nodes_status.each do |status|
    node_id = status["id"]
    config = NODES[node_id]

    status_icon = status["online"] ? "🟢 Online" : "🔴 Offline"
    avail_icon = status["available"] ? "✅ Immer" : "📱 Bedingt"
    capacity = config.fetch("capacity", "unknown")
    priority = config.fetch("priority", "-")
    device = config.fetch("device", config.fetch("description", ""))

    puts "#{node_id.ljust(8)} #{status_icon.ljust(12)} #{avail_icon.ljust(12)} #{capacity.to_s.ljust(10)} #{priority.to_s.ljust(10)} #{device}"
  end

  puts "=" * 90
  puts "\nGeprüft am: #{Time.now.strftime('%Y-%m-%d %H:%M:%S')}"
end

# Gibt Node-Status als JSON aus
def print_json(nodes_status)
  output = {
    "timestamp" => Time.now.iso8601(6),
    "nodes" => {}
  }

  nodes_status.each do |status|
    node_id = status["id"]
    output["nodes"][node_id] = {
      "status" => status,
      "config" => NODES[node_id]
    }
  end

  puts JSON.pretty_generate(output)
end

def main
  options = { format: "table", save: nil }

  parser = OptionParser.new do |opts|
    opts.banner = "Usage: check_nodes.rb [options]"
    opts.on("-f", "--format FORMAT", "Output format") do |value|
      unless %w[table json].include?(value)
        warn "argument --format/-f: invalid choice: '#{value}' (choose from 'table', 'json')"
        exit 2
      end
      options[:format] = value
    end
    opts.on("-s", "--save FILE", "Save to file") do |value|
      options[:save] = value
    end
  end

  begin
    parser.parse!(ARGV)
  rescue OptionParser::ParseError => e
    warn e.message
    exit 2
  end

  unless ARGV.empty?
    warn "unrecognized arguments: #{ARGV.join(' ')}"
    exit 2
  end

  puts "🔍 Prüfe Node-Status..."

  # Prüfe alle Nodes
  nodes_status = []
  NODES.keys.sort.each do |node_id|
    print "  → #{node_id}... "
    $stdout.flush
    status = check_node_status(node_id)
    nodes_status << status
    puts status["online"] ? "✓" : "✗"
  end

  # Ausgabe
  if options[:format] == "table"
    print_table(nodes_status)
  else
    print_json(nodes_status)
  end

  # Speichern
  if options[:save]
    output = {
      "timestamp" => Time.now.iso8601(6),
      "nodes" => nodes_status.each_with_object({}) { |s, acc| acc[s["id"]] = s }
    }
    File.write(options[:save], JSON.pretty_generate(output))
    puts "\n💾 Gespeichert: #{options[:save]}"
  end

  # Zusammenfassung
  online_count = nodes_status.count { |s| s["online"] }
  puts "\n📊 Zusammenfassung: #{online_count}/#{nodes_status.length} Nodes online"
end

main if __FILE__ == $PROGRAM_NAME
