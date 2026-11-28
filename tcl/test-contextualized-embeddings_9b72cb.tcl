#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "e144d09724ac93149f66af7695b09bc5634461edfeae1863735465b6af9cbdff", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "tcl"}
# test-contextualized-embeddings.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Ensure PERPLEXITY_API_KEY is set
if {![info exists env(PERPLEXITY_API_KEY)]} {
    error "PERPLEXITY_API_KEY is required"
}

set out [file join [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp"}] perplexity-contextualized-embeddings-test.json]

set payload [::json::write object {
    input [list [list {
        "OpenClaw can route web search through Perplexity."
        "The Perplexity MCP server exposes search and reasoning tools."
        "Contextualized embeddings improve document chunk retrieval."
    }]]
    model "pplx-embed-context-v1-4b"
}]

set code [::http::geturl https://api.perplexity.ai/v1/contextualizedembeddings \
    -headers [list Authorization "Bearer $env(PERPLEXITY_API_KEY)" Content-Type "application/json"] \
    -query $payload \
    -binary true \
    -timeout 30000]

set response [::http::data $code]
set status [::http::status $code]
::http::cleanup $code

set fd [open $out w]
puts $fd $response
close $fd

puts "contextualized_embeddings_http=$status"

set json [::json::json2dict $response]
dict set json keys [dict keys $json]
dict set json model [expr {[dict exists $json model] ? [dict get $json model] : "null"}]
dict set json document_count [expr {[dict exists $json data] ? [llength [dict get $json data]] : 0}]
dict set json first_chunk_count [expr {[dict exists $json data] ? [llength [lindex [dict get $json data] 0 data]] : 0}]
dict set json error [expr {[dict exists $json error] ? [dict get $json error] : "null"}]

puts [::json::write object $json]
