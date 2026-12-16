#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "17a6846ed63fb5b4cd4d99a7f7bcdbbf78ff81e087eeb9d4982850a26ebb18af", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "ruby"}
# websearch-crawl.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
# auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Website Crawling mit Firecrawl
# Verwendung: ./websearch-crawl.rb <URL> [OUTPUT_DIR]

require 'net/http'
require 'json'
require 'fileutils'
require 'date'
require 'uri'

website_url = ARGV[0]
output_dir = ARGV[1] || './crawled'

firecrawl_api_key = ENV['FIRECRAWL_API_KEY']
if firecrawl_api_key.nil? || firecrawl_api_key.empty?
  env_file = File.expand_path('~/.openclaw/openclaw.env')
  if File.exist?(env_file)
    line = File.readlines(env_file).find { |l| l.include?('OPENROUTER') }
    firecrawl_api_key = line.split('"')[1] if line
  end
end

if website_url.nil? || website_url.empty?
  puts "Verwendung: #{$0} <URL> [OUTPUT_DIR]"
  exit 1
end

FileUtils.mkdir_p(output_dir)
puts "Crawling #{website_url}..."

# Crawl starten
uri = URI('https://api.firecrawl.dev/v1/crawl')
http = Net::HTTP.new(uri.host, uri.port)
http.use_ssl = true
request = Net::HTTP::Post.new(uri)
request['Authorization'] = "Bearer #{firecrawl_api_key}"
request['Content-Type'] = 'application/json'
request.body = {
  url: website_url,
  limit: 100,
  scrapeOptions: { formats: ['markdown'] }
}.to_json

crawl_response = http.request(request).body

begin
  crawl_json = JSON.parse(crawl_response)
rescue JSON::ParserError
  crawl_json = {}
end

crawl_id = crawl_json['id']
if crawl_id.nil? || crawl_id.empty?
  puts "Fehler: Crawl konnte nicht gestartet werden"
  puts JSON.pretty_generate(crawl_json)
  exit 1
end

puts "Crawl ID: #{crawl_id}"

# Status prüfen
loop do
  status_uri = URI("https://api.firecrawl.dev/v1/crawl/#{crawl_id}")
  status_http = Net::HTTP.new(status_uri.host, status_uri.port)
  status_http.use_ssl = true
  status_request = Net::HTTP::Get.new(status_uri)
  status_request['Authorization'] = "Bearer #{firecrawl_api_key}"
  status_response = status_http.request(status_request).body

  begin
    status_json = JSON.parse(status_response)
  rescue JSON::ParserError
    status_json = {}
  end

  status = status_json['status'] || 'unknown'
  puts "Status: #{status}"

  if status == 'completed'
    filename = File.join(output_dir, "#{Date.today.strftime('%Y%m%d')}_crawl.json")
    File.write(filename, status_response)
    puts "Gespeichert in #{output_dir}"
    break
  elsif status == 'failed'
    puts "Crawl fehlgeschlagen"
    exit 1
  end
  sleep 5
end
