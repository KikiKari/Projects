#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "cc21578e9526325e51b6a0dc1dc39089ab2e3f34918a4f16a33515634a372109", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "tcl"}
# post-nodes-report.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
# auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Pfade
set DASHBOARD_PATH [file normalize [file join [file dirname $argv0] ../dashboards/nodes-overview.md]]
set REPORT_LOG [file normalize [file join [file dirname $argv0] ../logs/nodes-report.log]]

# Farbcodes
array set C [list \
    green  "\033\[32m" \
    yellow "\033\[33m" \
    red    "\033\[31m" \
    reset  "\033\[0m" \
]

proc postReport {} {
    global DASHBOARD_PATH REPORT_LOG C

    # Inhalt lesen
    if {[catch {open $DASHBOARD_PATH r} fh]} {
        puts stderr "${C(red)}❌ Fehler beim Lesen der Dashboard-Datei:${C(reset)} $fh"
        return
    }
    set content [read $fh]
    close $fh

    # JSON escapen und newlines umwandeln
    set json_content [string map {"\\" "\\\\" "\"" "\\\"" "\n" "\\n"} $content]
    set messageCmd "openclaw message send --target=main --message \"$json_content\""

    if {[catch {exec {*}$messageCmd} result]} {
        puts stderr "${C(red)}❌ Fehler beim Senden der Nachricht:${C(reset)} $result"
        set log_fh [open $REPORT_LOG a]
        puts $log_fh "\[[clock format [clock seconds] -format "%Y-%m-%dT%H:%M:%SZ"]\] Failed to post: $result"
        close $log_fh
    } else {
        puts "${C(green)}✅ Report erfolgreich im 'main'-Channel gepostet.${C(reset)}"
        set log_fh [open $REPORT_LOG a]
        puts $log_fh "\[[clock format [clock seconds] -format "%Y-%m-%dT%H:%M:%SZ"]\] Report posted."
        close $log_fh
    }
}

# Hauptausführung
puts "${C(yellow)}📤 Sende Nodes-Übersicht in 'main'...${C(reset)}"
postReport
