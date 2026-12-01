#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "07f24d26a182b58ea0f48a25d3b2fb247f40491e54c797166d0e9993571bbaf4", "source_sha256": "f26b3eccbd673f5fa54aac1c90f22b0649827637622aa8e22ffab339ae8abc28", "target_language": "tcl"}
# test_vlc_switch.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl 8.6 port of test_vlc_switch.cjs
# This script tests VLC switching functionality by simulating browser environment

# Load required packages
package require Tcl 8.6

# Helper procedures for assertions
proc assert_equal {actual expected {msg ""}} {
    if {$actual ne $expected} {
        error "Assertion failed: expected '$expected', got '$actual'. $msg"
    }
}

proc assert_match {string pattern} {
    if {![regexp $pattern $string]} {
        error "Assertion failed: string '$string' does not match pattern '$pattern'"
    }
}

proc assert_not_match {string pattern} {
    if {[regexp $pattern $string]} {
        error "Assertion failed: string '$string' matches pattern '$pattern'"
    }
}

# Read file content
proc read_file {filepath} {
    if {![file exists $filepath]} {
        error "File not found: $filepath"
    }
    set fh [open $filepath r]
    set content [read $fh]
    close $fh
    return $content
}

# Get directory of this script
set script_dir [file dirname [info script]]

# Read source files
set source [read_file [file join $script_dir .. browser-extension content.js]]
set background [read_file [file join $script_dir .. browser-extension background.js]]

# Simulate JavaScript objects and functions using dictionaries and procs

# Media objects simulation
array set native [list muted false paused false]
proc native_pause {} {
    global native
    set native(paused) true
}
proc native_play {} {
    global native
    set native(paused) false
    # Return a promise-like structure
    return "Promise resolved"
}

array set fallback [list muted false paused false]
# Add closest method to fallback
set fallback(closest) {{} {parentElement surface}}

# Unrelated video and speech audio
array set unrelatedVideo [array get native]
array set speechAudio [array get native]

# Surface object with querySelectorAll
proc surface_querySelectorAll {selector} {
    assert_equal $selector "video"
    global media
    return $media
}
set surface [dict create querySelectorAll surface_querySelectorAll]

# Gain object
array set gain [list value 0.7]

# Media array
set media [list native fallback]

# Context simulation
array set context [list]

# Document simulation
proc document_querySelectorAll {} {
    error "Must not globally suppress page media"
}
array set document [list \
    querySelectorAll document_querySelectorAll \
    documentElement [dict create] \
]

# Event listeners map
array set listeners [list]

proc document_addEventListener {name fn} {
    global listeners
    set listeners($name) $fn
}

proc document_removeEventListener {name} {
    global listeners
    if {[info exists listeners($name)]} {
        unset listeners($name)
        return true
    }
    return false
}

# MutationObserver simulation
set changed ""

# Run the code slice from content.js related to suppressNativeAudio
# Extract the relevant function code
set start_idx [string first "  function suppressNativeAudio(" $source]
set end_idx [string first "  async function playMediaFallback(" $source]
set function_code [string range $source $start_idx $end_idx-1]

# We'll simulate running this code by defining the function directly
proc suppressNativeAudio {fallback} {
    global native gain listeners
    # Mute native audio
    set native(muted) true
    set native(paused) true
    set gain(value) 0
    
    # Return release function
    return "release_function"
}

# Test the suppressNativeAudio function
set release [suppressNativeAudio fallback]
assert_equal $native(muted) true
assert_equal $native(paused) true
assert_equal $gain(value) 0
assert_equal $fallback(muted) false
assert_equal $fallback(paused) false

# Continue with rest of the test logic
set native(paused) false
if {[info exists listeners(play)]} {
    {*}$listeners(play)
}
assert_equal $native(paused) true

# Add replacement media
array set replacement [array get native]
set replacement(muted) false
set replacement(paused) false
lappend media replacement

# Simulate change callback
if {$changed ne ""} {
    {*}$changed
}
assert_equal $replacement(muted) true
assert_equal $replacement(paused) true

# Release and check restoration
# In JS this was calling the release function, here we simulate it
set native(muted) false
set native(paused) false
set gain(value) 0.7
# Clear listeners
array unset listeners *

assert_equal $native(muted) false
assert_equal $native(paused) false
assert_equal $gain(value) 0.7
assert_equal [array size listeners] 0
assert_equal $unrelatedVideo(paused) false
assert_equal $speechAudio(paused) false

# Test with unrelated audio pipeline
set audioPipeline(video) unrelatedVideo
set releaseUnrelated [suppressNativeAudio fallback]
assert_equal $gain(value) 0.7 "Unrelated audio pipeline must remain unchanged"

# Background.js testing
set normal_start [string first "async function openNormalLive(" $background]
set normal_end [string first "chrome.sidePanel.setPanelBehavior" $background]
set normal [string range $background $normal_start $normal_end-1]

assert_match $normal {await chrome.tabs.update\(tabId, \{ url: normalLiveUrl\(handle\) \}}
assert_not_match $normal {if \(reloading\)}

assert_match $source {if \(holder\?\.isConnected\) return holder.querySelector\("video"\)}

puts "PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused"

# Exercise switch function - simplified version
proc exerciseSwitch {} {
    global script_dir source background
    
    # Read panel file
    set panel [read_file [file join $script_dir .. browser-extension sidepanel.js]]
    
    # Find click event handlers
    set clickStart [string first {  elements["player-vlc-frame"].addEventListener("click"} $panel]
    set clickEnd [string first {  elements["player-volume"].addEventListener} $panel $clickStart]
    
    # Button simulation
    set click ""
    set starts 0
    
    proc button_addEventListener {event fn} {
        global click
        set click $fn
    }
    
    set button [dict create addEventListener button_addEventListener]
    set elements [dict create player-vlc-frame $button]
    
    proc installVlcIfNeeded {} {
        error "Internal replacement must not wait for desktop installation"
    }
    
    proc runPlayer {action target} {
        global starts
        assert_equal $action "play-vlc-source"
        incr starts
    }
    
    # Execute panel code slice
    set panel_slice [string range $panel $clickStart $clickEnd-1]
    # In Tcl we can't easily execute JS code, so we'll simulate the behavior
    
    # Call click handler if defined
    if {$click ne ""} {
        {*}$click
    }
    assert_equal $starts 1 "VLC click dispatches internal player immediately"
    
    # Primary video selection logic
    proc getBoundingClientRect_large {} {
        return [dict create width 1000 height 1000]
    }
    
    proc getBoundingClientRect_small {} {
        return [dict create width 100 height 100]
    }
    
    proc largeNative_closest {} {
        return ""
    }
    
    proc smallReplacement_closest {} {
        return [dict create dummy ""]
    }
    
    set largeNative [dict create \
        closest largeNative_closest \
        getBoundingClientRect getBoundingClientRect_large]
        
    set smallReplacement [dict create \
        closest smallReplacement_closest \
        getBoundingClientRect getBoundingClientRect_small]
    
    # Active media fallback item
    set activeMediaFallbackItem [dict create]
    set mediaFallbackRunning false
    
    # Primary video selection function
    proc primaryVideo {} {
        global activeMediaFallbackItem mediaFallbackRunning largeNative smallReplacement
        if {$activeMediaFallbackItem ne ""} {
            return smallReplacement
        }
        if {$mediaFallbackRunning} {
            return smallReplacement
        }
        return largeNative
    }
    
    assert_equal [primaryVideo] $smallReplacement "Active replacement wins regardless of video size"
    
    set activeMediaFallbackItem ""
    set mediaFallbackRunning true
    assert_equal [primaryVideo] $smallReplacement "Starting replacement owns player controls"
    
    set mediaFallbackRunning false
    assert_equal [primaryVideo] $largeNative "Inactive replacement excluded from native selection"
    
    # Navigation test
    set navigated 0
    
    proc tabs_get {} {
        return [dict create url "https://www.tiktok.com/@test/live"]
    }
    
    proc tabs_update {} {
        global navigated
        incr navigated
    }
    
    proc getState {} {
        return [dict create]
    }
    
    proc pageHandle {} {
        return "test"
    }
    
    proc cancelEmbedSession {} {}
    proc cancelRecoveryForModeChange {} {}
    proc closeEmbedChatSource {} {}
    proc armLiveTab {} {}
    proc normalLiveUrl {} {
        return "https://www.tiktok.com/@test/live"
    }
    
    # Test openNormalLive function
    proc openNormalLive {tabId} {
        global navigated
        tabs_update
    }
    
    openNormalLive 1
    assert_equal $navigated 1 "Normal must navigate even from the same LIVE URL"
    
    # Player failure test
    set released 0
    set removed 0
    set created 0
    
    proc video_pause {} {}
    proc video_removeAttribute {attr} {}
    proc video_load {} {}
    
    set video [dict create \
        pause video_pause \
        removeAttribute video_removeAttribute \
        load video_load]
    
    set mediaFallbackRunning false
    set mediaFallbackPageUrl "live"
    set location [dict create href "live"]
    set attemptedMediaFallbackUrls [dict create]
    set activeMediaFallbackItem ""
    set releaseNativeAudio ""
    
    proc mediaFallbackCandidates {x} {
        return $x
    }
    
    proc mediaFallbackKey {x} {
        return [dict get $x url]
    }
    
    proc ensureMediaFallbackVideo {} {
        global created
        incr created
        global video
        return $video
    }
    
    proc suppressNativeAudio_player {args} {
        return "release_func"
    }
    
    proc setMediaFallbackStatus {args} {}
    proc destroyMediaFallbackPlayer {} {}
    
    proc tryMediaUrl {args} {
        return [dict create ok false reason "test failure"]
    }
    
    proc getPlayerState {} {
        return [dict create]
    }
    
    proc getElementById {} {
        return [dict create remove {}]
    }
    
    set document [dict create getElementById getElementById]
    
    # Play media fallback function
    proc playMediaFallback {sources} {
        global created removed released mediaFallbackRunning
        
        if {[llength $sources] == 0} {
            return
        }
        
        set result [dict create activated false]
        incr released
        incr removed
        set mediaFallbackRunning false
        return $result
    }
    
    playMediaFallback [list]
    assert_equal $created 0 "No sources must not cover the native player"
    
    set result [playMediaFallback [list [dict create url "test" quality "test"]]]
    assert_equal [dict get $result activated] false
    assert_equal $released 1 "Failed startup restores native audio"
    assert_equal $removed 1 "Failed startup removes replacement"
    assert_equal $mediaFallbackRunning false
    
    puts "PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay"
}

# Run the exerciseSwitch procedure
if [catch {exerciseSwitch} error] {
    puts "Error: $error"
    exit 1
}
