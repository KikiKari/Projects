#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "a9fa7659b0d0034a19adba196703c4848732ad73f598323fd65b0dcb6d2fa1af", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "ruby"}
# websearch-monitor.sh — portiert nach ruby
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
# auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web-Suche-Skript: Server-Monitoring mit Tavily
# Verwendung: ./websearch-monitor.rb [TOPIC]

require 'json'
require 'net/http'
require 'open3'
require 'uri'

DEFAULT_TOPIC = 'Linux kernel security updates'

# Prüft, ob ein Kommando im PATH verfügbar ist (entspricht `command -v`)
def command_available?(cmd)
  ENV['PATH'].to_s.split(File::PATH_SEPARATOR).any? do |dir|
    path = File.join(dir, cmd)
    File.file?(path) && File.executable?(path)
  end
end

topic = ARGV[0] || DEFAULT_TOPIC

# Security-News prüfen
puts "Prüfe: #{topic}"

if command_available?('tvly')
  # Versuche zuerst Tavily CLI (stderr verwerfen, wie 2>/dev/null)
  begin
    stdout, _stderr, _status = Open3.capture3(
      'tvly', 'search', topic,
      '--topic', 'news',
      '--time-range', 'week',
      '--max-results', '5',
      '--include-answer', 'advanced'
    )
    data = JSON.parse(stdout)
    # jq: '.answer // "Keine Zusammenfassung verfügbar"'
    answer = data.is_a?(Hash) ? data['answer'] : nil
    puts answer || 'Keine Zusammenfassung verfügbar'
  rescue JSON::ParserError
    warn 'Ungültige JSON-Antwort von tvly'
  rescue Errno::ENOENT
    warn 'tvly konnte nicht gestartet werden'
  end
else
  # Fallback zu einfacher Web-Suche (SearXNG)
  begin
    query = URI.encode_www_form_component(topic)
    uri = URI("http://localhost:8888/search?q=#{query}&format=json")
    body = Net::HTTP.get(uri)
    data = JSON.parse(body)
    # jq: '.results[:3] | .[] | "\(.title)\n\(.url)"'
    results = data.is_a?(Hash) && data['results'].is_a?(Array) ? data['results'] : []
    results.first(3).each do |result|
      title = result.is_a?(Hash) ? result['title'] : nil
      url   = result.is_a?(Hash) ? result['url']   : nil
      puts "#{title}\n#{url}"
    end
  rescue StandardError
    puts 'SearXNG nicht verfügbar'
  end
end
