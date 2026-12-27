#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "d8c40ec0931b8403537a8b2c80eff8959b86e0feef5aa741a42795236947381f", "source_sha256": "33748cf0f21a3e30b437a3c37b0ee80afb7d64596a8903cf655efb1cb9f198d0", "target_language": "perl6"}
# test_extension.cjs — portiert nach perl6
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_extension.cjs
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

my $javascript-test = $*PROGRAM.parent.add('test_extension.cjs');

unless $javascript-test.f {
    note "Missing JavaScript test file: $javascript-test";
    exit 1;
}

my $result = run 'node', $javascript-test.Str;
exit $result.exitcode;
