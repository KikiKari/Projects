#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "53a91786ea85322a785faa191e5735026f7df2c43e99d524dd65e33a3b3966d4", "source_sha256": "6fedbe9fcdd0c383b535033e5e8a47eb3a6b6d0853c53fa4762561031e4b2aa4", "target_language": "tcl"}
# test_mobile_bridge.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl-Portierung des JavaScript-Tests für mobile Brücke

# Hilfsfunktionen für Dateioperationen und Assertions
proc read_file {filename} {
    set fh [open $filename r]
    set content [read $fh]
    close $fh
    return $content
}

proc assert_equal {actual expected msg} {
    if {$actual ne $expected} {
        error "Assertion failed: $msg"
    }
}

proc assert_ok {condition msg} {
    if {![expr $condition]} {
        error "Assertion failed: $msg"
    }
}

proc assert_not_ok {condition msg} {
    if {[expr $condition]} {
        error "Assertion failed: $msg"
    }
}

# Hauptverzeichnis bestimmen (relativ zum Skript)
set script_dir [file dirname [info script]]
set root [file normalize [file join $script_dir ..]]

# Pfad zur Bridge-Datei
set bridge_path [file join $root mobile-shared webview-bridge.js]

# Quelltext lesen
set source [read_file $bridge_path]

# Assertions durchführen
assert_ok [string match "*location.hostname !== \"www.tiktok.com\"*" $source] \
    "source includes location.hostname check"

assert_ok [string match "*root.top === root*" $source] \
    "source includes root.top check"

assert_ok [string match "*if (!isTop) return*" $source] \
    "source includes isTop guard"

assert_ok [string match "*MAX_MESSAGE_BYTES = 64 \* 1024*" $source] \
    "source includes MAX_MESSAGE_BYTES"

assert_ok [string match "*MAX_AUDIO_SECONDS = 12*" $source] \
    "source includes MAX_AUDIO_SECONDS"

assert_ok [string match "*QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400*" $source] \
    "source includes QUICK_RECOVER_RELOAD_COOLDOWN_MS"

assert_ok [string match "*ALLOWED_COMMANDS*" $source] \
    "source includes ALLOWED_COMMANDS"

assert_ok [string match "*\"set-auto-reconnect\"*" $source] \
    "source includes set-auto-reconnect command"

assert_ok [string match "*\"set-limiter\"*" $source] \
    "source includes set-limiter command"

assert_ok [string match "*\"scan-recommendations\"*" $source] \
    "source includes scan-recommendations command"

assert_ok [string match "*\"cancel-recommendation-scan\"*" $source] \
    "source includes cancel-recommendation-scan command"

assert_ok [string match "*MAX_MEDIA_URLS = 12*" $source] \
    "source includes MAX_MEDIA_URLS"

assert_ok [string match "*const mediaUrls = new Map()*" $source] \
    "source includes mediaUrls Map"

assert_ok [string match "*emit(\"media-url\"*" $source] \
    "source includes emit media-url"

assert_ok [string match "*addEventListener(\"message\"*" $source] \
    "source includes addEventListener message"

assert_not_ok [string match "*.send =*" $source] \
    "source does not include .send assignment"

assert_not_ok [string match "*document.cookie*" $source] \
    "source does not include document.cookie"

assert_not_ok [string match "*localStorage*" $source] \
    "source does not include localStorage"

assert_ok [string match "*FORCE_RETURN_KEY = \"tlc-force-return\"*" $source] \
    "source includes FORCE_RETURN_KEY"

assert_ok [string match "*sessionStorage.getItem(FORCE_RETURN_KEY)*" $source] \
    "source includes sessionStorage getItem"

assert_not_ok [string match "*sessionStorage.clear*" $source] \
    "source does not include sessionStorage.clear"

assert_not_ok [string match "*innerHTML*" $source] \
    "source does not include innerHTML"

# Pfade zu den Kopien definieren
set copies [list \
    [file join $root .. mobile ios Resources webview-bridge.js] \
    [file join $root .. mobile android app src main res raw webview_bridge.js] \
]

# Kopien prüfen
foreach copy $copies {
    if {[file exists $copy]} {
        set copy_content [read_file $copy]
        assert_equal $copy_content $source "Bridge copy drifted: $copy"
    }
}

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
