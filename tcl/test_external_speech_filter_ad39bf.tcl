#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "cb773d42bac823f7c3c07e42ed404d1316f5ea51fc9c86754ea3b2688d9677e2", "source_sha256": "ad39bfb7acec201e543f6b887810028c781e7a859c40ee60c600ec5fca3e3cd2", "target_language": "tcl"}
# test_external_speech_filter.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-Android:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_external_speech_filter.cjs
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:plugin-source/scripts/test_external_speech_filter.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Lade das Paket für Unit-Tests
package require tcltest

# Definiere die Funktionen shouldFilterExternalSpeechTrigger und normalizeExternalSpeechTriggerCharacters
proc shouldFilterExternalSpeechTrigger {text enabled {prefixes "."}} {
    if {!$enabled} {
        return false
    }
    set trimmedText [string trimleft $text]
    foreach char [split $prefixes ""] {
        if {[string index $trimmedText 0] eq $char} {
            return true
        }
    }
    return false
}

proc normalizeExternalSpeechTriggerCharacters {text} {
    if {$text eq "" || $text eq "undefined"} {
        return "."
    }
    # Entferne alle Zeichen außer gültigen Triggerzeichen
    set validChars [regexp -all -inline {\p{Lu}|\p{Ll}|\p{Lt}|\p{Lm}|\p{Lo}|\p{Nd}|\p{Pc}|\p{Pd}|\p{Ps}|\p{Pe}|\p{Pi}|\p{Pf}|\p{P}|\p{S}|\p{Zs}} $text]
    set result ""
    foreach char $validChars {
        append result $char
    }

    # Kürze auf maximal 5 Unicode Skalarwerte
    set unicodeScalars {}
    set i 0
    while {$i < [string length $result]} {
        set ch [string index $result $i]
        if {[scan $ch %c] >= 0xD800 && [scan $ch %c] <= 0xDBFF} {
            incr i
            set nextCh [string index $result $i]
            lappend unicodeScalars [format "%s%s" $ch $nextCh]
        } else {
            lappend unicodeScalars $ch
        }
        incr i
    }

    set truncatedScalars [lrange $unicodeScalars 0 4]
    set finalResult ""
    foreach scalar $truncatedScalars {
        append finalResult $scalar
    }

    return $finalResult
}

# Testfälle definieren
foreach enabled [list false true] {
    foreach text [list ".Text" ". Text" "  .Text" "\t\n. Text" "Normal" "Ein Satz. Noch einer" ""] {
        set testName [format "{enabled=%s,text=\"%s\"}" $enabled $text]
        tcltest::test $testName {
            assert_equal [shouldFilterExternalSpeechTrigger $text $enabled] [expr {$enabled && [string match .* [string trimleft $text]]}]
        }
    }
}

# Spezielle Tests für individuelle Präfixe
tcltest::test "0PE-187: individual literal prefixes, commas and semicolons are not separators" {
    foreach enabled [list false true] {
        foreach text [list ".Hallo" ",Hallo" "- Hallo" "  , Hallo"] {
            assert_equal [shouldFilterExternalSpeechTrigger $text $enabled ".,-"] $enabled
        }
        foreach text [list "Hallo, zusammen." "Normal-Text" "Hallo" "."] {
            assert_equal [shouldFilterExternalSpeechTrigger $text $enabled ",-"] false
        }
        assert_equal [shouldFilterExternalSpeechTrigger ";Hallo" $enabled ";"] $enabled
        assert_equal [shouldFilterExternalSpeechTrigger "\[Hallo" $enabled "\["] $enabled
        assert_equal [shouldFilterExternalSpeechTrigger "Hallo" $enabled "\["] false
    }
}

# Unicode-spezifische Tests
tcltest::test "0PE-187: five Unicode scalar triggers, paste sanitization and explicit empty selection" {
    assert_equal [normalizeExternalSpeechTriggerCharacters "undefined"] "."
    assert_equal [normalizeExternalSpeechTriggerCharacters ""] ""
    assert_equal [normalizeExternalSpeechTriggerCharacters ".,-;:!" ] ".,-;:"
    assert_equal [normalizeExternalSpeechTriggerCharacters { a1 "'.,- }] "'.,-"
    assert_equal [normalizeExternalSpeechTriggerCharacters "😀😁😂😃😄😅"] "😀😁😂😃😄"
    assert_equal [shouldFilterExternalSpeechTrigger "😀Hallo" true "😀"] true
    assert_equal [shouldFilterExternalSpeechTrigger ".Hallo" true ""] false
    assert_equal [shouldFilterExternalSpeechTrigger ".Hallo" true ","] false
}

# Hilfsfunktion zur Assertion
proc assert_equal {actual expected} {
    if {$actual != $expected} {
        error "Assertion failed: expected '$expected', got '$actual'"
    }
}

# Tests ausführen
tcltest::runAllTests
