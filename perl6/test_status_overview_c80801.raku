#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "ca4cd24cda89eaaf8864787e884a726b15ade526b15535d39676211c7009b15b", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "perl6"}
# test_status_overview.cjs — portiert nach perl6
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
# Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

use v6;

my $source = $?FILE.IO.absolute.parent.add('test_status_overview.cjs');
die "Die JavaScript-Testdatei wurde nicht gefunden: $source\n" unless $source.e;

my $proc = run 'node', '--test', $source.Str;
exit $proc.exitcode;
