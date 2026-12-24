#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "ae7fb598f6008903c13bed092e0c43e4cb0c325435e4ec6df9f8f49cf66563a6", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "perl5"}
# test_status_overview.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

use FindBin qw($RealBin $Script);
use File::Spec;

(my $test_file = File::Spec->catfile($RealBin, $Script)) =~ s/\.pl\z/.cjs/;
die "Die JavaScript-Testdatei wurde nicht gefunden: $test_file\n" unless -f $test_file;

my $node = $ENV{NODE_BINARY} || 'node';
exec { $node } $node, '--test', $test_file, @ARGV
    or die "Node.js konnte nicht gestartet werden: $!\n";
