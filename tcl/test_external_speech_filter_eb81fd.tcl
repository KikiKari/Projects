#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "05a4edcf854ea4969cf858d43b0b9f27563a91c4a5b312a219c66d903c422107", "source_sha256": "eb81fd5b4d59611193f5e43707427445a9fe15c6e9cdd9b63e67b06cf29e3a88", "target_language": "tcl"}
# test_external_speech_filter.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Tcl-Paket fuer Unit-Tests laden
package require tcltest

# Funktion zur Emulation von shouldFilterExternalSpeechTrigger
proc shouldFilterExternalSpeechTrigger {text enabled} {
    if {$enabled} {
        # Entferne fuehrende Leerzeichen und pruefe, ob der Text mit einem Punkt beginnt
        set trimmed [string trimleft $text]
        if {[string length $trimmed] > 0 && [string index $trimmed 0] eq "."} {
            return true
        }
    }
    return false
}

# Testfaelle definieren
foreach enabled {false true} {
    foreach text {.Text {. Text} {  .Text} {\t\n. Text} {Normal} {Ein Satz. Noch einer} {}} {
        # Testname generieren
        set testName [format "{enabled: %s, text: \"%s\"}" $enabled $text]
        
        # Testfall registrieren
        tcltest::test "shouldFilterExternalSpeechTrigger-$testName" "" {
            # Erwartetes Ergebnis berechnen
            set expected [expr {$enabled && [string match .* [string trimleft $text]]}]
            
            # Tatsaechliches Ergebnis berechnen
            set actual [shouldFilterExternalSpeechTrigger $text $enabled]
            
            # Vergleich durchfuehren
            expr {$actual eq $expected}
        } {1}
    }
}

# Tests ausfuehren
tcltest::runAllTests
