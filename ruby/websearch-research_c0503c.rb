#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "e4322a9870977ca81fe5998467ab5c304a4e74bc5dc06ebe5da86e69313700e0", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "ruby"}
# websearch-research.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.rb "Beschreibung des Problems"

require "fileutils"
require "json"
require "net/http"
require "time"
require "uri"

query = ARGV[0]
output_dir = ARGV[1] || "./research"

if query.nil? || query.empty?
  puts "Verwendung: #{$PROGRAM_NAME} \"Problem Beschreibung\" [OUTPUT_DIR]"
  exit 1
end

FileUtils.mkdir_p(output_dir)
output_file = File.join(output_dir, "incident_#{Time.now.strftime('%Y%m%d_%H%M%S')}.md")

File.open(output_file, "w") do |file|
  file.puts "# Incident Research"
  file.puts "Datum: #{Time.now.strftime('%a %b %e %H:%M:%S %Z %Y')}"
  file.puts "Query: #{query}"
  file.puts
end

# 1. EXA für schnelle Recherche
File.open(output_file, "a") do |file|
  file.puts "## 1. Schnelle Recherche (EXA)"
end

def request_content(payload, api_key, content_type: "application/json")
  uri = URI("https://openrouter.ai/api/v1/chat/completions")
  request = Net::HTTP::Post.new(uri)
  request["Authorization"] = "Bearer #{api_key}"
  request["Content-Type"] = content_type
  request.body = JSON.generate(payload)

  response_body = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https") do |http|
    http.request(request).body
  end

  parsed = JSON.parse(response_body)
  content = parsed.dig("choices", 0, "message", "content")
  return "Keine Ergebnisse" if content.nil?

  content.is_a?(String) ? content : JSON.generate(content)
rescue StandardError
  ""
end

api_key = ENV["OPENROUTER_API_KEY"]

exa_result = request_content(
  {
    "model" => "openai/gpt-5.6-terra",
    "messages" => [{ "role" => "user", "content" => query }],
    "plugins" => [{ "id" => "web", "engine" => "exa", "max_results" => 5 }]
  },
  api_key
)

File.open(output_file, "a") do |file|
  file.puts exa_result
  file.puts
  file.puts "---"
  file.puts
end

# 2. Verifizierte Quellen (Perplexity) falls verfügbar
File.open(output_file, "a") do |file|
  file.puts "## 2. Verifizierte Fakten (Perplexity)"
end

perplexity_result = request_content(
  {
    "model" => "perplexity/sonar:online",
    "messages" => [{ "role" => "user", "content" => "#{query} troubleshooting" }]
  },
  api_key,
  content_type: "application/x-www-form-urlencoded"
)

File.open(output_file, "a") do |file|
  file.puts perplexity_result
  file.puts
end

puts "Gespeichert in: #{output_file}"
