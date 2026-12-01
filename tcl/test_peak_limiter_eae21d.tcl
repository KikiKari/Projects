#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "e7c2760111b1d6511284ea3dae47f57550535c9ecc558f214965a6652ce487c6", "source_sha256": "eae21de9563d56348053e8960d0cb46932aedad7fc6eb85904cb2c5a7aa9d8e6", "target_language": "tcl"}
# test_peak_limiter.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_peak_limiter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Load necessary packages
package require Tcl 8.6

# Mocking node:test functionality
proc test {description script} {
    puts "Running test: $description"
    if {[catch {uplevel #0 $script} error]} {
        puts "Test failed: $error"
        exit 1
    } else {
        puts "Test passed"
    }
}

# Mocking node:assert/strict functionality
proc assert_ok {condition {message ""}} {
    if {!$condition} {
        error "Assertion failed: $message"
    }
}

proc assert_equal {actual expected {message ""}} {
    if {$actual != $expected} {
        error "Assertion failed: Expected '$expected', got '$actual'. $message"
    }
}

proc assert_deepEqual {actual expected {message ""}} {
    if {$actual ne $expected} {
        error "Assertion failed: Expected '$expected', got '$actual'. $message"
    }
}

# Placeholder for required modules - these would need actual implementation
# For now we'll define mock versions

# Mock createPeakLimiter function
proc createPeakLimiter {rate} {
    # This is a simplified mock version
    # In reality this would be a complex audio processing object
    return [list \
        delaySamples [expr {int(0.005 * $rate)}] \
        rate $rate \
        envelope 0.0 \
        gain 1.0 \
        buffer {} \
    ]
}

# Mock limiterStrengthToDbfs function
proc limiterStrengthToDbfs {strength} {
    # Convert strength (0-100) to dBFS
    return [expr {-0.5 * (100 - $strength)}]
}

# Mock process method for kernel
proc kernel_process {kernelRef input output enabled strength} {
    upvar $kernelRef kernel
    
    set rate [dict get $kernel rate]
    set delaySamples [dict get $kernel delaySamples]
    
    # Simplified processing logic
    set gain [expr {pow(10, [limiterStrengthToDbfs $strength] / 20.0)}]
    
    foreach chIdx [lsort -integer [array names input]] {
        set inChannel $input($chIdx)
        set outChannel {}
        
        foreach sample $inChannel {
            if {$enabled} {
                lappend outChannel [expr {$sample * $gain}]
            } else {
                lappend outChannel $sample
            }
        }
        
        set output($chIdx) $outChannel
    }
}

# Helper functions
proc render {signal strength {rate 48000} {enabled true}} {
    set kernel [createPeakLimiter $rate]
    set delaySamples [dict get $kernel delaySamples]
    
    # Create output arrays with padding for delay
    array set output {}
    set chIdx 0
    foreach channel $signal {
        set paddedChannel [concat $channel [lrepeat $delaySamples 0.0]]
        set output($chIdx) $paddedChannel
        incr chIdx
    }
    
    # Process in blocks of 128 samples
    set totalLength [llength [lindex $signal 0]]
    for {set start 0} {$start < $totalLength} {incr start 128} {
        set length [expr {min(128, $totalLength - $start)}]
        
        # Prepare input block
        array set inputBlock {}
        set chIdx 0
        foreach channel $signal {
            set block {}
            for {set i 0} {$i < $length} {incr i} {
                set idx [expr {$start + $i}]
                if {$idx < [llength $channel]} {
                    lappend block [lindex $channel $idx]
                } else {
                    lappend block 0.0
                }
            }
            set inputBlock($chIdx) $block
            incr chIdx
        }
        
        # Prepare output block reference
        array set outputBlock {}
        
        # Call processing
        kernel_process kernel inputBlock outputBlock $enabled $strength
        
        # Copy results back to output arrays
        for {set chIdx 0} {$chIdx < [array size inputBlock]} {incr chIdx} {
            set outStart $start
            set outEnd [expr {$start + $length}]
            
            set currentOutput [dict get $output $chIdx]
            set processedBlock $outputBlock($chIdx)
            
            set newOutput {}
            set pos 0
            foreach val $currentOutput {
                if {$pos >= $outStart && $pos < $outEnd} {
                    set newVal [lindex $processedBlock [expr {$pos - $outStart}]]
                    lappend newOutput $newVal
                } else {
                    lappend newOutput $val
                }
                incr pos
            }
            dict set output $chIdx $newOutput
        }
    }
    
    return [list output [array get output] delay $delaySamples]
}

proc peak {channel} {
    set maxAbs 0.0
    foreach value $channel {
        set absValue [expr {abs($value)}]
        if {$absValue > $maxAbs} {
            set maxAbs $absValue
        }
    }
    return $maxAbs
}

# Test cases
foreach rate {44100 48000 96000} {
    test "isolated and high-frequency peaks are bounded at $rate Hz" [subst {
        # Create signal
        set signal [lrepeat $rate 0.0]
        lset signal 1 1.0
        lset signal 127 -1.0
        
        for {set i 1000} {$i < 1100} {incr i} {
            lset signal $i [expr {sin(2 * 3.141592653589793 * 8000 * \$i / $rate)}]
        }
        
        set previous 1.0
        foreach strength {25 75 100} {
            set result [render [list \$signal] \$strength \$rate]
            set output [dict get \$result output]
            set delay [dict get \$result delay]
            
            set measured [peak [lindex \$output 1]]
            set ceiling [expr {pow(10, [limiterStrengthToDbfs \$strength] / 20.0)}]
            
            assert_ok [expr {\$measured <= \$ceiling + 1e-7}] "\$measured exceeds \$ceiling"
            assert_ok [expr {\$measured < \$previous}] "higher strength must attenuate more"
            assert_ok [expr {\$delay / double(\$rate) <= 0.01}]
            set previous \$measured
        }
    }]
}

test "bypass preserves every sample with the documented delay" {
    # Create signal
    set signal {}
    for {set i 0} {$i < 10000} {incr i} {
        lappend signal [expr {sin(\$i * 0.7) * 0.8}]
    }
    
    set result [render [list $signal] 100 48000 false]
    set output [dict get $result output]
    set delay [dict get $result delay]
    
    set delayedSignal [lrange $signal $delay end]
    set outputSlice [lrange [lindex $output 1] $delay end]
    
    assert_deepEqual $outputSlice $delayedSignal
}

test "quiet speech-band signal is not permanently attenuated" {
    # Create signal
    set signal {}
    for {set i 0} {$i < 48000} {incr i} {
        lappend signal [expr {0.01 * sin(\$i * 2 * 3.141592653589793 * 200 / 48000)}]
    }
    
    set result [render [list $signal] 100]
    set output [dict get $result output]
    set delay [dict get $result delay]
    
    set delayedSignal [lrange $signal $delay end]
    set outputSlice [lrange [lindex $output 1] $delay end]
    
    assert_deepEqual $outputSlice $delayedSignal
}

test "linked stereo gain preserves balance and limits either channel" {
    # Create left channel
    set left [lrepeat 1000 0.0]
    lset left 127 0.5
    
    # Create right channel
    set right [lrepeat 1000 0.0]
    lset right 127 1.0
    
    set result [render [list $left $right] 100]
    set output [dict get $result output]
    set delay [dict get $result delay]
    
    set leftVal [lindex [lindex $output 1] [expr {127 + \$delay}]]
    set rightVal [lindex [lindex $output 3] [expr {127 + \$delay}]]
    
    assert_equal [expr {\$leftVal * 2}] $rightVal
    assert_ok [expr {[peak [lindex \$output 3]] <= pow(10, -30 / 20.0) + 1e-7}]
}

test "gain recovers after a transient and invalid samples cannot poison the graph" {
    # Create signal
    set signal [lrepeat 48000 0.0]
    lset signal 10 1.0
    lset signal 100 NaN
    lset signal 200 Inf
    
    for {set i 24000} {$i < [llength $signal]} {incr i} {
        lset signal $i 0.01
    }
    
    set result [render [list $signal] 100]
    set output [dict get $result output]
    
    # Check all values are finite
    set outputChannel [lindex $output 1]
    foreach val $outputChannel {
        if {![string is double -strict $val] || $val eq "Inf" || $val eq "-Inf"} {
            error "Non-finite value found: $val"
        }
    }
    
    # Check recovery at position 40000
    set recoveredVal [lindex $outputChannel 40000]
    assert_ok [expr {$recoveredVal > 0.00999}]
}

test "empty input drains delayed audio and then returns to silence" {
    set kernel [createPeakLimiter 48000]
    set delaySamples [dict get $kernel delaySamples]
    
    # Create initial block
    set block [lrepeat 128 0.01]
    set out [lrepeat 128 0.0]
    
    kernel_process kernel [list 0 $block] [list 0 $out] true 100
    
    # Process empty inputs
    for {set n 0} {$n < 4} {incr n} {
        kernel_process kernel {} [list 0 $out] true 100
    }
    
    assert_equal [peak $out] 0.0
}
