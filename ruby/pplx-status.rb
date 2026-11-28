#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "4cfee5f53496aed3919c0e6f411a0779f3cebf5d188876cf38d5c535b92d4962", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "ruby"}
# pplx-status.sh — portiert nach ruby
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Quick status of the codespace Perplexity daemon session.
require 'json'
require 'fileutils'

cfg = ENV['PERPLEXITY_CONFIG_DIR'] || "#{ENV['HOME']}/.perplexity-mcp"
profile = ENV['PERPLEXITY_PROFILE'] || 'codespace'
stat = "#{cfg}/profiles/#{profile}/daemon-status.json"

if File.exist?(stat)
  puts JSON.pretty_generate(JSON.parse(File.read(stat)))
else
  puts "no daemon-status.json at #{stat}"
end

puts "--- recent auth lines ---"
log_file = "#{cfg}/daemon.log"
if File.exist?(log_file)
  lines = []
  File.foreach(log_file) do |line|
    if line.match?(/Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in/i)
      lines << line.chomp
    end
  end
  puts lines.last(6)
end
