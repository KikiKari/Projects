#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "2de3d49a76483b001fd5ecfce1690cdc4aefcfcfbe097c69501aa7d5ae215777", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "ruby"}
# websearch-research.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.rb "Beschreibung des Problems"

require 'net/http'
require 'uri'
require 'json'
require 'fileutils'
require 'time'

query = ARGV[0]
output_dir = ARGV[1] || './research'

if query.nil? || query.empty?
  puts "Verwendung: #{$0} \"Problem Beschreibung\" [OUTPUT_DIR]"
  exit 1
end

FileUtils.mkdir_p(output_dir)
output_file = File.join(output_dir, "incident_#{Time.now.strftime('%Y%m%d_%H%M%S')}.md")

def call_openrouter(api_key, payload)
  uri = URI('https://openrouter.ai/api/v1/chat/completions')
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = true
  request = Net::HTTP::Post.new(uri)
  request['Authorization'] = "Bearer #{api_key}"
  request['Content-Type'] = 'application/json'
  request.body = JSON.generate(payload)
  response = http.request(request)
  data = JSON.parse(response.body)
  content = data.dig('choices', 0, 'message', 'content')
  content.nil? || content.empty? ? 'Keine Ergebnisse' : content
rescue StandardError
  'Keine Ergebnisse'
end

api_key = ENV['OPENROUTER_API_KEY']

File.open(output_file, 'w') do |f|
  f.puts '# Incident Research'
  f.puts "Datum: #{Time.now}"
  f.puts "Query: #{query}"
  f.puts ''

  # 1. EXA für schnelle Recherche
  f.puts '## 1. Schnelle Recherche (EXA)'
  payload1 = {
    'model' => 'openai/gpt-5.4-mini',
    'messages' => [{ 'role' => 'user', 'content' => query }],
    'plugins' => [{ 'id' => 'web', 'engine' => 'exa', 'max_results' => 5 }]
  }
  f.puts call_openrouter(api_key, payload1)
  f.puts ''
  f.puts '---'

  # 2. Verifizierte Quellen (Perplexity) falls verfügbar
  f.puts '## 2. Verifizierte Fakten (Perplexity)'
  payload2 = {
    'model' => 'perplexity/sonar:online',
    'messages' => [{ 'role' => 'user', 'content' => "#{query} troubleshooting" }]
  }
  f.puts call_openrouter(api_key, payload2)
  f.puts ''
end

puts "Gespeichert in: #{output_file}"
