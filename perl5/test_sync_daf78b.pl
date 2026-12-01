#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "ed6a1a86f7c46d9bcb7c2b718aa27e322a5ff2da78bf38f1930502cba6f480dc", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "perl5"}
# test_sync.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
# auch in: OpenClaw@gateway2:scripts/test_sync.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use lib '/home/openclaw/.openclaw/workspace/scripts';

# Test für Sync-Script

# Füge das Verzeichnis zum Suchpfad hinzu
push @INC, '/home/openclaw/.openclaw/workspace/scripts';

# Lade das Modul
require "sync_clawhub_git.pl";

# Test: db-maintainer ClawHub → Git (DRY-RUN)
print "=== TEST: db-maintainer sync (DRY-RUN) ===\n";
my $skill = "db-maintainer";
my $result = sync_clawhub_git::sync_to_git($skill, 1); # dry_run = true
print "Result: " . ($result ? 'SUCCESS' : 'FAILED') . "\n";
print "\n=== LOG-Inhalt ===\n";

# Öffne und lese die Logdatei
open(my $fh, '<', '/home/openclaw/.openclaw/workspace/logs/sync.log') 
    or die "Kann Logdatei nicht öffnen: $!";
while (my $line = <$fh>) {
    print $line;
}
close($fh);
