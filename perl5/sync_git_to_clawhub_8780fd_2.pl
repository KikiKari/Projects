#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "5b4764b40ab7ceb15f472ad198be00e7d3b17feaa6f831464c3ae4969e50724a", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "perl5"}
# sync_git_to_clawhub.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

my $scripts_path = '/home/openclaw/.openclaw/workspace/scripts';

sub log {
    my ($msg) = @_;
    my $py = <<'PY';
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import log
log(sys.argv[1])
PY
    system('python3', '-c', $py, $msg);
}

sub sync_to_clawhub {
    my ($repo, %opts) = @_;
    my $dry_run = $opts{dry_run} ? 'True' : 'False';
    my $py = <<'PY';
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import sync_to_clawhub
sync_to_clawhub(sys.argv[1], dry_run=(sys.argv[2] == 'True'))
PY
    system('python3', '-c', $py, $repo, $dry_run);
}

# Die 4 Git-Repos die zu ClawHub müssen
my @git_repos = (
    "abstractions-utils",
    "sub-agents-utils",
    "multi-nodes-utils",
    "Abstraktionen"
);

# Check if in git/
my $git_path = "/home/openclaw/.openclaw/workspace/git";
for my $repo (@git_repos) {
    if (-e "$git_path/$repo") {
        log("Syncing $repo from Git to ClawHub...");
        # Rename für sync function
        if ($repo eq "Abstraktionen") {
            next;  # Skip - ist kein Skill
        }
        sync_to_clawhub($repo, dry_run => 0);
        log("✅ $repo synced to ClawHub");
    }
}
