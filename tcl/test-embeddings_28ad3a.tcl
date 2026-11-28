#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "79e8b0b7230f86bd4980fbfdc73d7b34566b54ea6b63c304346bb2845506d85a", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "tcl"}
# test-embeddings.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Prüfe ob PERPLEXITY_API_KEY gesetzt ist
if {![info exists env(PERPLEXITY_API_KEY)] || $env(PERPLEXITY_API_KEY) eq ""} {
    puts stderr "PERPLEXITY_API_KEY is required"
    exit 1
}

# Setze den Ausgabepfad
set tmpdir [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp"}]
set out [file join $tmpdir "perplexity-embeddings-test.json"]

# Erstelle das JSON-Payload
set payload "{\"input\":[\"Scientists explore the universe driven by curiosity.\",\"Curiosity compels us to seek explanations, not just observations.\",\"Historical discoveries began with curious questions.\",\"The pursuit of knowledge distinguishes human curiosity from mere stimulus response.\",\"Philosophy examines the nature of curiosity.\"],\"model\":\"pplx-embed-v1-4b\"}"

# Führe den HTTP-Request aus
set code [exec curl -sS -o $out -w "%{http_code}" \
    -X POST "https://api.perplexity.ai/v1/embeddings" \
    -H "Authorization: Bearer $env(PERPLEXITY_API_KEY)" \
    -H "Content-Type: application/json" \
    -d $payload]

# Gebe den HTTP-Statuscode aus
puts "embeddings_http=$code"

# Lese und parse die JSON-Antwort
set fp [open $out r]
set json_data [read $fp]
close $fp

# Extrahiere die benötigten Informationen aus der JSON-Antwort
if {[catch {::json::json2dict $json_data} parsed_json]} {
    # Wenn JSON-Parsing fehlschlägt, versuche es mit regex
    set keys_list [regexp -all -inline {\w+\":} $json_data]
    set keys {}
    foreach key_match $keys_list {
        lappend keys [string trim [string range $key_match 0 end-2] "\""]
    }
    
    if {[regexp {"model":\s*"([^"]+)"} $json_data -> model_value]} {
        set model $model_value
    } else {
        set model "null"
    }
    
    # Zähle die Anzahl der data-Elemente
    set data_count 0
    if {[regexp {"data":\s*$\[(.*?)\]} $json_data -> data_content]} {
        set items [split $data_content "\},\{"]
        set data_count [llength $items]
        # Wenn nur ein Element vorhanden ist, prüfe ob es wirklich existiert
        if {$data_count == 1 && $data_content eq ""} {
            set data_count 0
        }
    }
    
    # Bestimme die Dimension des ersten Embeddings
    set first_dim "null"
    if {[regexp {"embedding":\s*$\[(.*?)\]} $json_data -> embedding_content]} {
        set embed_items [split $embedding_content ","]
        set first_dim [llength $embed_items]
    }
    
    # Prüfe auf Fehler
    set error "null"
    if {[regexp {"error":\s*(\{[^}]+\})} $json_data -> error_content]} {
        set error $error_content
    }
    
    puts "{keys: \[[join $keys ", "]\], model: $model, item_count: $data_count, first_dim: $first_dim, error: $error}"
} else {
    # JSON erfolgreich geparst
    array set json_array $parsed_json
    
    # Extrahiere Keys
    set keys [array names json_array]
    
    # Extrahiere Model
    set model "null"
    if {[info exists json_array(model)] && $json_array(model) ne ""} {
        set model $json_array(model)
    }
    
    # Zähle Data-Items
    set item_count 0
    set first_dim "null"
    if {[info exists json_array(data)]} {
        # Da wir mit dict arbeiten, müssen wir die Struktur analysieren
        # Dies ist eine vereinfachte Annäherung
        if {[llength $json_array(data)] > 0} {
            set item_count [llength $json_array(data)]
            # Extrahiere erste Dimension
            set first_item [lindex $json_array(data) 0]
            if {[dict exists $first_item embedding]} {
                set embedding [dict get $first_item embedding]
                set first_dim [llength $embedding]
            }
        }
    }
    
    # Prüfe auf Fehler
    set error "null"
    if {[info exists json_array(error)] && $json_array(error) ne ""} {
        set error $json_array(error)
    }
    
    puts "{keys: \[[join $keys ", "]\], model: $model, item_count: $item_count, first_dim: $first_dim, error: $error}"
}
