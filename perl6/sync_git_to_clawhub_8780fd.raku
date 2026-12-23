#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "7aceabea1e5ffa6575d265682eedc01416e4078ca483114e01bc777beb55ffef", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "perl6"}
# sync_git_to_clawhub.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

# Sync die 4 Git-Repos zu ClawHub

my $bridge = q:to/PYTHON/;
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import sync_to_clawhub, log

action, value = sys.argv[1:3]
if action == "log":
    log(value)
elif action == "sync":
    sync_to_clawhub(value, dry_run=False)
PYTHON

sub call-clawhub(Str:D $action, Str:D $value --> Nil) {
    my $proc = run 'python3', '-c', $bridge, $action, $value;
    die "ClawHub-Aufruf fehlgeschlagen (Exit-Code {$proc.exitcode})"
        unless $proc.exitcode == 0;
}

# Importiere das Modul bereits vor der Repo-Prüfung.
call-clawhub('init', '');

# Die 4 Git-Repos, die zu ClawHub müssen
my @git-repos =
    'abstractions-utils',
    'sub-agents-utils',
    'multi-nodes-utils',
    'Abstraktionen';

# Check if in git/
my $git-path = '/home/openclaw/.openclaw/workspace/git';

for @git-repos -> $repo {
    if "{$git-path}/$repo".IO.e {
        call-clawhub('log', "Syncing $repo from Git to ClawHub...");
        # Rename für sync function
        if $repo eq 'Abstraktionen' {
            next;  # Skip - ist kein Skill
        }
        call-clawhub('sync', $repo);
        call-clawhub('log', "✅ $repo synced to ClawHub");
    }
}
