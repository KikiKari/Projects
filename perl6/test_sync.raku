#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "3dc32c409a69284c8a7eaa599222c919856e5269a4de9127ed7b4d3c36a1f7a8", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "perl6"}
# test_sync.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
# auch in: OpenClaw@gateway2:scripts/test_sync.py
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

# Test: db-maintainer ClawHub → Git (DRY-RUN)
say "=== TEST: db-maintainer sync (DRY-RUN) ===";

my $python = q:to/PYTHON/;
import sys
sys.path.append('/home/openclaw/.openclaw/workspace/scripts')
from sync_clawhub_git import sync_to_git, log

result = sync_to_git("db-maintainer", dry_run=True)
print("__SYNC_RESULT__=" + ("1" if result else "0"))
PYTHON

my $process = run 'python3', '-c', $python, :out;
my $output = $process.out.slurp;
my $marker = '__SYNC_RESULT__=';
my $position = $output.index($marker);

die "sync_to_git konnte nicht ausgeführt werden\n" if $process.exitcode != 0;
die "Ergebnis von sync_to_git fehlt\n" unless $position.defined;

print $output.substr(0, $position);
my $result = $output.substr($position + $marker.chars).starts-with('1');
say "Result: " ~ ($result ?? 'SUCCESS' !! 'FAILED');

say "\n=== LOG-Inhalt ===";
say slurp('/home/openclaw/.openclaw/workspace/logs/sync.log');
