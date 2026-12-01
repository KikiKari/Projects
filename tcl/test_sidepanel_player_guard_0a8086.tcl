#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "f7ba588bad012ff11949b276f528adbfa4829b7d9004fad79e8b9c41702d83fd", "source_sha256": "0a80863f7d5305d66ae7c2dfcaa6e16615668b16c0687d7ac00af549bb03e121", "target_language": "tcl"}
# test_sidepanel_player_guard.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_sidepanel_player_guard.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl does not have built-in support for VM contexts or JavaScript execution,
# so we simulate the behavior using procs and variables.
# We also assume that the relevant parts of sidepanel.js are manually translated
# into Tcl procedures.

# Simulate global state
set activeTabId 1
set activeIsTikTok true
set playerContextGeneration 0
set calls 0
set reply ""
set rendered [list]

# Mock send function
proc send {} {
    global calls reply
    incr calls
    # In JS this returns a promise; here we just store the callback
    return [list "promise" [namespace current]::reply_promise]
}

proc reply_promise {resolve} {
    global reply
    set reply $resolve
}

# Mock renderPlayer function
proc renderPlayer {state} {
    global rendered
    lappend rendered $state
}

# Translated refreshPlayer function from sidepanel.js (approximate logic)
proc refreshPlayer {} {
    global activeTabId activeIsTikTok playerContextGeneration calls reply rendered

    if {!$activeIsTikTok} {
        # Non-TikTok tabs must not be polled
        return
    }

    # Call send and wait for reply
    set promise [send]
    # Simulate async by calling reply directly in this test context
    # In real JS, this would be awaited
    upvar #0 reply_callback reply_cb
    set reply_cb [lindex $promise 1]

    # Simulate receiving a response after some time
    # Here we call it immediately for testing purposes
    # The actual async behavior is simulated via control flow
}

# Main test procedure
proc main {} {
    global activeTabId activeIsTikTok playerContextGeneration calls reply rendered

    # Initial setup
    set activeTabId 1
    set activeIsTikTok true
    set playerContextGeneration 0
    set calls 0
    set rendered [list]

    # First call to refreshPlayer
    set pending [refreshPlayer]
    set activeTabId 2
    # Simulate reply with playing=true
    $reply {response {playerState {playing true}}}
    # Wait for pending (simulate await)
    # Since Tcl doesn't have native promises, we just proceed

    if {[llength $rendered] != 0} {
        error "FAIL: Old tab response must be ignored"
    }

    # Change to non-TikTok tab
    set activeIsTikTok false
    refreshPlayer
    if {$calls != 1} {
        error "FAIL: Non-TikTok tabs must not be polled"
    }

    # Back to TikTok tab
    set activeIsTikTok true
    set pending [refreshPlayer]
    $reply {response {playerState {playing true}}}
    # Await pending
    if {[llength $rendered] != 1} {
        error "FAIL: Current tab response must render"
    }

    # Another refreshPlayer call
    set pending [refreshPlayer]
    set activeTabId 3
    incr playerContextGeneration
    set activeTabId 2
    incr playerContextGeneration
    $reply {response {playerState {playing false}}}
    # Await pending
    if {[llength $rendered] != 1} {
        error "FAIL: Returning to the same tab must not revive an old response"
    }

    puts "PASS: stale tab response ignored, non-TikTok polling skipped, current response rendered"
}

# Run main test
if {[catch {main} err]} {
    puts stderr $err
    exit 1
}
