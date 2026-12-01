#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "084c124259ba2f33652a413c727ebbed2f1e95e79ceb67d509dd3aeb17180c01", "source_sha256": "7f212cf0fe3db5efe5f092422cac96ad1316f124a9f691c68c21011b275d8416", "target_language": "tcl"}
# test_mobile_bridge.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl Port of test_mobile_bridge.cjs
# This script tests the mobile webview bridge JavaScript file for security and compliance

package require Tcl 8.6

# Function to read file content
proc readFile {filename} {
    if {![file exists $filename]} {
        error "File not found: $filename"
    }
    set fh [open $filename r]
    set content [read $fh]
    close $fh
    return $content
}

# Function to check if substring exists in string
proc contains {string substring} {
    return [expr {[string first $substring $string] != -1}]
}

# Function to check if substring does NOT exist in string
proc notContains {string substring} {
    return [expr {[string first $substring $string] == -1}]
}

# Get current directory and determine paths
set scriptDir [file dirname [info script]]
set root [file normalize [file join $scriptDir ".."]]
set bridgePath [file join $root "mobile-shared" "webview-bridge.js"]

# Read the main bridge file
set source [readFile $bridgePath]

# Validate that the JavaScript can be parsed (basic syntax check)
# In Tcl we'll just do a basic check by ensuring it's not empty
if {$source eq ""} {
    error "Bridge file is empty or could not be read"
}

# Assertions - Check for required content
set assertions {}
lappend assertions [list "location.hostname !== \"www.tiktok.com\"" [contains $source "location.hostname !== \"www.tiktok.com\""]]
lappend assertions [list "root.top === root" [contains $source "root.top === root"]]
lappend assertions [list "if (!isTop) return" [contains $source "if (!isTop) return"]]
lappend assertions [list "MAX_MESSAGE_BYTES = 64 * 1024" [contains $source "MAX_MESSAGE_BYTES = 64 * 1024"]]
lappend assertions [list "MAX_AUDIO_SECONDS = 12" [contains $source "MAX_AUDIO_SECONDS = 12"]]
lappend assertions [list "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400" [contains $source "QUICK_RECOVER_RELOAD_COOLDOWN_MS = 400"]]
lappend assertions [list "ALLOWED_COMMANDS" [contains $source "ALLOWED_COMMANDS"]]
lappend assertions [list "\"set-auto-reconnect\"" [contains $source "\"set-auto-reconnect\""]]
lappend assertions [list "\"set-limiter\"" [contains $source "\"set-limiter\""]]
lappend assertions [list "\"scan-recommendations\"" [contains $source "\"scan-recommendations\""]]
lappend assertions [list "\"cancel-recommendation-scan\"" [contains $source "\"cancel-recommendation-scan\""]]
lappend assertions [list "MAX_MEDIA_URLS = 12" [contains $source "MAX_MEDIA_URLS = 12"]]
lappend assertions [list "const mediaUrls = new Map()" [contains $source "const mediaUrls = new Map()"]]
lappend assertions [list "emit(\"media-url\"" [contains $source "emit(\"media-url\""]]
lappend assertions [list "addEventListener(\"message\"" [contains $source "addEventListener(\"message\""]]
lappend assertions [list ".send =" [notContains $source ".send ="]]
lappend assertions [list "document.cookie" [notContains $source "document.cookie"]]
lappend assertions [list "localStorage" [notContains $source "localStorage"]]
lappend assertions [list "FORCE_RETURN_KEY = \"tlc-force-return\"" [contains $source "FORCE_RETURN_KEY = \"tlc-force-return\""]]
lappend assertions [list "sessionStorage.getItem(FORCE_RETURN_KEY)" [contains $source "sessionStorage.getItem(FORCE_RETURN_KEY)"]]
lappend assertions [list "sessionStorage.clear" [notContains $source "sessionStorage.clear"]]
lappend assertions [list "innerHTML" [notContains $source "innerHTML"]]

# Run all assertions
foreach assertion $assertions {
    lassign $assertion description result
    if {!$result} {
        error "Assertion failed: $description"
    }
}

# Check copies in iOS and Android directories
set copies [list \
    [file join $root ".." "mobile" "ios" "Resources" "webview-bridge.js"] \
    [file join $root ".." "mobile" "android" "app" "src" "main" "res" "raw" "webview_bridge.js"] \
]

foreach copy $copies {
    set copyPath [file normalize $copy]
    if {[file exists $copyPath]} {
        set copyContent [readFile $copyPath]
        if {$copyContent ne $source} {
            error "Bridge copy drifted: $copyPath"
        }
    } else {
        error "Bridge copy not found: $copyPath"
    }
}

puts "PASS: mobile bridge origin, main-frame, size, command, audio-duration and storage guards"
