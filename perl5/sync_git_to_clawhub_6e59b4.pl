#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "5c958960366001ace75fa681678c166efb85922263033b4a8b7c5661622c7db6", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "perl5"}
# sync_git_to_clawhub.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# Sync die aktiven Skill-Repositories zu ClawHub.
use strict;
use warnings;
use utf8;
use lib '/home/openclaw/.openclaw/workspace/scripts';
require sync_clawhub_git;

# Nur aktive Skill-Repositories synchronisieren.
my @git_repos = (
    "sub-agents-utils",
    "multi-nodes-utils",
);

# Check if in git/
my $git_path = "/home/openclaw/.openclaw/workspace/git";
for my $repo (@git_repos) {
    if (-e "$git_path/$repo") {
        sync_clawhub_git::log("Syncing $repo from Git to ClawHub...");
        sync_clawhub_git::sync_to_clawhub($repo, dry_run => 0);
        sync_clawhub_git::log("✅ $repo synced to ClawHub");
    }
}
