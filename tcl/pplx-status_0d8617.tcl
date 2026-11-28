#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "71fcd0b6b38b5d01a1d9832bb59f9b375b9b6fafefae71689270ed22aa59420f", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "tcl"}
# pplx-status.sh — portiert nach tcl
# Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Quick status of the codespace Perplexity daemon session.

package require json

# Get configuration directory
set CFG [expr {[info exists env(PERPLEXITY_CONFIG_DIR)] ? $env(PERPLEXITY_CONFIG_DIR) : "$env(HOME)/.perplexity-mcp"}]

# Get profile
set PROFILE [expr {[info exists env(PERPLEXITY_PROFILE)] ? $env(PERPLEXITY_PROFILE) : "codespace"}]

# Build status file path
set STAT "$CFG/profiles/$PROFILE/daemon-status.json"

# Check if status file exists and display it formatted
if {[file exists $STAT]} {
    set fp [open $STAT r]
    set data [read $fp]
    close $fp
    
    # Parse and reformat JSON for pretty printing
    set json_obj [json::json2dict $data]
    puts [json::dict2json $json_obj]
} else {
    puts "no daemon-status.json at $STAT"
}

puts "--- recent auth lines ---"

# Read daemon log and show recent authentication related lines
set LOG_FILE "$CFG/daemon.log"
if {[file exists $LOG_FILE]} {
    set fp [open $LOG_FILE r]
    set lines {}
    while {[gets $fp line] >= 0} {
        if {[regexp -nocase {Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in} $line]} {
            lappend lines $line
        }
    }
    close $fp
    
    # Show last 6 matching lines
    set start_idx [expr {[llength $lines] - 6}]
    if {$start_idx < 0} { set start_idx 0 }
    
    set recent_lines [lrange $lines $start_idx end]
    foreach line $recent_lines {
        puts $line
    }
} else {
    # Ignore errors if log file doesn't exist
}
