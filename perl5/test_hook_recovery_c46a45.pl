#!/usr/bin/env perl
# abstraction-provenance: {"artifact_sha256": "92c3e8bad07685e9958a373b5694e898c62b0a3e347ad0fbf4dbaac87221189d", "source_sha256": "c46a458cc9e1022b130a67b867b90b80af403cadde65b4fe937e465291d13218", "target_language": "perl5"}
# test_hook_recovery.cjs — portiert nach perl5
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_hook_recovery.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_hook_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;
use FindBin qw($RealBin);
use File::Spec;

my $node = 'node';
my $source = File::Spec->catfile($RealBin, 'test_hook_recovery.cjs');

exec { $node } $node, '--test', $source
    or die "Unable to run Node.js test suite: $!";
