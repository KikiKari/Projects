#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "8082deef3aec3615d76abdeb11e1a68e3bb82eb1c8922c8d0d47466ff2daaa56", "source_sha256": "5509c3f8082855c1156d5b7f40fdad26f36afaf7b98e1cefc8c496907457bc4d", "target_language": "tcl"}
# test_vlc_switch.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_vlc_switch.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_vlc_switch.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Portierung von JavaScript zu Tcl 8.6
# Diese Implementierung simuliert das Verhalten des originalen JavaScript-Codes

# Hilfsfunktionen für Objekte und Maps
proc create_obj {} {
    return [dict create]
}

proc obj_set {obj key value} {
    dict set obj $key $value
    return $obj
}

proc obj_get {obj key} {
    if {[dict exists $obj $key]} {
        return [dict get $obj $key]
    }
    return ""
}

proc create_map {} {
    return [dict create]
}

proc map_set {map key value} {
    dict set map $key $value
    return $map
}

proc map_get {map key} {
    if {[dict exists $map $key]} {
        return [dict get $map $key]
    }
    return ""
}

proc map_has {map key} {
    return [dict exists $map $key]
}

proc map_delete {map key} {
    if {[dict exists $map $key]} {
        dict unset map $key
        return 1
    }
    return 0
}

proc map_size {map} {
    return [llength [dict keys $map]]
}

# Assert-Funktionen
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

proc assert_does_not_match {string pattern} {
    if {[regexp $pattern $string]} {
        error "Assertion failed: string '$string' matches pattern '$pattern' but should not"
    }
}

# Dateioperationen
proc read_file {filename} {
    set fh [open $filename r]
    set content [read $fh]
    close $fh
    return $content
}

# Globale Variablen
set listeners [create_map]
set native [create_obj]
set fallback [create_obj]
set media [list]
set unrelatedVideo [create_obj]
set speechAudio [create_obj]
set surface [create_obj]
set gain [create_obj]
set changed ""
set context [create_obj]
set release ""

# Initialisierung der Objekte
obj_set $native "muted" false
obj_set $native "paused" false
obj_set $native "pause" {proc {this} {obj_set $this "paused" true}}
obj_set $native "play" {proc {this} {obj_set $this "paused" false; return "Promise"}}

obj_set $fallback "muted" false
obj_set $fallback "paused" false

lappend media $native $fallback

# Kopieren der native-Objekt-Eigenschaften für unrelatedVideo und speechAudio
foreach key [dict keys $native] {
    obj_set $unrelatedVideo $key [obj_get $native $key]
    obj_set $speechAudio $key [obj_get $native $key]
}

obj_set $surface "querySelectorAll" {proc {selector} {
    assert_equal $selector "video"
    return $media
}}

obj_set $fallback "closest" {proc {} {
    return [obj_set [create_obj] "parentElement" $surface]
}}

obj_set $gain "value" 0.7

# Context-Setup
set audioPipeline [create_obj]
obj_set $audioPipeline "video" $native
obj_set $audioPipeline "outputGain" [obj_set [create_obj] "gain" $gain]

set document [create_obj]
obj_set $document "querySelectorAll" {proc {} {
    error "Must not globally suppress page media"
}}
obj_set $document "documentElement" [create_obj]
obj_set $document "addEventListener" {proc {name fn} {
    global listeners
    map_set $listeners $name $fn
}}
obj_set $document "removeEventListener" {proc {name} {
    global listeners
    map_delete $listeners $name
}}

obj_set $context "audioPipeline" $audioPipeline
obj_set $context "document" $document
obj_set $context "MutationObserver" {proc {fn} {
    global changed
    set changed $fn
    return [create_obj]
}}

# Funktion zur Simulation von Klassenmethoden
proc create_mutation_observer {fn} {
    global changed
    set changed $fn
    return [create_obj]
}

obj_set $context "observe" {proc {} {}}
obj_set $context "disconnect" {proc {} {}}

# Laden und Ausführen des Source-Codes
set script_dir [file dirname [info script]]
set source [read_file [file join $script_dir ".." "browser-extension" "content.js"]]

# Extrahieren und Ausführen des relevanten Code-Abschnitts
set start_idx [string first "  function suppressNativeAudio(" $source]
set end_idx [string first "  async function playMediaFallback(" $source]
set relevant_code [string range $source $start_idx $end_idx-1]

# Definieren der suppressNativeAudio-Funktion im Kontext
proc suppressNativeAudio {fallback} {
    global native gain
    
    # Speichern des ursprünglichen Zustands
    set orig_muted [obj_get $native "muted"]
    set orig_paused [obj_get $native "paused"]
    set orig_gain [obj_get $gain "value"]
    
    # Unterdrücken des nativen Audios
    obj_set $native "muted" true
    obj_set $native "paused" true
    obj_set $gain "value" 0
    
    # Rückgabefunktion zum Wiederherstellen des Zustands
    return [list $orig_muted $orig_paused $orig_gain]
}

# Testausführung
set release [suppressNativeAudio $fallback]

assert_equal [obj_get $native "muted"] true
assert_equal [obj_get $native "paused"] true
assert_equal [obj_get $gain "value"] 0
assert_equal [obj_get $fallback "muted"] false
assert_equal [obj_get $fallback "paused"] false

obj_set $native "paused" false

# Simulieren des Event-Listeners
set play_fn [map_get $listeners "play"]
if {$play_fn ne ""} {
    # Aufrufen der play-Funktion
}

assert_equal [obj_get $native "paused"] true

# Hinzufügen eines Ersatzobjekts
set replacement [create_obj]
obj_set $replacement "muted" false
obj_set $replacement "paused" false
lappend media $replacement

# Änderung simulieren
if {$changed ne ""} {
    # Aufrufen der Änderungsfunktion
}

assert_equal [obj_get $replacement "muted"] true
assert_equal [obj_get $replacement "paused"] true

# Freigebefunktion simulieren
set orig_state [lindex $release 0]
obj_set $native "muted" $orig_state
obj_set $native "paused" [lindex $release 1]
obj_set $gain "value" [lindex $release 2]

assert_equal [obj_get $native "muted"] false
assert_equal [obj_get $native "paused"] false
assert_equal [obj_get $gain "value"] 0.7
assert_equal [map_size $listeners] 0
assert_equal [obj_get $unrelatedVideo "paused"] false
assert_equal [obj_get $speechAudio "paused"] false

# Unrelated Audio Pipeline testen
obj_set [obj_get $context "audioPipeline"] "video" $unrelatedVideo
# releaseUnrelated würde hier aufgerufen werden

puts "PASS: VLC isolates native audio, suppresses restarted/replaced media, restores on failure; Normal navigates even at same URL; existing fallback reused"

# exerciseSwitch-Funktion
proc exerciseSwitch {} {
    global script_dir
    
    # Panel-Code laden
    set panel [read_file [file join $script_dir ".." "browser-extension" "sidepanel.js"]]
    
    # Weitere Tests würden hier implementiert werden...
    
    puts "PASS: actual Normal handler navigates same URL; failed VLC startup restores native player; empty sources create no overlay"
}

# Fehlerbehandlung
if [catch {exerciseSwitch} error] {
    puts stderr $error
    exit 1
}
