#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "48c6cc95ff6ff791010d8c4dfc7a1899b826154d328c8cbe3fde0a25c963130b", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "tcl"}
# websearch-research.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# Web Search Script: Deep Research für Incidents
# Verwendung: ./websearch-research.tcl "Beschreibung des Problems"

package require json
package require http
package require fileutil
package require clock

# Hilfsfunktion: String für JSON escapen
proc json_escape {str} {
    # Ersetze spezielle Zeichen für JSON
    regsub -all {\\} $str {\\\\} str
    regsub -all {"} $str {\\\"} str
    regsub -all {\n} $str {\\n} str
    regsub -all {\r} $str {\\r} str
    regsub -all {\t} $str {\\t} str
    return $str
}

# Hilfsfunktion: HTTP POST mit JSON
proc http_post_json {url headers body} {
    set token [http::formatQuery $body]
    set token [http::geturl $url -query $token -headers $headers -timeout 60]
    set result [http::data $token]
    http::cleanup $token
    return $result
}

# Hauptprogramm
if {[llength $argv] < 1} {
    puts "Verwendung: $argv0 \"Problem Beschreibung\" \[OUTPUT_DIR\]"
    exit 1
}

set QUERY [lindex $argv 0]
set OUTPUT_DIR [lindex $argv 1]
if {$OUTPUT_DIR eq ""} {
    set OUTPUT_DIR "./research"
}

# API-Schlüssel aus Umgebung
if {![info exists env(OPENROUTER_API_KEY)]} {
    puts "Fehler: Umgebungsvariable OPENROUTER_API_KEY nicht gesetzt."
    exit 1
}
set API_KEY $env(OPENROUTER_API_KEY)

# Verzeichnis erstellen
file mkdir $OUTPUT_DIR

# Dateiname mit Zeitstempel
set timestamp [clock format [clock seconds] -format "%Y%m%d_%H%M%S"]
set OUTPUT_FILE "$OUTPUT_DIR/incident_${timestamp}.md"

# Header in Markdown-Datei schreiben
set fp [open $OUTPUT_FILE "w"]
puts $fp "# Incident Research"
puts $fp "Datum: [clock format [clock seconds] -format "%Y-%m-%d %H:%M:%S"]"
puts $fp "Query: $QUERY"
puts $fp ""
close $fp

# Hilfsfunktion: Ergebnis an Datei anhängen
proc append_to_file {filename content} {
    set fp [open $filename "a"]
    puts $fp $content
    close $fp
}

# 1. EXA für schnelle Recherche
append_to_file $OUTPUT_FILE "## 1. Schnelle Recherche (EXA)"
append_to_file $OUTPUT_FILE ""

set url "https://openrouter.ai/api/v1/chat/completions"
set headers {
    Authorization "Bearer $API_KEY"
    Content-Type "application/json"
}
set body {
    "model": "openai/gpt-5.4-mini",
    "messages": [{"role": "user", "content": "[QUERY]"}],
    "plugins": [{"id": "web", "engine": "exa", "max_results": 5}]
}
# QUERY escapen und in JSON einsetzen
set escaped_query [json_escape $QUERY]
regsub -all {\[QUERY\]} $body $escaped_query body
set response [http_post_json $url $headers $body]

# JSON parsen und Inhalt extrahieren
if {[catch {json::json2dict $response} result]} {
    set content "Keine Ergebnisse"
} else {
    set content [dict get $result choices 0 message content]
    if {$content eq ""} {
        set content "Keine Ergebnisse"
    }
}
append_to_file $OUTPUT_FILE $content

append_to_file $OUTPUT_FILE ""
append_to_file $OUTPUT_FILE "---"

# 2. Verifizierte Quellen (Perplexity)
append_to_file $OUTPUT_FILE "## 2. Verifizierte Fakten (Perplexity)"
append_to_file $OUTPUT_FILE ""

set url "https://openrouter.ai/api/v1/chat/completions"
set headers {
    Authorization "Bearer $API_KEY"
    Content-Type "application/json"
}
set body {
    "model": "perplexity/sonar:online",
    "messages": [{"role": "user", "content": "[QUERY] troubleshooting"}]
}
set escaped_query [json_escape $QUERY]
regsub -all {\[QUERY\]} $body $escaped_query body
set response [http_post_json $url $headers $body]

# JSON parsen und Inhalt extrahieren
if {[catch {json::json2dict $response} result]} {
    set content "Keine Ergebnisse"
} else {
    set content [dict get $result choices 0 message content]
    if {$content eq ""} {
        set content "Keine Ergebnisse"
    }
}
append_to_file $OUTPUT_FILE $content

append_to_file $OUTPUT_FILE ""
append_to_file $OUTPUT_FILE "Gespeichert in: $OUTPUT_FILE"
