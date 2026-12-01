#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "66a59d64f63f93c51eca835f79314b62e24306b757c02ca85f349bd60f204f31", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "ruby"}
# test_sync_real.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
# auch in: OpenClaw@gateway2:scripts/test_sync_real.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Test echte Synchronisation

$LOAD_PATH << '/home/openclaw/.openclaw/workspace/scripts'
require './sync_clawhub_git'

# Test: db-maintainer ClawHub → Git (ECHT)
puts "=== TEST: db-maintainer sync (REAL) ==="
skill = "db-maintainer"
result = sync_to_git(skill, false)
puts "Result: #{result ? 'SUCCESS' : 'FAILED'}"

# Prüfe Ergebnis
target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer"
if File.exist?(target)
  puts "\n✅ Git-Repo erstellt: #{target}"
  Dir.glob("#{target}/**/*", File::FNM_DOTMATCH).sort.each do |path|
    next if File.basename(path) == '.' || File.basename(path) == '..'
    
    level = path.gsub(target, '').count('/')
    indent = ' ' * 2 * level
    if File.directory?(path)
      puts "#{indent}#{File.basename(path)}/"
    else
      subindent = ' ' * 2 * (level + 1)
      puts "#{subindent}#{File.basename(path)}"
    end
  end
end
