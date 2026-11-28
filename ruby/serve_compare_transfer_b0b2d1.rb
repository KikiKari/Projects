#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "85ed617e52a733bbc1dba0255705e6f92b45a13b24766f9ca23419422a012d48", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "ruby"}
# serve_compare_transfer.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

require 'find'
require 'pathname'

COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare"
TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
HOST_IP = "89.58.15.220"
PORT = "80"
SELF_PATH = File.realpath(__FILE__)

files = []
Find.find(COMPARE_DIR) do |path|
  if File.file?(path) && path != SELF_PATH
    files << path
  end
end

files.sort!

if files.empty?
  puts "Keine Dateien in #{COMPARE_DIR} gefunden."
  exit 1
end

puts
puts "Bereitgestellte Dateien aus #{COMPARE_DIR}:"
files.each do |src|
  puts "- #{File.basename(src)}"
end

puts
puts "Copy/Paste auf anderem Gateway (Download nach #{TRANSFER_DIR}):"
files.each do |src|
  file = File.basename(src)
  puts "curl -fL --retry 3 --connect-timeout 10 -o #{TRANSFER_DIR}/#{file} http://#{HOST_IP}:#{PORT}/#{file}"
end

puts
puts "Server auf Port #{PORT} aktiv. Beenden mit STRG+C."
puts

Dir.chdir(COMPARE_DIR)

# Starte HTTP Server
require 'webrick'
server = WEBrick::HTTPServer.new(
  :Port => PORT.to_i,
  :BindAddress => "0.0.0.0",
  :DocumentRoot => COMPARE_DIR
)

trap("INT") { server.shutdown }

server.start
