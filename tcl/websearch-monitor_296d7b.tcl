#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "f797ea1ac616da270108d0e0ea88a0c82d5e2f50ddf684e54aa3e685d9aab014", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "tcl"}
# websearch-monitor.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
# auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Web-Suchskript: Server-Monitoring mit Tavily
# Verwendung: ./websearch-monitor.tcl [TOPIC]

set topic "Linux kernel security updates"
if {[llength $argv] > 0 && [lindex $argv 0] ne ""} {
    set topic [lindex $argv 0]
}

# Sicherheitsnachrichten prüfen
puts "Prüfe: $topic"

proc runPipeline {pipeline} {
    if {[catch {open $pipeline r} channel]} {
        return [list 0 ""]
    }

    set output [read $channel]
    set status [catch {close $channel}]
    return [list [expr {!$status}] $output]
}

# Zuerst Tavily CLI versuchen
if {[auto_execok tvly] ne ""} {
    set pipeline [list | tvly search $topic \
        --topic news \
        --time-range week \
        --max-results 5 \
        --include-answer advanced 2>/dev/null | jq -r {.answer // "Keine Zusammenfassung verfügbar"}]
    lassign [runPipeline $pipeline] status output
    puts -nonewline $output
} else {
    # Fallback auf eine einfache Websuche
    set query [string map [list " " +] $topic]
    set url "http://localhost:8888/search?q=${query}&format=json"
    set pipeline [list | curl -s $url 2>/dev/null | jq -r {.results[:3] | .[] | "\(.title)\n\(.url)"}]
    lassign [runPipeline $pipeline] status output
    puts -nonewline $output
    if {!$status} {
        puts "SearXNG nicht verfügbar"
    }
}
