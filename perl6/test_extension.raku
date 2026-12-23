#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "0622887843904d330f37f9627ed6c139aa5e3ad1cd5e3063d42c551ffafc8e07", "source_sha256": "e40da9472467ff04ed03af0d26a89cb30104ee54d6e9d08cc920d9d89bfec9be", "target_language": "perl6"}
# test_extension.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_extension.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_extension.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use v6;

my $javascript-test = $*PROGRAM.parent.add('test_extension.cjs');

unless $javascript-test.f {
    note "Cannot find {$javascript-test}";
    exit 1;
}

my $process = run 'node', $javascript-test.Str;
exit $process.exitcode;
