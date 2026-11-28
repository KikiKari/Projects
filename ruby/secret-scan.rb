#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "71798e5d5a8a2c6ddce59a5564653699e9d32032c5b964e44855309eba7ed84e", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "ruby"}
# secret-scan.mjs — portiert nach ruby
# Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

require "pathname"
require "set"

ROOT = Pathname.new(__dir__).parent
SKIPPED = Set.new([
  "node_modules",
  ".next",
  ".git",
  ".pytest_cache",
  "__pycache__",
  "media-production/raw",
  "media-production/private",
])
PATTERNS = [
  /sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}/,
  /(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}/,
  /ELEVENLABS_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}/,
  /WAVESPEED_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}/,
]
FINDINGS = []

def walk(dir, relative = "")
  dir.children.each do |entry|
    rel = File.join(relative, entry.basename.to_s)
    next if entry.basename.to_s == ".env" ||
            (entry.basename.to_s.start_with?(".env.") && entry.basename.to_s != ".env.example") ||
            SKIPPED.any? do |item|
              rel == item ||
                rel.start_with?("#{item}#{File::SEPARATOR}") ||
                rel.split(File::SEPARATOR).include?(item)
            end

    if entry.directory?
      walk(entry, rel)
    elsif entry.size < 2_000_000
      content = File.read(entry, encoding: "UTF-8")
      PATTERNS.each do |pattern|
        FINDINGS << rel if pattern.match?(content)
      end
    end
  end
rescue Errno::EACCES, Errno::ENOENT
  # Ignore inaccessible or missing files
end

walk(ROOT)

if FINDINGS.any?
  STDERR.puts "Secret-Scan fehlgeschlagen: #{FINDINGS.uniq.join(", ")}"
  exit 1
end

puts "Secret-Scan bestanden."
