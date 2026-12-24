#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "09dc28aceb211a5e1996a4951698375f090669fb1f1f531c18f147074452ff6e", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "perl6"}
# test_sync_real.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
# auch in: OpenClaw@gateway2:scripts/test_sync_real.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

say "=== TEST: db-maintainer sync (REAL) ===";

my $python = q:to/PYTHON/;
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import sync_to_git, log

result = sync_to_git("db-maintainer", dry_run=False)
sys.exit(0 if result else 10)
PYTHON

my $proc = run 'python3', '-c', $python;
my $exit-code = $proc.exitcode;

if $exit-code == 0 {
    say "Result: SUCCESS";
} elsif $exit-code == 10 {
    say "Result: FAILED";
} else {
    exit $exit-code;
}

my $target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer".IO;

if $target.e {
    say "\n✅ Git-Repo erstellt: $target";

    sub walk-tree(IO::Path $path, Int $level --> Nil) {
        my @entries = $path.dir;
        my @dirs = @entries.grep(*.d);
        my @files = @entries.grep(*.f);

        for @files -> $file {
            say (' ' x (2 * ($level + 1))) ~ $file.basename;
        }

        for @dirs -> $dir {
            say (' ' x (2 * ($level + 1))) ~ $dir.basename ~ '/';
            walk-tree($dir, $level + 1);
        }
    }

    say $target.basename ~ '/';
    walk-tree($target, 0);
}
