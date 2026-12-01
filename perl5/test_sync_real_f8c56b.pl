#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "7911a1afba75052c369042ed4a87077ef2a27e2186737a3414f54ad72a3b9279", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "perl5"}
# test_sync_real.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
# auch in: OpenClaw@gateway2:scripts/test_sync_real.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use lib '/home/openclaw/.openclaw/workspace/scripts';

# Test echte Synchronisation

# Lade das Modul sync_clawhub_git
require sync_clawhub_git;

# Test: db-maintainer ClawHub → Git (ECHT)
print "=== TEST: db-maintainer sync (REAL) ===\n";
my $skill = "db-maintainer";
my $result = sync_clawhub_git::sync_to_git($skill, 0); # dry_run = false
print "Result: " . ($result ? 'SUCCESS' : 'FAILED') . "\n";

# Prüfe Ergebnis
my $target = "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer";
if (-d $target) {
    print "\n✅ Git-Repo erstellt: $target\n";
    
    # Verzeichnisstruktur anzeigen
    opendir(my $dh, $target) or die "Kann Verzeichnis $target nicht öffnen: $!";
    my @entries = readdir($dh);
    closedir($dh);
    
    # Sortieren und aktuelles sowie übergeordnetes Verzeichnis ignorieren
    @entries = grep { $_ ne '.' && $_ ne '..' } @entries;
    @entries = sort @entries;
    
    foreach my $entry (@entries) {
        my $full_path = "$target/$entry";
        if (-d $full_path) {
            print "$entry/\n";
            
            # Unterverzeichnisse und Dateien anzeigen
            opendir(my $sub_dh, $full_path) or die "Kann Verzeichnis $full_path nicht öffnen: $!";
            my @sub_entries = readdir($sub_dh);
            closedir($sub_dh);
            
            @sub_entries = grep { $_ ne '.' && $_ ne '..' } @sub_entries;
            @sub_entries = sort @sub_entries;
            
            foreach my $sub_entry (@sub_entries) {
                print "  $sub_entry\n";
            }
        } elsif (-f $full_path) {
            print "$entry\n";
        }
    }
}
