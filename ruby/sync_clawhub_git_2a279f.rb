#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c0672328d64930a217ef32384529e62572aef1bd20a65a82cea28f2e7e20c8f1", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "ruby"}
# sync_clawhub_git.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
# auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

# Bidirektionale ClawHub ↔ Git Synchronisation

require "digest"
require "fileutils"
require "optparse"
require "pathname"

# Pfade relativ zu diesem Repository auflösen, damit der Helfer sowohl im
# gehosteten Workspace als auch in Umgebungen ohne /workspace-Mount funktioniert.
WORKSPACE_ROOT = Pathname.new(File.expand_path("../..", __FILE__))
CLAWHUB_DIR = WORKSPACE_ROOT / "skills"
GIT_DIR = WORKSPACE_ROOT / "git" / "skills"
BACKUP_DIR = WORKSPACE_ROOT / "backups" / "sync"
LOG_FILE = WORKSPACE_ROOT / "logs" / "sync-agent.log"
IGNORED_NAMES = [".git", ".clawhub", "node_modules", "__pycache__", ".pytest_cache"].freeze
RESERVED_SKILL_NAMES = ["github-clones", "skills", "backups", ".restore", "git", "Abstraktionen"].freeze
PRESERVED_TARGET_NAMES = IGNORED_NAMES

# Verzeichnisse erstellen
FileUtils.mkdir_p(GIT_DIR)
FileUtils.mkdir_p(BACKUP_DIR)
FileUtils.mkdir_p(LOG_FILE.dirname)

# Logging
def log(message, level = "INFO")
  timestamp = Time.now.strftime("%Y-%m-%d %H:%M:%S")
  entry = "[#{timestamp}] [#{level}] #{message}"
  puts(entry)
  File.open(LOG_FILE, "a") { |file| file.write("#{entry}\n") }
end

# Validierung
def validate_skill(skill_dir)
  # Prüft die Skill-Struktur – SKILL.md ist erforderlich, scripts/ optional.
  skill_name = skill_dir.basename.to_s

  if RESERVED_SKILL_NAMES.include?(skill_name)
    log("Validation failed: #{skill_name} is reserved and must not be synced as a skill", "ERROR")
    return false
  end

  unless (skill_dir / "SKILL.md").exist?
    log("Validation failed: #{skill_name} missing SKILL.md", "ERROR")
    return false
  end

  true
end

def ignored_path?(path)
  path.each_filename.any? { |part| IGNORED_NAMES.include?(part) } ||
    path.extname == ".pyc"
end

def generated_duplicate_path?(root, rel_path)
  # Erkennt erzeugte doppelte Ordner wie <skill>/<skill> oder scripts/scripts.
  parts = rel_path.each_filename.to_a
  return false if parts.empty?
  return true if parts[0] == root.basename.to_s

  (1...parts.length).any? { |index| parts[index] == parts[index - 1] }
end

def iter_sync_files(root)
  return enum_for(__method__, root) unless block_given?
  return unless root.directory?

  walk = lambda do |current_root, rel_root|
    entries = Dir.children(current_root)
    directories = []
    files = []

    entries.each do |name|
      path = current_root / name
      if File.directory?(path)
        directories << name
      else
        files << name
      end
    end

    directories.reject! do |directory|
      directory.start_with?("__pycache__") ||
        IGNORED_NAMES.include?(directory) ||
        generated_duplicate_path?(root, rel_root / directory)
    end

    unless ignored_path?(rel_root)
      files.each do |file|
        next if IGNORED_NAMES.include?(file) || file.end_with?(".pyc")

        file_path = current_root / file
        rel_path = rel_root / file
        next if ignored_path?(rel_path)
        next if generated_duplicate_path?(root, rel_path)
        next if file == "SKILL.md" && rel_path.to_s != "SKILL.md"
        next unless File.file?(file_path)

        yield file_path, rel_path
      end
    end

    directories.each do |directory|
      child_root = current_root / directory
      # os.walk folgt standardmäßig keinen Verzeichnis-Symlinks.
      next if File.symlink?(child_root)

      walk.call(child_root, rel_root / directory)
    end
  end

  walk.call(root, Pathname.new("."))
end

def copy_ignore_names(names)
  names.select { |name| IGNORED_NAMES.include?(name) || name.end_with?(".pyc") }
end

def reset_sync_target(target)
  # Veraltete synchronisierte Inhalte entfernen und lokale Metadaten bewahren.
  FileUtils.mkdir_p(target)

  Dir.children(target).each do |child|
    next if PRESERVED_TARGET_NAMES.include?(child)

    path = target / child
    if File.directory?(path) && !File.symlink?(path)
      FileUtils.rm_r(path)
    else
      File.unlink(path)
    end
  end
end

def copy_sync_files(source, target)
  reset_sync_target(target)

  iter_sync_files(source).each do |src_file, rel_path|
    dest_file = target / rel_path
    FileUtils.mkdir_p(dest_file.dirname)
    FileUtils.cp(src_file, dest_file, preserve: true)
  end
end

def copy_backup_tree(source, destination)
  FileUtils.mkdir_p(destination)

  Dir.children(source).each do |name|
    next if IGNORED_NAMES.include?(name) || name.end_with?(".pyc")

    src_path = source / name
    dest_path = destination / name

    if File.directory?(src_path)
      copy_backup_tree(src_path, dest_path)
      File.utime(File.atime(src_path), File.mtime(src_path), dest_path)
    else
      FileUtils.cp(src_path, dest_path, preserve: true)
    end
  end
end

# Backup
def create_backup(source, skill_name)
  # Erstellt ein Backup eines Skills.
  timestamp = Time.now.strftime("%Y%m%d_%H%M%S")
  backup_path = BACKUP_DIR / "#{skill_name}_#{timestamp}"

  # Backup-Verzeichnis löschen, falls es bereits existiert.
  if backup_path.exist?
    begin
      FileUtils.rm_r(backup_path)
      log("Removed existing backup: #{backup_path}")
    rescue StandardError => e
      log("Failed to remove existing backup #{backup_path}: #{e}", "ERROR")
      return false
    end
  end

  begin
    copy_backup_tree(source, backup_path)
    log("Backup created: #{backup_path}")
    true
  rescue StandardError => e
    log("Backup failed: #{e}", "ERROR")
    false
  end
end

# Hash-Vergleich
def get_file_hash(file_path)
  # SHA256-Hash einer Datei.
  return "" unless File.file?(file_path)

  begin
    digest = Digest::SHA256.new
    File.open(file_path, "rb") do |file|
      while (chunk = file.read(4096))
        digest.update(chunk)
      end
    end
    digest.hexdigest
  rescue StandardError => e
    log("Failed to hash #{file_path}: #{e}", "ERROR")
    ""
  end
end

def sync_skill(source, target, skill_name, dry_run)
  return false unless validate_skill(source)

  # Vor Änderungen ein Backup erstellen, aber nur, wenn das Ziel existiert.
  create_backup(target, skill_name) if !dry_run && target.exist?

  changes = []
  iter_sync_files(source).each do |src_file, rel_path|
    tgt_file = target / rel_path
    if !tgt_file.exist?
      changes << "ADD #{rel_path}"
    elsif get_file_hash(src_file) != get_file_hash(tgt_file)
      changes << "UPDATE #{rel_path}"
    end
  end

  if dry_run
    log("DRY-RUN: #{skill_name} - #{changes.length} changes")
    changes.each { |change| log("  #{change}") }
    return true
  end

  log("SYNC: #{skill_name} - Applying #{changes.length} changes")
  copy_sync_files(source, target)
  log("SYNC: #{skill_name} - Complete")
  true
end

# Sync-Richtung ClawHub → Git
def sync_to_git(skill_name, dry_run = true)
  sync_skill(CLAWHUB_DIR / skill_name, GIT_DIR / skill_name, skill_name, dry_run)
end

# Sync-Richtung Git → ClawHub
def sync_to_clawhub(skill_name, dry_run = true)
  sync_skill(GIT_DIR / skill_name, CLAWHUB_DIR / skill_name, skill_name, dry_run)
end

# Hauptfunktion
def main
  options = {}

  parser = OptionParser.new do |opts|
    opts.banner = "Usage: #{File.basename($PROGRAM_NAME)} --skill SKILL --direction {to-git,to-clawhub} [options]"
    opts.description = "Bidirektionaler Sync ClawHub ↔ Git"
    opts.on("--skill NAME", "Skill name") { |value| options[:skill] = value }
    opts.on("--direction DIRECTION", %w[to-git to-clawhub], "Sync direction") do |value|
      options[:direction] = value
    end
    opts.on("--dry-run", "Nur Änderungen anzeigen") { options[:dry_run] = true }
    opts.on("--force", "Ohne Backup") { options[:force] = true }
  end

  begin
    parser.parse!
    unless options[:skill] && options[:direction]
      raise OptionParser::MissingArgument, "--skill and --direction are required"
    end
  rescue OptionParser::ParseError => e
    warn "#{parser}: #{e.message}"
    exit 2
  end

  skill_name = options[:skill]
  dry_run = options.fetch(:dry_run, false)

  log("Starting sync: #{skill_name} (#{options[:direction]})")

  success =
    if options[:direction] == "to-git"
      sync_to_git(skill_name, dry_run)
    else
      sync_to_clawhub(skill_name, dry_run)
    end

  unless success
    log("Sync failed", "ERROR")
    exit 1
  end

  log("Sync completed")
end

main if $PROGRAM_NAME == __FILE__
