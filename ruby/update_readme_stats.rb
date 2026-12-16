#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "d08681881669ea8f02690c5a65e6681d278c280143e650567951602ba8bdd5e6", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "ruby"}
# update_readme_stats.py — portiert nach ruby
# Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Fetch ClawHub stats and update README.md download counts and security status.

require 'net/http'
require 'uri'
require 'json'

API_BASE = "https://clawhub.ai/api/v1"
TOKEN = ENV.fetch("CLAWHUB_TOKEN", "")

SKILLS = [
  ["Cluster Gateway",           "cluster-gateway"],
  ["MCP Tool Utils",            "mcp-tool-utils"],
  ["Reports Creator",           "reports-creator"],
  ["Relay Node",                "relay-node"],
  ["JSON Utils",                "json-utils"],
  ["Log Collector",             "log-collector"],
  ["TikTok Live Monitor",       "tiktok-live-monitor"],
  ["Doc Scraper",               "doc-scraper"],
  ["Workspace Database Manager","workspace-database-manager"],
  ["Scripting Utils",           "scripting-utils"]
]

def fetch_skill(slug)
  url = "#{API_BASE}/skills/#{slug}"

  5.times do
    uri = URI.parse(url)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")
    http.open_timeout = 10
    http.read_timeout = 10

    req = Net::HTTP::Get.new(uri.request_uri)
    req["Authorization"] = "Bearer #{TOKEN}" unless TOKEN.empty?
    req["Accept"] = "application/json"

    res = http.request(req)

    case res
    when Net::HTTPSuccess
      return JSON.parse(res.body)
    when Net::HTTPRedirection
      location = res["location"]
      raise "Redirect without Location" if location.nil? || location.empty?
      url = URI.join(url, location).to_s
    else
      raise "HTTP Error #{res.code}: #{res.message}"
    end
  end

  raise "Too many redirects"
end

def parse_skill(data)
  skill   = data["skill"] || {}
  stats   = skill["stats"] || {}
  version = data.dig("latestVersion", "version") || "1.0.0"
  mod     = data["moderation"]

  downloads = stats["downloads"] || 0

  if mod.nil?
    security = "✅ Pass"
  elsif mod["isMalwareBlocked"]
    security = "🚫 Blocked"
  else
    security = "🔍 Review"
  end

  {
    "downloads" => downloads,
    "version"   => version.start_with?("v") ? version : "v#{version}",
    "security"  => security
  }
end

def main
  stats = {}
  errors = 0

  SKILLS.each do |name, slug|
    begin
      data = fetch_skill(slug)
      s = parse_skill(data)
      stats[slug] = s
      puts "  OK  #{slug}: #{s['downloads']} downloads, #{s['version']}, #{s['security']}"
    rescue => exc
      warn "  ERR #{slug}: #{exc}"
      errors += 1
    end
  end

  if stats.empty?
    warn "No data fetched — aborting."
    exit 1
  end

  content = File.open("README.md", "r:UTF-8") { |f| f.read }

  SKILLS.each do |name, slug|
    next unless stats.key?(slug)

    dl = stats[slug]["downloads"]
    pattern = /(\|\s*\[?#{Regexp.escape(name)}\]?[^|]*\|[^|]*\|)\s*\d+\s*(\|)/i
    new_content = content.gsub(pattern, "\\1 #{dl} \\2")

    if new_content != content
      content = new_content
      puts "  Updated: #{name} -> #{dl}"
    end
  end

  File.open("README.md", "w:UTF-8") { |f| f.write(content) }
  puts "Done: #{stats.length} skills, #{errors} errors."
end

main if __FILE__ == $PROGRAM_NAME
