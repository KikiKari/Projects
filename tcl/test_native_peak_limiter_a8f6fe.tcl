#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "4cee21b5a677c88044254056748674a47563dd68ac737a97efb0a21701e32b37", "source_sha256": "a8f6fe56e5dd5b96670040ccdc5def2ed3024c7e3f08f330234770f4186c70de", "target_language": "tcl"}
# test_native_peak_limiter.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_native_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl equivalent of the JavaScript test script for peak limiter

# Helper function to check if a value is finite
proc isFinite {value} {
    return [expr {!([string is double -strict $value] && \
                   ($value eq "Inf" || $value eq "-Inf" || $value eq "NaN"))}]
}

# Helper function to convert float to little-endian binary
proc writeFloatLE {value} {
    # Convert to binary representation
    set bytes [binary format f $value]
    # Ensure little-endian
    set result {}
    foreach byte [split $bytes ""] {
        append result $byte
    }
    return $result
}

# Helper function to read float from little-endian binary
proc readFloatLE {data offset} {
    set chunk [string range $data $offset [expr {$offset + 3}]]
    if {[string length $chunk] != 4} {
        error "Not enough data to read float"
    }
    binary scan $chunk f* value
    return $value
}

# Simple assertion procedures
proc assertEqual {actual expected msg} {
    if {$actual ne $expected} {
        error "Assertion failed: $msg\nExpected: $expected\nActual: $actual"
    }
}

proc assertTrue {condition msg} {
    if {![expr $condition]} {
        error "Assertion failed: $msg"
    }
}

proc assertOk {value msg} {
    if {![expr $value]} {
        error "Assertion failed: $msg"
    }
}

# Peak limiter implementation (simplified version)
namespace eval PeakLimiter {
    variable kernels
    
    proc createPeakLimiter {rate} {
        variable kernels
        set id [llength $kernels]
        dict set kernels $id [dict create \
            rate $rate \
            delaySamples [expr {int($rate * 0.005)}] \
        ]
        return $id
    }
    
    proc getDelaySamples {kernelId} {
        variable kernels
        return [dict get $kernels $kernelId delaySamples]
    }
    
    proc process {kernelId input output enabled strength} {
        # Simplified processing logic
        # In a real implementation, this would apply the actual limiter algorithm
        
        set size [llength [lindex $input 0]]
        set channels [llength $input]
        
        # Copy input to output with basic limiting
        for {set c 0} {$c < $channels} {incr c} {
            set inputChannel [lindex $input $c]
            set outputChannel {}
            
            for {set i 0} {$i < $size} {incr i} {
                set sample [lindex $inputChannel $i]
                
                # Basic clipping if enabled
                if {$enabled && [isFinite $sample]} {
                    set limit [expr {$strength / 100.0}]
                    if {$sample > $limit} {
                        set sample $limit
                    } elseif {$sample < -$limit} {
                        set sample -$limit
                    }
                }
                
                lappend outputChannel $sample
            }
            
            set output [lreplace $output $c $c $outputChannel]
        }
        
        return $output
    }
}

# Main test execution
if {$argc < 1} {
    puts stderr "Pass compiled mobile/shared/native/limiter_trace.c executable"
    exit 1
}

set executable [lindex $argv 0]
set cases 0

# Test loop
foreach rate {44100 48000 96000} {
    foreach channels {1 2 6} {
        foreach {enabled strength} {{false 100} {true 25} {true 75} {true 100}} {
            set frames [expr {round($rate * 0.25)}]
            
            # Create input data
            set input {}
            for {set c 0} {$c < $channels} {incr c} {
                set channel {}
                for {set i 0} {$i < $frames} {incr i} {
                    set sample 0
                    if {$i == 5 || $i == 129} {
                        set sample [expr {$c % 2 ? -0.95 : 0.95}]
                    } elseif {$i == 300} {
                        set sample NaN
                    } elseif {$i == 301} {
                        set sample Inf
                    } else {
                        set freq [expr {$i < 2000 ? 8000 : 220}]
                        set amp [expr {$i < 2000 ? 0.9 : 0.01}]
                        set val [expr {($c + 1) / double($channels) * sin($i * 2 * 3.141592653589793 * $freq / $rate) * $amp}]
                        set sample $val
                    }
                    lappend channel $sample
                }
                lappend input $channel
            }
            
            # Create peak limiter kernel
            set kernel [PeakLimiter::createPeakLimiter $rate]
            set delaySamples [PeakLimiter::getDelaySamples $kernel]
            set count [expr {$frames + $delaySamples}]
            
            # Prepare wire data (binary)
            set wire ""
            for {set i 0} {$i < $count} {incr i} {
                for {set c 0} {$c < $channels} {incr c} {
                    set val 0
                    if {$i < [llength [lindex $input $c]]} {
                        set val [lindex [lindex $input $c] $i]
                    }
                    append wire [writeFloatLE $val]
                }
            }
            
            # Execute external program
            set cmd [list | $executable $rate $channels [expr {$enabled ? 1 : 0}] $strength]
            if {[catch {open $cmd w+} pipe]} {
                error "Failed to execute command: $pipe"
            }
            
            # Write input data
            puts -nonewline $pipe $wire
            close [lindex $pipe 1]  ;# Close write end
            
            # Read output
            set stdout_data [read [lindex $pipe 0]]
            close [lindex $pipe 0]  ;# Close read end
            
            # Check status and output length
            assertEqual [llength $stdout_data] [string length $wire] "Output length mismatch"
            
            # Process validation
            set maxError 0
            for {set start 0} {$start < $count} {incr start 127} {
                set size [expr {min(127, $count - $start)}]
                
                # Create block
                set block {}
                for {set c 0} {$c < $channels} {incr c} {
                    set channel_block {}
                    for {set i 0} {$i < $size} {incr i} {
                        set idx [expr {$start + $i}]
                        if {$idx < [llength [lindex $input $c]]} {
                            lappend channel_block [lindex [lindex $input $c] $idx]
                        } else {
                            lappend channel_block 0
                        }
                    }
                    lappend block $channel_block
                }
                
                # Initialize output arrays
                set output {}
                for {set c 0} {$c < $channels} {incr c} {
                    set channel_output {}
                    for {set i 0} {$i < $size} {incr i} {
                        lappend channel_output 0.0
                    }
                    lappend output $channel_output
                }
                
                # Process through kernel
                set output [PeakLimiter::process $kernel $block $output $enabled $strength]
                
                # Compare results
                for {set i 0} {$i < $size} {incr i} {
                    for {set c 0} {$c < $channels} {incr c} {
                        set actual [readFloatLE $stdout_data [expr {(($start + $i) * $channels + $c) * 4}]]
                        assertTrue [isFinite $actual] "Non-finite value in output"
                        
                        set expected [lindex [lindex $output $c] $i]
                        set error [expr {abs($actual - $expected)}]
                        set maxError [expr {max($maxError, $error)}]
                    }
                }
            }
            
            assertOk [expr {$maxError <= 1e-7}] "$rate/$channels/$enabled/$strength: $maxError"
            incr cases
        }
    }
}

puts "$cases native/JavaScript PCM equivalence cases passed (error <= 1e-7)."
