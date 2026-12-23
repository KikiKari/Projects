#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "fc64ff2fb42602358eae02b8a06ef7fd997e6ebffefcaaf5f3953bd3112e18b6", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "ruby"}
# sync_clawhub_git.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

# Bidirektionale ClawHub ↔ Git Synchronisation

require 'digest'
require 'fileutils'
require 'optparse'

# Konfiguration
CLAWHUB_DIR = '/home/openclaw/.openclaw/workspace/skills'
GIT_DIR = '/home/openclaw/.openclaw/workspace/git/skills'
BACKUP_DIR = '/home/openclaw/.openclaw/workspace/backups/sync'
LOG_FILE = '/home/openclaw/.openclaw/workspace/logs/sync-agent.log'

# Verzeichnisse erstellen
FileUtils.mkdir_p(GIT_DIR)
FileUtils.mkdir_p(BACKUP_DIR)
FileUtils.mkdir_p(File.dirname(LOG_FILE))

# Protokollierung
def log(message, level = 'INFO')
  entry = "[#{Time.now.strftime('%Y-%m-%d %H:%M:%S')}] [#{level}] #{message}"
  puts entry
  File.open(LOG_FILE, 'a') { |file| file.write("#{entry}\n") }
end

# Validierung
def validate_skill(skill_dir)
  unless File.exist?(File.join(skill_dir, 'SKILL.md'))
    log("Validation failed: #{File.basename(skill_dir)} missing SKILL.md", 'ERROR')
    return false
  end

  true
end

# Backup
def create_backup(source, skill_name)
  timestamp = Time.now.strftime('%Y%m%d_%H%M%S')
  backup_path = File.join(BACKUP_DIR, "#{skill_name}_#{timestamp}")

  if File.exist?(backup_path)
    begin
      FileUtils.rm_rf(backup_path)
      log("Removed existing backup: #{backup_path}")
    rescue StandardError => e
      log("Failed to remove existing backup #{backup_path}: #{e}", 'ERROR')
      return false
    end
  end

  begin
    copy_tree(source, backup_path, ignore_git: false)
    log("Backup created: #{backup_path}")
    true
  rescue StandardError => e
    log("Backup failed: #{e}", 'ERROR')
    false
  end
end

# Verzeichnisbaum kopieren; optional .git-Verzeichnisse auslassen
def copy_tree(source, target, ignore_git: true)
  FileUtils.mkdir_p(target)

  Dir.children(source).each do |name|
    next if ignore_git && name == '.git'

    source_path = File.join(source, name)
    target_path = File.join(target, name)

    if File.directory?(source_path)
      copy_tree(source_path, target_path, ignore_git: ignore_git)
      FileUtils.chmod(File.stat(source_path).mode, target_path)
      FileUtils.utime(File.stat(source_path).atime, File.stat(source_path).mtime, target_path)
    else
      FileUtils.mkdir_p(File.dirname(target_path))
      FileUtils.copy_file(source_path, target_path, true)
    end
  end
end

# SHA-256-Hash einer Datei
def get_file_hash(file_path)
  Digest::SHA256.file(file_path).hexdigest
end

# Änderungen zwischen Quelle und Ziel ermitteln
def find_changes(source, target)
  changes = []

  walk = lambda do |directory, relative_path|
    Dir.children(directory).each do |name|
      source_path = File.join(directory, name)

      if File.directory?(source_path)
        next if File.symlink?(source_path)

        child_relative_path = relative_path == '.' ? name : File.join(relative_path, name)
        walk.call(source_path, child_relative_path)
      else
        target_path = File.join(target, relative_path, name)
        change_path = "#{relative_path}/#{name}"

        if !File.exist?(target_path)
          changes << "ADD #{change_path}"
        elsif get_file_hash(source_path) != get_file_hash(target_path)
          changes << "UPDATE #{change_path}"
        end
      end
    end
  end

  walk.call(source, '.')
  changes
end

# Sync-Richtung ClawHub → Git
def sync_to_git(skill_name, dry_run = true)
  source = File.join(CLAWHUB_DIR, skill_name)
  target = File.join(GIT_DIR, skill_name)

  return false unless validate_skill(source)

  create_backup(target, skill_name) if !dry_run && File.exist?(target)

  changes = find_changes(source, target)

  if dry_run
    log("DRY-RUN: #{skill_name} - #{changes.length} changes")
    changes.each { |change| log("  #{change}") }
    return true
  end

  log("SYNC: #{skill_name} - Applying #{changes.length} changes")
  copy_tree(source, target)
  log("SYNC: #{skill_name} - Complete")
  true
end

# Sync-Richtung Git → ClawHub
def sync_to_clawhub(skill_name, dry_run = true)
  source = File.join(GIT_DIR, skill_name)
  target = File.join(CLAWHUB_DIR, skill_name)

  return false unless validate_skill(source)

  create_backup(target, skill_name) if !dry_run && File.exist?(target)

  changes = find_changes(source, target)

  if dry_run
    log("DRY-RUN: #{skill_name} - #{changes.length} changes")
    changes.each { |change| log("  #{change}") }
    return true
  end

  log("SYNC: #{skill_name} - Applying #{changes.length} changes")
  copy_tree(source, target)
  log("SYNC: #{skill_name} - Complete")
  true
end

# Hauptfunktion
def main
  options = {}

  parser = OptionParser.new do |opts|
    opts.banner = 'Usage: sync_clawhub_git.rb --skill SKILL --direction DIRECTION [options]'
    opts.description = 'Bidirektionaler Sync ClawHub ↔ Git'
    opts.on('--skill NAME', 'Skill name') { |value| options[:skill] = value }
    opts.on('--direction DIRECTION', %w[to-git to-clawhub]) { |value| options[:direction] = value }
    opts.on('--dry-run', 'Nur Änderungen anzeigen') { options[:dry_run] = true }
    opts.on('--force', 'Ohne Backup') { options[:force] = true }
  end

  parser.parse!

  unless options[:skill] && options[:direction]
    warn parser.to_s
    exit 2
  end

  log("Starting sync: #{options[:skill]} (#{options[:direction]})")

  success =
    if options[:direction] == 'to-git'
      sync_to_git(options[:skill], options.fetch(:dry_run, false))
    else
      sync_to_clawhub(options[:skill], options.fetch(:dry_run, false))
    end

  unless success
    log('Sync failed', 'ERROR')
    exit 1
  end

  log('Sync completed')
end

main if $PROGRAM_NAME == __FILE__
