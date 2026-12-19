#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "2c4eccc0b03077e0b51764c63e42bed2982f80a35fd376d50901ad5ae4a4cfa1", "source_sha256": "d621cc235822749be89b878ff4aa2281b7b365bec6ae097309a7992a2c988600", "target_language": "tcl"}
# test_mobile_bridge.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6

proc readFile {path} {
    set fh [open $path rb]
    set data [read $fh]
    close $fh
    return [encoding convertfrom utf-8 $data]
}

proc assertIncludes {haystack needle} {
    if {[string first $needle $haystack] < 0} {
        error "Assertion failed: source does not include: $needle"
    }
}

proc assertNotIncludes {haystack needle} {
    if {[string first $needle $haystack] >= 0} {
        error "Assertion failed: source includes forbidden: $needle"
    }
}

set scriptDir [file dirname [file normalize [info script]]]
set root [file normalize [file join $scriptDir ..]]
set bridgePath [file join $root mobile-shared webview-bridge.js]
set source [readFile $bridgePath]

assertIncludes $source {location.hostname !== "www.tiktok.com"}
assertIncludes $source {root.top === root}
assertIncludes $source {if (!isTop) return}
assertIncludes $source {MAX_MESSAGE_BYTES = 64 * 1024}
assertIncludes $source {MAX_AUDIO_SECONDS = 12}
assertIncludes $source {QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400}
assertIncludes $source {ALLOWED_COMMANDS}
assertIncludes $source {"set-auto-reconnect"}
assertIncludes $source {"set-limiter"}
assertIncludes $source {"scan-recommendations"}
assertIncludes $source {"cancel-recommendation-scan"}
assertIncludes $source {MAX_MEDIA_URLS = 12}
assertIncludes $source {const mediaUrls = new Map()}
assertIncludes $source {emit("media-url"}
assertIncludes $source {addEventListener("message"}
assertNotIncludes $source {.send =}
assertNotIncludes $source {document.cookie}
assertNotIncludes $source {localStorage}
assertIncludes $source {FORCE_RETURN_KEY = "tlc-force-return"}
assertIncludes $source {sessionStorage.getItem(FORCE_RETURN_KEY)}
assertNotIncludes $source {sessionStorage.clear}
assertNotIncludes $source {innerHTML}

if {[info exists ::env(TLC_IOS_ROOT)]} {
    set iosRoot $::env(TLC_IOS_ROOT)
} else {
    set iosRoot [file normalize [file join $root ..]]
}
if {[info exists ::env(TLC_ANDROID_ROOT)]} {
    set androidRoot $::env(TLC_ANDROID_ROOT)
} else {
    set androidRoot [file normalize [file join $root ..]]
}

set copies [list \
    [file normalize [file join $iosRoot mobile ios Resources webview-bridge.js]] \
    [file normalize [file join $androidRoot mobile android app src main res raw webview_bridge.js]] \
]

foreach copy $copies {
    set copySource [readFile $copy]
    if {$copySource ne $source} {
        error "Bridge copy drifted: $copy"
    }
}

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
