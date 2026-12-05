#!/usr/bin/env raku
# abstraction-provenance: {"artifact_sha256": "720c9d8d40d6e942447005efa4f0dc0113f835976ec78a3b9c69d50c281680da", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "perl6"}
# ABSTRACTIONS_MANAGER.py — portiert nach perl6
# Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

my constant KANONISCHER_MANAGER = "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py";

if $*PROGRAM.IO.absolute eq $?FILE.IO.absolute {
    unless KANONISCHER_MANAGER.IO.f {
        note "Kanonischer Abstractions Manager fehlt: {KANONISCHER_MANAGER}";
        exit 1;
    }

    my $proc = run "python3", "-c",
        'import runpy, sys; path = sys.argv[1]; sys.argv = sys.argv[2:]; runpy.run_path(path, run_name="__main__")',
        KANONISCHER_MANAGER, $*PROGRAM, |@*ARGS;
    exit $proc.exitcode;
}
