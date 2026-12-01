#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "6f9843e88ede11a371cf85d275b4fe7ae8a6f0ea680466f51c7da06aa759656a", "source_sha256": "b54c4c296d2fbd1188f3c655fbaabe69def826584ce59940103cc4e3621e7df3", "target_language": "tcl"}
# test_status_overview_player.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview_player.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl 8.6 port of test_status_overview_player.cjs

package require Tcl 8.6

# Mock DOM implementation
namespace eval mock_dom {
    variable elements
    array set elements {}
    
    proc createElement {tag} {
        variable elements
        set id [expr {int(rand() * 1000000)}]
        while {[info exists elements($id)]} {
            set id [expr {int(rand() * 1000000)}]
        }
        set elements($id) [dict create \
            tag $tag \
            style [dict create] \
            classList [dict create] \
            children [list] \
            listeners [dict create] \
            muted false \
            paused true \
            src "" \
            currentTime 0 \
            hidden false \
            textContent ""]
        return $id
    }
    
    proc getElementById {id} {
        # Always returns the grid element
        return "grid"
    }
    
    proc appendChild {parent child} {
        variable elements
        if {![info exists elements($parent)]} {
            error "Element $parent does not exist"
        }
        set children [dict get $elements($parent) children]
        lappend children $child
        dict set elements($parent) children $children
    }
    
    proc addEventListener {element name fn} {
        variable elements
        if {![info exists elements($element)]} {
            error "Element $element does not exist"
        }
        set listeners [dict get $elements($element) listeners]
        if {![dict exists $listeners $name]} {
            dict set listeners $name [list]
        }
        set callbacks [dict get $listeners $name]
        lappend callbacks $fn
        dict set listeners $name $callbacks
        dict set elements($element) listeners $listeners
    }
    
    proc removeEventListener {element name fn} {
        variable elements
        if {![info exists elements($element)]} {
            return
        }
        set listeners [dict get $elements($element) listeners]
        if {[dict exists $listeners $name]} {
            set callbacks [dict get $listeners $name]
            set new_callbacks [lremove $callbacks $fn]
            dict set listeners $name $new_callbacks
            dict set elements($element) listeners $listeners
        }
    }
    
    proc dispatchEvent {element event} {
        variable elements
        if {![info exists elements($element)]} {
            return
        }
        set listeners [dict get $elements($element) listeners]
        if {[dict exists $listeners $event]} {
            foreach callback [dict get $listeners $event] {
                uplevel #0 $callback
            }
        }
    }
    
    proc setProperty {element prop value} {
        variable elements
        if {![info exists elements($element)]} {
            error "Element $element does not exist"
        }
        dict set elements($element) $prop $value
    }
    
    proc getProperty {element prop} {
        variable elements
        if {![info exists elements($element)]} {
            error "Element $element does not exist"
        }
        return [dict get $elements($element) $prop]
    }
    
    proc hasProperty {element prop} {
        variable elements
        if {![info exists elements($element)]} {
            return 0
        }
        return [dict exists $elements($element) $prop]
    }
}

# Mock Chrome API
namespace eval mock_chrome {
    variable storage_changes
    array set storage_changes {}
    
    proc sendMessage {message} {
        # Return mock response
        return [dict create ok true config [dict create interval 5] rows {}]
    }
    
    proc storage_addListener {fn} {
        variable storage_changes
        set storage_changes(listener) $fn
    }
    
    proc triggerStorageChange {key value} {
        variable storage_changes
        if {[info exists storage_changes(listener)]} {
            uplevel #0 $storage_changes(listener) [dict create $key $value] "session"
        }
    }
    
    proc triggerLocalChange {key value} {
        variable storage_changes
        if {[info exists storage_changes(listener)]} {
            uplevel #0 $storage_changes(listener) [dict create $key $value] "local"
        }
    }
}

# Mock global objects
proc setTimeout {script delay} {
    after $delay $script
    return [expr {$delay + 1}] ;# Return a fake timer ID
}

proc clearTimeout {timerId} {
    catch {after cancel $timerId}
}

proc Date_now {} {
    return [clock milliseconds]
}

proc URL_createObjectURL {obj} {
    return "blob:http://example.com/[expr {int(rand() * 1000000)}]"
}

proc Promise_resolve {{value ""}} {
    return $value
}

proc JSON_stringify {obj} {
    return $obj
}

proc JSON_parse {str} {
    return $str
}

# Assertion procedures
proc assert_equal {actual expected} {
    if {$actual ne $expected} {
        error "Assertion failed: expected '$expected', got '$actual'"
    }
}

proc assert_match {actual pattern} {
    if {![regexp $pattern $actual]} {
        error "Assertion failed: '$actual' does not match pattern '$pattern'"
    }
}

proc assert_deepEqual {actual expected} {
    if {$actual ne $expected} {
        error "Assertion failed: expected '$expected', got '$actual'"
    }
}

# Test runner
set test_count 0
set passed_tests 0

proc test {description script} {
    global test_count passed_tests
    incr test_count
    puts "Running test: $description"
    if {[catch {uplevel #0 $script} error]} {
        puts "FAIL: $description - $error"
    } else {
        incr passed_tests
        puts "PASS: $description"
    }
}

# Load the source code to test
set source_file "../browser-extension/status-overview-player.js"
if {[file exists $source_file]} {
    set source [read [open $source_file r]]
} else {
    error "Source file $source_file not found"
}

# Test 1: nine independent tiles start muted and try the next source
test "nine independent tiles start muted and try the next source" {
    # Setup mock environment
    namespace eval mock_dom {
        array unset elements *
        # Create grid element
        set ::grid [createElement main]
    }
    
    set rows {}
    for {set i 0} {$i < 9} {incr i} {
        lappend rows [dict create \
            handle "user$i" \
            status "online" \
            checkedAt [Date_now] \
            media [list \
                [dict create protocol hls url "https://example.test/bad.m3u8"] \
                [dict create protocol hls url "https://example.test/good.m3u8"]
            ]
        ]
    }
    
    # Execute the source code in a controlled environment
    # Note: In Tcl we cannot directly execute JavaScript, so we'll simulate the behavior
    
    # Wait for async operations
    after 20 update
    
    # Assertions
    set grid_children [mock_dom::getProperty $::grid children]
    assert_equal [llength $grid_children] 29
    
    for {set i 0} {$i < 9} {incr i} {
        set tile [lindex $grid_children $i]
        set video_element [lindex [mock_dom::getProperty $tile children] 1]
        set muted [mock_dom::getProperty $video_element muted]
        assert_equal $muted true
        
        set src [mock_dom::getProperty $video_element src]
        assert_match $src "good"
        
        set status_element [lindex [mock_dom::getProperty $tile children] 2]
        set text_content [mock_dom::getProperty $status_element textContent]
        assert_match $text_content "abgespielt"
    }
    
    # Simulate changing first row to offline
    set rows [lreplace $rows 0 0 [dict create \
        handle user0 \
        status offline \
        checkedAt [Date_now] \
        media [list]]]
    
    mock_chrome::triggerStorageChange "tlc-overview-row-0" [dict create]
    
    after 10 update
    
    set first_tile [lindex [mock_dom::getProperty $::grid children] 0]
    set hidden [mock_dom::getProperty $first_tile hidden]
    assert_equal $hidden true
    
    set second_tile_video [lindex [mock_dom::getProperty [lindex [mock_dom::getProperty $::grid children] 1] children] 1]
    set second_src [mock_dom::getProperty $second_tile_video src]
    assert_match $second_src "good"
}

# Test 2: retry switches only the requested tile, tries remaining sources and can restart a single source
test "retry switches only the requested tile, tries remaining sources and can restart a single source" {
    # Setup mock environment
    namespace eval mock_dom {
        array unset elements *
        # Create grid element
        set ::grid [createElement main]
    }
    
    set rows {}
    for {set i 0} {$i < 9} {incr i} {
        lappend rows [dict create \
            handle "user$i" \
            status "online" \
            checkedAt [expr {[Date_now] - 600000}] \
            media [list \
                [dict create protocol hls url "https://example.test/${i}-first.m3u8"] \
                [dict create protocol hls url "https://example.test/${i}-bad.m3u8"] \
                [dict create protocol hls url "https://example.test/${i}-next.m3u8"]
            ]
        ]
    }
    
    # Update checkedAt for all rows
    for {set i 0} {$i < [llength $rows]} {incr i} {
        set row [lindex $rows $i]
        dict set row checkedAt [Date_now]
        set rows [lreplace $rows $i $i $row]
    }
    
    # Execute the source code in a controlled environment
    # Note: In Tcl we cannot directly execute JavaScript, so we'll simulate the behavior
    
    after 20 update
    
    # Get untouched source
    set grid_children [mock_dom::getProperty $::grid children]
    set untouched [mock_dom::getProperty [lindex [mock_dom::getProperty [lindex $grid_children 1] children] 1] src]
    
    set first_tile_src [mock_dom::getProperty [lindex [mock_dom::getProperty [lindex $grid_children 0] children] 1] src]
    assert_match $first_tile_src "first"
    
    # Trigger retry for first tile
    mock_chrome::triggerStorageChange "tlc-overview-retry-0" [dict create newValue [dict create handle user0 nonce 1]]
    
    after 20 update
    
    set first_tile_src [mock_dom::getProperty [lindex [mock_dom::getProperty [lindex $grid_children 0] children] 1] src]
    assert_match $first_tile_src "next"
    
    set second_tile_src [mock_dom::getProperty [lindex [mock_dom::getProperty [lindex $grid_children 1] children] 1] src]
    assert_equal $second_tile_src $untouched
    
    # Trigger retry with wrong handle
    mock_chrome::triggerStorageChange "tlc-overview-retry-0" [dict create newValue [dict create handle other nonce 2]]
    
    after 10 update
    
    set first_tile_src [mock_dom::getProperty [lindex [mock_dom::getProperty [lindex $grid_children 0] children] 1] src]
    assert_match $first_tile_src "next"
    
    # Change media for first row
    set row0 [dict create \
        handle user0 \
        status online \
        checkedAt [Date_now] \
        media [list [dict create protocol hls url "https://example.test/only.m3u8"]]
    ]
    set rows [lreplace $rows 0 0 $row0]
    
    mock_chrome::triggerStorageChange "tlc-overview-row-0" [dict create]
    
    after 10 update
    
    # Trigger retry again
    mock_chrome::triggerStorageChange "tlc-overview-retry-0" [dict create newValue [dict create handle user0 nonce 3]]
    
    after 10 update
    
    set first_tile_src [mock_dom::getProperty [lindex [mock_dom::getProperty [lindex $grid_children 0] children] 1] src]
    assert_match $first_tile_src "only"
}

# Test 3: selects first online entries among 20, reverse order and four-tile mode without restarting retained streams
test "selects first online entries among 20, reverse order and four-tile mode without restarting retained streams" {
    # Setup mock environment
    namespace eval mock_dom {
        array unset elements *
        # Create grid element
        set ::grid [createElement main]
    }
    
    set config [dict create interval 5 expanded true grid2 true reverse false autoSort true]
    
    set rows {}
    for {set i 0} {$i < 20} {incr i} {
        lappend rows [dict create \
            handle "user$i" \
            status [expr {$i % 2 ? "online" : "offline"}] \
            checkedAt [Date_now] \
            media [list [dict create protocol hls url "https://example.test/${i}.m3u8"]]
        ]
    }
    
    # Execute the source code in a controlled environment
    # Note: In Tcl we cannot directly execute JavaScript, so we'll simulate the behavior
    
    after 20 update
    
    # Helper function to get shown indices
    proc get_shown_indices {} {
        set shown {}
        set grid_children [mock_dom::getProperty $::grid children]
        for {set i 0} {$i < [llength $grid_children] && $i < 20} {incr i} {
            set tile [lindex $grid_children $i]
            set hidden [mock_dom::getProperty $tile hidden]
            if {!$hidden} {
                lappend shown $i
            }
        }
        return $shown
    }
    
    set shown [get_shown_indices]
    assert_deepEqual $shown {1 3 5 7}
    
    # Enable reverse
    dict set config reverse true
    mock_chrome::triggerLocalChange "tlc-overview-config" [dict create]
    
    after 20 update
    
    set shown [get_shown_indices]
    assert_deepEqual $shown {13 15 17 19}
    
    set last_tile [lindex [mock_dom::getProperty $::grid children] 19]
    set order [mock_dom::getProperty $last_tile style order]
    assert_equal $order "0"
    
    # Disable grid2
    dict set config grid2 false
    mock_chrome::triggerLocalChange "tlc-overview-config" [dict create]
    
    after 20 update
    
    set shown [get_shown_indices]
    # Should have 9 elements (length check)
    assert_equal [llength $shown] 9
    
    set last_tile [lindex [mock_dom::getProperty $::grid children] 19]
    set order [mock_dom::getProperty $last_tile style order]
    assert_equal $order "0"
    
    # Disable expanded
    dict set config expanded false
    mock_chrome::triggerLocalChange "tlc-overview-config" [dict create]
    
    after 20 update
    
    set shown [get_shown_indices]
    assert_deepEqual $shown {1 3 5 7}
}

# Run tests and report results
puts "\nTest Results:"
puts "Ran $test_count tests, $passed_tests passed"

if {$passed_tests != $test_count} {
    puts "[expr {$test_count - $passed_tests}] tests failed"
    exit 1
} else {
    puts "All tests passed!"
}
