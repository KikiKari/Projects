#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "1b066d540e6b52a03d61109e1f236d4b7fb3588e16abbb8cb2f1731bf2dd2f20", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "ruby"}
# sync_agent.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Permanenter ClawHub ↔ Git Sync Agent
# Multi-Node fähig, stündliche Ausführung

require 'json'
require 'fileutils'
require 'pathname'
require 'digest'

# Füge das Skriptverzeichnis zum Suchpfad hinzu
$LOAD_PATH << '/home/openclaw/.openclaw/workspace/scripts'

# Importiere Sync-Funktionen
require 'sync_clawhub_git'

CLAWHUB_DIR = Pathname.new("/home/openclaw/.openclaw/workspace/skills")
GIT_DIR = Pathname.new("/home/openclaw/.openclaw/workspace/git/skills")
STATE_FILE = Pathname.new("/home/openclaw/.openclaw/workspace/db/sync_state.json")

# Reservierte Skill-Namen aus dem importierten Modul
RESERVED_SKILL_NAMES = SyncClawhubGit::RESERVED_SKILL_NAMES

def load_state
  # Lädt den Sync-State
  if STATE_FILE.exist?
    JSON.parse(STATE_FILE.read)
  else
    {"sync_history" => [], "pending" => []}
  end
end

def save_state(state)
  # Speichert den Sync-State
  # Stelle sicher, dass das Elternverzeichnis existiert (berücksichtige Symlinks zu bestehenden Verzeichnissen)
  unless STATE_FILE.dirname.directory?
    FileUtils.mkdir_p(STATE_FILE.dirname)
  end
  STATE_FILE.write(JSON.pretty_generate(state))
end

def get_all_skills
  # Findet alle Skills in beiden Verzeichnissen
  clawhub_skills = CLAWHUB_DIR.children.select do |d|
    d.directory? && !d.basename.to_s.start_with?('.') && 
    !RESERVED_SKILL_NAMES.include?(d.basename.to_s) && 
    (d + "SKILL.md").exist?
  end.map(&:basename).map(&:to_s).to_set

  git_skills = GIT_DIR.children.select do |d|
    d.directory? && !d.basename.to_s.start_with?('.') && 
    !RESERVED_SKILL_NAMES.include?(d.basename.to_s) && 
    (d + "SKILL.md").exist?
  end.map(&:basename).map(&:to_s).to_set

  clawhub_skills.union(git_skills)
end

def init_git_repo(skill_path, skill_name)
  # Initialisiert Git-Repo wenn nötig
  git_dir = skill_path + ".git"
  unless git_dir.exist?
    Dir.chdir(skill_path) do
      system("git", "init", out: File::NULL, err: File::NULL)
      system("git", "add", ".", out: File::NULL, err: File::NULL)
      system("git", "commit", "-m", "Initial commit: #{skill_name} skill", out: File::NULL, err: File::NULL)
    end
    SyncClawhubGit.log("Git initialized for #{skill_name}")
  end
end

def sync_skill_bidirectional(skill_name)
  # Bidirektionale Synchronisation eines Skills
  clawhub_path = CLAWHUB_DIR + skill_name
  git_path = GIT_DIR + skill_name
  
  # Fall 1: Nur in ClawHub → zu Git
  if clawhub_path.exist? && !git_path.exist?
    SyncClawhubGit.log("NEW in ClawHub: #{skill_name} → syncing to Git")
    if SyncClawhubGit.sync_to_git(skill_name, dry_run: false)
      init_git_repo(git_path, skill_name)
      return "synced_to_git"
    end
  
  # Fall 2: Nur in Git → zu ClawHub
  elsif git_path.exist? && !clawhub_path.exist?
    SyncClawhubGit.log("NEW in Git: #{skill_name} → syncing to ClawHub")
    if SyncClawhubGit.sync_to_clawhub(skill_name, dry_run: false)
      return "synced_to_clawhub"
    end
  
  # Fall 3: In beiden vorhanden
  elsif clawhub_path.exist? && git_path.exist?
    unless SyncClawhubGit.validate_skill(clawhub_path)
      SyncClawhubGit.log("Validation failed for ClawHub skill: #{skill_name}", "ERROR")
      return "error"
    end
    unless SyncClawhubGit.validate_skill(git_path)
      SyncClawhubGit.log("Validation failed for Git skill: #{skill_name}", "ERROR")
      return "error"
    end

    clawhub_changes = preview_changes(clawhub_path, git_path)
    git_changes = preview_changes(git_path, clawhub_path)

    if clawhub_changes.empty? && git_changes.empty?
      SyncClawhubGit.log("Content is identical for: #{skill_name}")
      return "no_change"
    end

    if !clawhub_changes.empty? && git_changes.empty?
      SyncClawhubGit.log("Content difference detected for: #{skill_name}")
      SyncClawhubGit.log("UPDATE: #{skill_name} ClawHub content is newer or different → syncing to Git")
      if SyncClawhubGit.sync_to_git(skill_name, dry_run: false)
        Dir.chdir(git_path) do
          system("git", "add", ".", out: File::NULL, err: File::NULL)
          system("git", "commit", "-m", "Sync from ClawHub content diff: #{Time.now.strftime('%Y-%m-%d %H:%M')}", out: File::NULL, err: File::NULL)
        end
        return "updated_git"
      end
      SyncClawhubGit.log("Failed to sync #{skill_name} to Git after content diff", "ERROR")
      return "error"
    end

    if !git_changes.empty? && clawhub_changes.empty?
      SyncClawhubGit.log("Content difference detected for: #{skill_name}")
      SyncClawhubGit.log("UPDATE: #{skill_name} Git content is newer or different → syncing to ClawHub")
      if SyncClawhubGit.sync_to_clawhub(skill_name, dry_run: false)
        return "updated_clawhub"
      end
      SyncClawhubGit.log("Failed to sync #{skill_name} to ClawHub after content diff", "ERROR")
      return "error"
    end

    SyncClawhubGit.log("Content difference detected for: #{skill_name}")
    if newest_mtime(clawhub_path) >= newest_mtime(git_path)
      SyncClawhubGit.log("UPDATE: #{skill_name} ClawHub content is newer or different → syncing to Git")
      if SyncClawhubGit.sync_to_git(skill_name, dry_run: false)
        Dir.chdir(git_path) do
          system("git", "add", ".", out: File::NULL, err: File::NULL)
          system("git", "commit", "-m", "Sync from ClawHub content diff: #{Time.now.strftime('%Y-%m-%d %H:%M')}", out: File::NULL, err: File::NULL)
        end
        return "updated_git"
      end
    else
      SyncClawhubGit.log("UPDATE: #{skill_name} Git content is newer or different → syncing to ClawHub")
      if SyncClawhubGit.sync_to_clawhub(skill_name, dry_run: false)
        return "updated_clawhub"
      end
    end

    SyncClawhubGit.log("Failed to resolve content diff for #{skill_name}", "ERROR")
    return "error"
  end
  
  "no_change"
end

# --- Hinzufügen dieser Hilfsfunktion ---
def get_hashes(skill_dir)
  # Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner.
  hashes = {}
  SyncClawhubGit.iter_sync_files(skill_dir).each do |file_path, rel_path|
    hashes[rel_path.to_s] = SyncClawhubGit.get_file_hash(file_path)
  end
  hashes
end

def preview_changes(source_dir, target_dir)
  # Berechnet Sync-Änderungen in einer Richtung, ohne zu schreiben.
  changes = []
  SyncClawhubGit.iter_sync_files(source_dir).each do |src_file, rel_path|
    tgt_file = target_dir + rel_path
    if !tgt_file.exist?
      changes << "ADD #{rel_path}"
    elsif SyncClawhubGit.get_file_hash(src_file) != SyncClawhubGit.get_file_hash(tgt_file)
      changes << "UPDATE #{rel_path}"
    end
  end
  changes
end

def newest_mtime(skill_dir)
  # Ermittelt die neueste mtime über alle relevanten Dateien.
  mtimes = SyncClawhubGit.iter_sync_files(skill_dir).map do |file_path, _|
    File.mtime(file_path)
  end
  mtimes.empty? ? 0.0 : mtimes.max.to_f
end

def main
  # Hauptfunktion des Sync-Agents mit Dry-Run Phase
  SyncClawhubGit.log("=== ClawHub ↔ Git Sync Agent gestartet ===")
  
  # Load previous state
  state = load_state
  all_skills = get_all_skills
  SyncClawhubGit.log("Gefundene Skills: #{all_skills.size}")
  
  # Dry-Run Phase: only report changes, no actual modifications
  SyncClawhubGit.log("--- Dry-Run Phase Start ---")
  all_skills.sort.each do |skill|
    # Perform dry-run sync in both directions to capture potential changes
    SyncClawhubGit.sync_to_git(skill, dry_run: true)
    SyncClawhubGit.sync_to_clawhub(skill, dry_run: true)
  end
  SyncClawhubGit.log("--- Dry-Run Phase End ---")
  
  results = {
    "synced_to_git" => [],
    "synced_to_clawhub" => [],
    "updated_git" => [],
    "updated_clawhub" => [],
    "no_change" => [],
    "errors" => []
  }
  
  # Actual Sync Phase
  all_skills.sort.each do |skill|
    begin
      result = sync_skill_bidirectional(skill)
      results[result] << skill
    rescue => e
      SyncClawhubGit.log("ERROR syncing #{skill}: #{e}", "ERROR")
      results["errors"] << skill
    end
  end
  
  # Zusammenfassung
  SyncClawhubGit.log("\n=== SYNC ZUSAMMENFASSUNG ===")
  SyncClawhubGit.log("Neu in Git: #{results['synced_to_git'].size} - #{results['synced_to_git']}")
  SyncClawhubGit.log("Neu in ClawHub: #{results['synced_to_clawhub'].size} - #{results['synced_to_clawhub']}")
  SyncClawhubGit.log("Git aktualisiert: #{results['updated_git'].size} - #{results['updated_git']}")
  SyncClawhubGit.log("ClawHub aktualisiert: #{results['updated_clawhub'].size} - #{results['updated_clawhub']}")
  SyncClawhubGit.log("Keine Änderung: #{results['no_change'].size}")
  SyncClawhubGit.log("Fehler: #{results['errors'].size} - #{results['errors']}")
  
  # State speichern
  state["sync_history"] ||= []
  state["sync_history"] << {
    "timestamp" => Time.now.iso8601,
    "results" => results
  }
  # Nur letzte 100 Einträge behalten
  state["sync_history"] = state["sync_history"][-100..-1] if state["sync_history"].size > 100
  save_state(state)
  
  SyncClawhubGit.log("=== Sync Agent beendet ===\n")
end

main if __FILE__ == $0
