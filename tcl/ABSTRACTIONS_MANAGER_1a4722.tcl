#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "298365b74c4699f5a92537c962e9c869834bac8f0cf22f18ef48fd6656ccc060", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "tcl"}
# ABSTRACTIONS_MANAGER.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Skill-Einstieg fuer den kanonischen Abstractions Manager.

set KANONISCHER_MANAGER "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py"

if {[info script] eq $::argv0} {
    if {![file isfile $KANONISCHER_MANAGER]} {
        puts stderr "Kanonischer Abstractions Manager fehlt: $KANONISCHER_MANAGER"
        exit 1
    }
    if {[catch {exec python3 $KANONISCHER_MANAGER {*}$::argv >@stdout 2>@stderr} result opts]} {
        set ec {}
        if {[dict exists $opts -errorcode]} {
            set ec [dict get $opts -errorcode]
        }
        if {[lindex $ec 0] eq "CHILDSTATUS"} {
            exit [lindex $ec 2]
        }
        puts stderr $result
        exit 1
    }
}
