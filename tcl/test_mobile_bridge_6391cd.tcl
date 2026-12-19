#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "5a42d80b73e319665e5a1c0a112fd72748e177f6a09f24096ab46c4c6d4a9f24", "source_sha256": "6391cdc2962b097d9208e2eef66b237304295896cafd28cf842ae9aba661ce2f", "target_language": "tcl"}
# test_mobile_bridge.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

proc assert {condition message} {
    if {!$condition} {
        error $message
    }
}

proc assert_includes {source needle} {
    if {[string first $needle $source] < 0} {
        error "Expected source to include: $needle"
    }
}

proc assert_not_includes {source needle} {
    if {[string first $needle $source] >= 0} {
        error "Expected source not to include: $needle"
    }
}

proc assert_equal {actual expected message} {
    if {![string equal $actual $expected]} {
        error $message
    }
}

set script_dir [file dirname [info script]]
set root [file normalize [file join $script_dir ..]]
set bridgePath [file join $root mobile-shared webview-bridge.js]

set f [open $bridgePath r]
fconfigure $f -encoding utf-8
set source [read $f]
close $f

if {[catch {exec node --check $bridgePath} err]} {
    error "Syntax error in $bridgePath: $err"
}

assert_includes $source {location.hostname !== "www.tiktok.com"}
assert_includes $source {root.top === root}
assert_includes $source {if (!isTop) return}
assert_includes $source {MAX_MESSAGE_BYTES = 64 * 1024}
assert_includes $source {MAX_AUDIO_SECONDS = 12}
assert_includes $source {QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400}
assert_includes $source {ALLOWED_COMMANDS}
assert_includes $source {"set-auto-reconnect"}
assert_includes $source {"set-limiter"}
assert_includes $source {"scan-recommendations"}
assert_includes $source {"cancel-recommendation-scan"}
assert_includes $source {MAX_MEDIA_URLS = 12}
assert_includes $source {const mediaUrls = new Map()}
assert_includes $source {emit("media-url"}
assert_includes $source {addEventListener("message"}
assert_not_includes $source {.send =}
assert_not_includes $source {document.cookie}
assert_not_includes $source {localStorage}
assert_includes $source {FORCE_RETURN_KEY = "tlc-force-return"}
assert_includes $source {sessionStorage.getItem(FORCE_RETURN_KEY)}
assert_not_includes $source {sessionStorage.clear}
assert_not_includes $source {innerHTML}

set copies {}
if {[info exists ::env(TLC_IOS_ROOT)] && $::env(TLC_IOS_ROOT) ne ""} {
    lappend copies [file join $::env(TLC_IOS_ROOT) mobile ios Resources webview-bridge.js]
}
lappend copies [file join $root .. mobile android app src main res raw webview_bridge.js]

foreach copy $copies {
    set f [open $copy r]
    fconfigure $f -encoding utf-8
    set copy_source [read $f]
    close $f
    assert_equal $copy_source $source "Bridge copy drifted: $copy"
}

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
