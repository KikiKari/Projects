#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "ffd43e4fb6741c755741082ac4b4a2a50a1b1318b13669ee6659492dfd86ae9b", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "ruby"}
# sync_status.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Sync Status - Zeigt Status aller Skills

require 'json'
require 'pathname'
require 'set'

# Import der Sync-Funktionen
$LOAD_PATH.unshift('/home/openclaw/.openclaw/workspace/scripts')
begin
  require 'sync_clawhub_git'
rescue LoadError
  # Modul nicht vorhanden; get_file_hash wird in dieser Datei ohnehin nicht genutzt
end

CLAWHUB_DIR = Pathname.new('/home/openclaw/.openclaw/workspace/skills')
GIT_DIR = Pathname.new('/home/openclaw/.openclaw/workspace/git/skills')
STATE_FILE = Pathname.new('/home/openclaw/.openclaw/workspace/db/sync_state.json')

# Prüft Status eines Skills
def check_skill_status(skill_name)
  clawhub_path = CLAWHUB_DIR / skill_name
  git_path = GIT_DIR / skill_name

  status = {
    name: skill_name,
    in_clawhub: clawhub_path.exist?,
    in_git: git_path.exist?,
    has_git_repo: git_path.exist? ? (git_path / '.git').exist? : false,
    status: 'unknown',
    last_modified: {}
  }

  # Status bestimmen
  if status[:in_clawhub] && !status[:in_git]
    status[:status] = 'only_clawhub'
  elsif status[:in_git] && !status[:in_clawhub]
    status[:status] = 'only_git'
  elsif status[:in_clawhub] && status[:in_git]
    # Timestamps vergleichen
    begin
      clawhub_files = clawhub_path.glob('**/*', File::FNM_DOTMATCH).select(&:file?)
      git_files = git_path.glob('**/*', File::FNM_DOTMATCH).select { |p| p.file? && !p.to_s.include?('.git') }

      raise 'keine Dateien gefunden' if clawhub_files.empty? || git_files.empty?

      clawhub_mtime = clawhub_files.map { |p| p.mtime.to_f }.max
      git_mtime = git_files.map { |p| p.mtime.to_f }.max

      status[:last_modified][:clawhub] = Time.at(clawhub_mtime).strftime('%Y-%m-%d %H:%M:%S')
      status[:last_modified][:git] = Time.at(git_mtime).strftime('%Y-%m-%d %H:%M:%S')

      if (clawhub_mtime - git_mtime).abs < 60
        status[:status] = 'synced'
      elsif clawhub_mtime > git_mtime
        status[:status] = 'clawhub_newer'
      else
        status[:status] = 'git_newer'
      end
    rescue StandardError
      status[:status] = 'error'
    end
  end

  status
end

# Hauptfunktion
def main
  puts '=' * 80
  puts 'ClawHub ↔ Git Sync Status'
  puts '=' * 80
  puts "Zeitpunkt: #{Time.now.strftime('%Y-%m-%d %H:%M:%S')}"
  puts

  # Alle Skills finden
  all_skills = Set.new
  if CLAWHUB_DIR.exist?
    CLAWHUB_DIR.children.each do |d|
      all_skills << d.basename.to_s if d.directory? && !d.basename.to_s.start_with?('.')
    end
  end
  if GIT_DIR.exist?
    GIT_DIR.children.each do |d|
      all_skills << d.basename.to_s if d.directory? && !d.basename.to_s.start_with?('.')
    end
  end

  # Status-Kategorien
  categories = {
    'synced' => [],
    'clawhub_newer' => [],
    'git_newer' => [],
    'only_clawhub' => [],
    'only_git' => [],
    'error' => []
  }

  # Status für jeden Skill prüfen
  all_skills.sort.each do |skill|
    status = check_skill_status(skill)
    categories[status[:status]] << status
  end

  # Ausgabe
  puts "📊 Gesamt: #{all_skills.size} Skills"
  puts

  # Synchronisiert
  if categories['synced'].any?
    puts "✅ Synchronisiert (#{categories['synced'].size})"
    categories['synced'].each { |s| puts "   - #{s[:name]}" }
    puts
  end

  # ClawHub neuer
  if categories['clawhub_newer'].any?
    puts "🔄 ClawHub neuer (#{categories['clawhub_newer'].size})"
    categories['clawhub_newer'].each do |s|
      puts "   - #{s[:name]} (ClawHub: #{s[:last_modified][:clawhub]})"
    end
    puts
  end

  # Git neuer
  if categories['git_newer'].any?
    puts "🔄 Git neuer (#{categories['git_newer'].size})"
    categories['git_newer'].each do |s|
      puts "   - #{s[:name]} (Git: #{s[:last_modified][:git]})"
    end
    puts
  end

  # Nur in ClawHub
  if categories['only_clawhub'].any?
    puts "📦 Nur in ClawHub (#{categories['only_clawhub'].size})"
    categories['only_clawhub'].each { |s| puts "   - #{s[:name]}" }
    puts
  end

  # Nur in Git
  if categories['only_git'].any?
    puts "📁 Nur in Git (#{categories['only_git'].size})"
    categories['only_git'].each { |s| puts "   - #{s[:name]}" }
    puts
  end

  # Fehler
  if categories['error'].any?
    puts "❌ Fehler (#{categories['error'].size})"
    categories['error'].each { |s| puts "   - #{s[:name]}" }
    puts
  end

  # State-File Info
  if STATE_FILE.exist?
    state = JSON.parse(File.read(STATE_FILE))
    last_runs = (state['last_sync'] || {}).keys
    puts "📅 Letzter automatischer Sync: #{last_runs[-1]}" if last_runs.any?
  end

  puts '=' * 80
end

main if __FILE__ == $PROGRAM_NAME
