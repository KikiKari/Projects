#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "812b9995899478b4b9c66f99c7734fe6808e8016fec69cdf29e290f441af1230", "source_sha256": "c46a458cc9e1022b130a67b867b90b80af403cadde65b4fe937e465291d13218", "target_language": "perl6"}
# test_hook_recovery.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_hook_recovery.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_hook_recovery.cjs
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

use Test;

my $source = $?FILE.IO.parent.add('test_hook_recovery.cjs');

plan 1;

my $result = run 'node', '--test', $source.Str, :out, :err;
my $stdout = $result.out.slurp-rest;
my $stderr = $result.err.slurp-rest;

diag $stdout if $stdout.chars;
diag $stderr if $stderr.chars;
ok $result.exitcode == 0, 'hook recovery tests pass';
