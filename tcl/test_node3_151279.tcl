#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "2f51ec36308946d7143a6f31d84dc95a2934d24cffa695eef40bc25c1f214972", "source_sha256": "151279ec3dae16c8f81904c36418b5f9c6040036a0a98adef5ec52bfea0b57ab", "target_language": "tcl"}
# test_node3.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:scripts/test_node3.sh
# auch in: OpenClaw@gateway2:scripts/test_node3.sh
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Test Node 3 Connection
set env(OPENCLAW_ALLOW_INSECURE_PRIVATE_WS) 1
puts "Starting node connection test..."

# Start the process and capture output
if {[catch {exec /usr/local/bin/openclaw node run --host 152.53.145.65 --port 18789} result]} {
    # Process failed or timed out
    puts stderr $result
    set exitCode [lindex [split $result \n] end]
    if {[string is integer $exitCode]} {
        puts "Exit code: $exitCode"
        exit $exitCode
    } else {
        puts "Exit code: 1"
        exit 1
    }
} else {
    # Process completed successfully
    puts $result
    puts "Exit code: 0"
    exit 0
}

# Implement timeout using after and vwait
set timeout_expired 0
after 15000 set timeout_expired 1

# Run with timeout handling
if {[catch {exec /usr/local/bin/openclaw node run --host 152.53.145.65 --port 18789} result options]} {
    if {$timeout_expired} {
        puts stderr "Command timed out after 15 seconds"
        puts "Exit code: 124"
        exit 124
    } else {
        puts stderr $result
        puts "Exit code: 1"
        exit 1
    }
} else {
    puts $result
    puts "Exit code: 0"
    exit 0
}
