#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "a351f05e5a06ae39d3fb2fe029e0fec566d561c40e915e182478664b27ffbb61", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "tcl"}
# websearch-research.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
# Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

# Websuche-Skript: Deep Research für Incidents
# Verwendung: ./websearch-research.tcl "Beschreibung des Problems"

proc jsonQuote {value} {
    set result "\""
    foreach character [split $value ""] {
        scan $character %c code
        switch -- $code {
            34 { append result {\"} }
            92 { append result {\\} }
            8  { append result {\b} }
            9  { append result {\t} }
            10 { append result {\n} }
            12 { append result {\f} }
            13 { append result {\r} }
            default {
                if {$code < 32} {
                    append result [format {\u%04x} $code]
                } else {
                    append result $character
                }
            }
        }
    }
    append result "\""
    return $result
}

proc appendSearchResult {outputFile apiKey payload includeContentType} {
    set filter {.choices[0].message.content // "Keine Ergebnisse"}
    if {$includeContentType} {
        set command [list curl -s -X POST https://openrouter.ai/api/v1/chat/completions \
            -H "Authorization: Bearer $apiKey" \
            -H "Content-Type: application/json" \
            -d $payload]
    } else {
        set command [list curl -s -X POST https://openrouter.ai/api/v1/chat/completions \
            -H "Authorization: Bearer $apiKey" \
            -d $payload]
    }

    if {[catch {
        exec {*}$command 2>/dev/null | jq -r $filter >> $outputFile
    } errorMessage]} {
        puts stderr $errorMessage
    }
}

set query [lindex $argv 0]
if {$query eq ""} {
    puts "Verwendung: $argv0 \"Problem Beschreibung\" \[OUTPUT_DIR\]"
    exit 1
}

set outputDir [lindex $argv 1]
if {$outputDir eq ""} {
    set outputDir ./research
}

catch {file mkdir $outputDir}

set now [clock seconds]
set outputFile [file join $outputDir "incident_[clock format $now -format {%Y%m%d_%H%M%S}].md"]

set file [open $outputFile w]
fconfigure $file -encoding utf-8
puts $file "# Incident Research"
puts $file "Datum: [clock format $now -format {%a %b %d %H:%M:%S %Z %Y}]"
puts $file "Query: $query"
puts $file ""
puts $file "## 1. Schnelle Recherche (EXA)"
close $file

set apiKey ""
if {[info exists ::env(OPENROUTER_API_KEY)]} {
    set apiKey $::env(OPENROUTER_API_KEY)
}

set escapedQuery [jsonQuote $query]
set exaPayload "{\"model\":\"openai/gpt-5.6-terra\",\"messages\":[{\"role\":\"user\",\"content\":$escapedQuery}],\"plugins\":[{\"id\":\"web\",\"engine\":\"exa\",\"max_results\":5}]}"
appendSearchResult $outputFile $apiKey $exaPayload 1

set file [open $outputFile a]
fconfigure $file -encoding utf-8
puts $file ""
puts $file "---"
puts $file ""
puts $file "## 2. Verifizierte Fakten (Perplexity)"
close $file

set perplexityQuery [jsonQuote "${query} troubleshooting"]
set perplexityPayload "{\"model\":\"perplexity/sonar:online\",\"messages\":[{\"role\":\"user\",\"content\":$perplexityQuery}]}"
appendSearchResult $outputFile $apiKey $perplexityPayload 0

puts ""
puts "Gespeichert in: $outputFile"
