#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "44172b4e367aa2dc06dea539c56a02b1f39f270e50b93a8ab9f8425d9aad46a4", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "ruby"}
# serve_compare_transfer.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

require 'find'
require 'pathname'
require 'webrick'

COMPARE_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare"
TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
HOST_IP = "152.53.145.65"
PORT = 80
SELF_PATH = File.realpath(__FILE__)

files = []
Find.find(COMPARE_DIR) do |path|
  if File.file?(path) && path != SELF_PATH
    files << path
  end
  if File.directory?(path)
    Find.prune if Pathname.new(path).relative_path_from(Pathname.new(COMPARE_DIR)).to_s.count('/') >= 1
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

Dir.chdir(COMPAR_DIR) do
  server = WEBrick::HTTPServer.new(
    Port: PORT,
    BindAddress: '0.0.0.0',
    DocumentRoot: '.'
  )

  trap('INT') { server.shutdown }
  server.start
end
