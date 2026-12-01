#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "e92f1c2f9a838af2d769f987f9a0f09b4da9307b995941241026909c446d9b75", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "tcl"}
# test-search.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

package require http
package require json
package require json::write

# Set strict error handling
if {![info exists env(PERPLEXITY_API_KEY)] || $env(PERPLEXITY_API_KEY) eq ""} {
    puts stderr "PERPLEXITY_API_KEY is required"
    exit 1
}

# Get command line arguments or defaults
set query [expr {[llength $argv] > 0 ? [lindex $argv 0] : "Perplexity API Platform"}]
set max_results [expr {[info exists env(PERPLEXITY_MAX_RESULTS)] ? $env(PERPLEXITY_MAX_RESULTS) : 3}]
set max_tokens_per_page [expr {[info exists env(PERPLEXITY_MAX_TOKENS_PER_PAGE)] ? $env(PERPLEXITY_MAX_TOKENS_PER_PAGE) : 256}]

# Determine temporary file path
set tmpdir [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp"}]
set out [file join $tmpdir "perplexity-search-test.json"]

# Create JSON payload
set payload [json::write object \
    query $query \
    max_results [expr {int($max_results)}] \
    max_tokens_per_page [expr {int($max_tokens_per_page)}]]

# Setup HTTP request
::http::register https 443 [list ::http::socket -tls 1]
set token [::http::geturl "https://api.perplexity.ai/search" \
    -method POST \
    -headers [list \
        Authorization "Bearer $env(PERPLEXITY_API_KEY)" \
        Content-Type "application/json"] \
    -query $payload \
    -channel [set ch [open $out w]]]

# Wait for response and close channel
::http::wait $token
close $ch

# Get HTTP status code
set code [::http::status $token]
if {$code eq "ok"} {
    set code [::http::ncode $token]
}

puts "search_http=$code"

# Process JSON response
if {[catch {set data [json::json2dict [read [set fh [open $out r]]][close $fh]]} error]} {
    puts stderr "Failed to parse JSON response: $error"
    exit 1
}

# Extract keys from the response
set keys [dict keys $data]

# Get results array (either .results or .data)
set results {}
if {[dict exists $data results]} {
    set results [dict get $data results]
} elseif {[dict exists $data data]} {
    set results [dict get $data data]
}

# Calculate result count
set result_count [llength $results]

# Get first result if available
set first null
if {$result_count > 0} {
    set first [lindex $results 0]
}

# Output structured data
puts [json::write object \
    keys [json::write array {*}$keys] \
    result_count $result_count \
    first $first]

# Cleanup
::http::cleanup $token
