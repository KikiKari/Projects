#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "c8e3fdcfb1590d77eee151199e09182d96e754c16ac26beea7f0f4fdcea08f20", "source_sha256": "ba74b2bb339699e66959623b351fec8a249e90cc46a3fe7f2de464c6bf6ee557", "target_language": "perl6"}
# test_background_runtime.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_background_runtime.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_background_runtime.cjs
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

use v6;

my $source = $*PROGRAM.parent.add('test_background_runtime.cjs');

die "Required JavaScript test file not found: {$source}\n"
    unless $source.f;

my $proc = run 'node', '--test', $source.Str;
exit $proc.exitcode;
