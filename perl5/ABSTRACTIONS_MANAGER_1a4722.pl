#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "9cfc26a013be45df3ed09cb335ee6d96216ce5d3d8be6838bbb33bca83271cac", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "perl5"}
# ABSTRACTIONS_MANAGER.py — portiert nach perl5
# Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# Skill-Einstieg fuer den kanonischen Abstractions Manager.

my $KANONISCHER_MANAGER = "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py";

if (! -f $KANONISCHER_MANAGER) {
    print STDERR "Kanonischer Abstractions Manager fehlt: $KANONISCHER_MANAGER\n";
    exit 1;
}

# Entspricht runpy.run_path(..., run_name="__main__"):
# das kanonische Python-Skript als Hauptprogramm ausfuehren.
my $status = system("python3", $KANONISCHER_MANAGER);
if ($status == -1) {
    print STDERR "Kanonischer Abstractions Manager konnte nicht gestartet werden: $!\n";
    exit 1;
}
if ($status & 127) {
    # Kindprozess wurde durch ein Signal beendet.
    exit(128 + ($status & 127));
}
exit($status >> 8);
