#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "403d7a6ab46f587c6b62a827618bb5dad71b08bc7356ec19f71903cb483895c6", "source_sha256": "38f82799f0ca285828fb717a736b87169329e2393ab0778a9019dae9e817c6ec", "target_language": "perl6"}
# tiktok-common.js — portiert nach perl6
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-common.js
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

use v6;

# Wiederverwendung der Normalisierung, des Ladens, der Selektoren, der URLs
# und des Ergebnisvertrags des Basis-Skills, damit beide Extraktoren
# identische Eingaben konsistent klassifizieren.
my $common = $?FILE.IO.parent
    .add('../../tiktok-live/scripts/tiktok-common.rakumod')
    .resolve;

EVALFILE($common.Str);
