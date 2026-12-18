#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "52649c66810b6a922d8359484285794831a65bcce66a1e1d8653cafbf7bac93c", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "perl6"}
# sync_git_to_clawhub.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# Sync die aktiven Skill-Repositories zu ClawHub.

my @git_repos = <sub-agents-utils multi-nodes-utils>;

my $git_path = "/home/openclaw/.openclaw/workspace/git";

for @git_repos -> $repo {
    if "$git_path/$repo".IO.e {
        my $py = qq:to/PY/;
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import sync_to_clawhub, log
log("Syncing $repo from Git to ClawHub...")
sync_to_clawhub("$repo", dry_run=False)
log("✅ $repo synced to ClawHub")
PY
        my $proc = run 'python3', '-c', $py;
        $proc.wait;
        exit $proc.exitcode if $proc.exitcode != 0;
    }
}
