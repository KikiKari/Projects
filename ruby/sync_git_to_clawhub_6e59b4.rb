#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "298fa6551719104d5f6fe15b1bd8c0ccb6d2f814074e51093790ef72e46fc734", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "ruby"}
# sync_git_to_clawhub.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

# Sync die aktiven Skill-Repositories zu ClawHub.

$LOAD_PATH.unshift('/home/openclaw/.openclaw/workspace/scripts')
require 'sync_clawhub_git'

# Nur aktive Skill-Repositories synchronisieren.
git_repos = [
  "sub-agents-utils",
  "multi-nodes-utils",
]

# Check if in git/
git_path = "/home/openclaw/.openclaw/workspace/git"
git_repos.each do |repo|
  if File.exist?("#{git_path}/#{repo}")
    log("Syncing #{repo} from Git to ClawHub...")
    sync_to_clawhub(repo, dry_run: false)
    log("✅ #{repo} synced to ClawHub")
  end
end
