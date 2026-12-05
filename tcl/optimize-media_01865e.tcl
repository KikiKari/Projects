#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "cf1ab47d8d3ed8f2867485c07fa00545194612f7642d885f1029da66aa922176", "source_sha256": "01865e120d0e52b50fea21a5f976ac63af413e6829f861a5d31d7898bd4dbaf4", "target_language": "tcl"}
# optimize-media.mjs — portiert nach tcl
# Quelle: javascript, Onboarding@main:scripts/optimize-media.mjs
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6

set scriptDir [file dirname [file normalize [info script]]]
set directory [file normalize [file join $scriptDir .. public media]]

foreach source [glob -nocomplain -directory $directory -types f *.png] {
    set stem [file rootname [file tail $source]]
    set webp [file join $directory "${stem}.webp"]
    set avif [file join $directory "${stem}.avif"]

    if {[catch {exec cwebp -quiet -q 84 $source -o $webp} err]} {
        error "cwebp fehlgeschlagen für $source: $err"
    }
    if {[catch {exec avifenc -q 58 $source $avif} err]} {
        error "avifenc fehlgeschlagen für $source: $err"
    }
}

puts "WebP- und AVIF-Derivate erzeugt."
