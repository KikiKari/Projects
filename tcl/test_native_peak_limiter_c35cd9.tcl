#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "6d487904c416e54a997e7cce4bf1baafc448c9d89f034628cac2fc665daca11b", "source_sha256": "c35cd96b675520599ee4e079348382ea145674af678ab98253bde2108e1ec5f6", "target_language": "tcl"}
# test_native_peak_limiter.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_native_peak_limiter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl does not have built-in assertion support, so we define a simple one.
proc assert {condition {message "Assertion failed"}} {
    if {![uplevel 1 expr $condition]} {
        error $message
    }
}

# Check command line argument
if {$argc != 1} {
    error "Usage: $argv0 <executable>"
}
set executable [lindex $argv 0]
assert {[file executable $executable]} "Pass compiled mobile/shared/native/limiter_trace.c executable"

# Load the PeakLimiter implementation from JavaScript (simulated)
# In practice, this would need to be reimplemented or interfaced with C code
source ../browser-extension/content-core.tcl

# Counter for test cases
set cases 0

# Test loop over different configurations
foreach rate {44100 48000 96000} {
    foreach channels {1 2 6} {
        foreach {enabled strength} {{false 100} {true 25} {true 75} {true 100}} {
            set frames [expr {round($rate * 0.25)}]
            
            # Create input data similar to JavaScript version
            set input {}
            for {set c 0} {$c < $channels} {incr c} {
                set channel_data {}
                for {set i 0} {$i < $frames} {incr i} {
                    if {$i == 5 || $i == 129} {
                        lappend channel_data [expr {$c % 2 ? -0.95 : 0.95}]
                    } elseif {$i == 300} {
                        lappend channel_data NaN
                    } elseif {$i == 301} {
                        lappend channel_data Inf
                    } else {
                        set freq [expr {$i < 2000 ? 8000 : 220}]
                        set amp [expr {$i < 2000 ? 0.9 : 0.01}]
                        set value [expr {($c + 1) / double($channels) * sin($i * 2 * 3.141592653589793 * $freq / $rate) * $amp}]
                        lappend channel_data $value
                    }
                }
                lappend input $channel_data
            }
            
            # Create peak limiter kernel
            set kernel [createPeakLimiter $rate]
            set delaySamples [$kernel getDelaySamples]
            set count [expr {$frames + $delaySamples}]
            
            # Prepare input buffer as binary data
            set wire ""
            for {set i 0} {$i < $count} {incr i} {
                for {set c 0} {$c < $channels} {incr c} {
                    set val [lindex [lindex $input $c] $i]
                    if {$val eq ""} {set val 0.0}
                    append wire [binary format f $val]
                }
            }
            
            # Execute the native limiter
            set cmd [list | $executable $rate $channels [expr {$enabled ? 1 : 0}] $strength]
            if {[catch {open $cmd w+} pipe]} {
                error "Failed to execute: $pipe"
            }
            puts -nonewline $pipe $wire
            close $pipe w
            set rendered [read $pipe]
            close $pipe
            
            # Verify output length
            assert {[string length $rendered] == [string length $wire]} "Output length mismatch"
            
            # Compare results with JavaScript implementation
            set maxError 0.0
            for {set start 0} {$start < $count} {incr start 127} {
                set size [expr {min(127, $count - $start)}]
                
                # Extract block from input
                set block {}
                foreach channel $input {
                    set channel_block {}
                    for {set i 0} {$i < $size} {incr i} {
                        set idx [expr {$start + $i}]
                        if {$idx < [llength $channel]} {
                            lappend channel_block [lindex $channel $idx]
                        } else {
                            lappend channel_block 0.0
                        }
                    }
                    lappend block $channel_block
                }
                
                # Process through kernel
                set output {}
                for {set c 0} {$c < $channels} {incr c} {
                    lappend output [lrepeat $size 0.0]
                }
                $kernel process $block output $enabled $strength
                
                # Compare with native output
                for {set i 0} {$i < $size} {incr i} {
                    for {set c 0} {$c < $channels} {incr c} {
                        set offset [expr {(($start + $i) * $channels + $c) * 4}]
                        set actual_bytes [string range $rendered $offset [expr {$offset + 3}]]
                        if {[string length $actual_bytes] != 4} {
                            error "Not enough bytes at offset $offset"
                        }
                        binary scan $actual_bytes f actual
                        
                        # Check if actual is finite
                        if {![string is double -strict $actual] || $actual eq "Inf" || $actual eq "-Inf"} {
                            error "Non-finite value encountered: $actual"
                        }
                        
                        set expected [lindex [lindex $output $c] $i]
                        set error [expr {abs($actual - $expected)}]
                        if {$error > $maxError} {
                            set maxError $error
                        }
                    }
                }
            }
            
            # Check maximum error tolerance
            assert {$maxError <= 1e-7} "$rate/$channels/$enabled/$strength: $maxError"
            incr cases
        }
    }
}

puts "$cases native/Tcl PCM equivalence cases passed (error <= 1e-7)."
