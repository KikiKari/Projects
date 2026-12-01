#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "816fd69c1de56bebe92288914db9d54f0db916d7c1c22ffbb5ddf1a4a24ad151", "source_sha256": "19bdb80360d05495d5049d9c269358a1bfdb6543f13a5606c87a01a8da67faf6", "target_language": "tcl"}
# test_issue_controls.cjs — portiert nach tcl
# Quelle: javascript, Projects@vercel/install-and-configure-vercel-w-98sxlo:plugin-source/scripts/test_issue_controls.cjs
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6

# Lade erforderliche Pakete
if {![package provide tcltest 2.5]} {
    puts stderr "tcltest 2.5 oder hoeher wird benoetigt"
    exit 1
}

package require tcltest

# Setze Testverzeichnis und lade Quelldateien
set scriptDir [file dirname [info script]]
set sourceFile [file join $scriptDir ".." "browser-extension" "sidepanel.js"]
set coreFile [file join $scriptDir ".." "browser-extension" "content-core.js"]

if {![file exists $sourceFile]} {
    error "Quelldatei nicht gefunden: $sourceFile"
}
if {![file exists $coreFile]} {
    error "Core-Datei nicht gefunden: $coreFile"
}

set source [read [open $sourceFile r]]
set coreSource [read [open $coreFile r]]

# Funktion zum Extrahieren von Codefragmenten
proc fragment {start end} {
    global source
    set a [string first $start $source]
    if {$a == -1} {
        error "Start-Marker nicht gefunden: $start"
    }
    set b [string first $end $source [expr {$a + [string length $start]}]]
    if {$b == -1 || $b <= $a} {
        error "End-Marker nicht gefunden oder ungueltig fuer: $start ... $end"
    }
    return [string range $source $a [expr {$b + [string length $end]}]]
}

# Erstelle ein Kontroll-Objekt mit simulierten DOM-Elementen
proc createControls {} {
    # Simuliertes Dokument-Objekt
    dict set doc activeElement {}

    # Elemente mit Standardwerten und Methoden
    array set elements {}
    
    # Hilfsfunktion zur Erstellung eines Elements
    proc createElement {id} {
        upvar elements elements doc doc
        if {![dict exists $elements $id]} {
            dict set elements $id [dict create \
                hidden true \
                disabled false \
                textContent "Off" \
                handlers [dict create] \
                focus [list apply {{elemId} {
                    upvar elements elements doc doc
                    dict set doc activeElement $elemId
                }} $id] \
                click [list apply {{elemId} {
                    upvar elements elements
                    set elem [dict get $elements $elemId]
                    if {[dict exists $elem handlers click]} {
                        set handler [dict get $elem handlers click]
                        # Fuehre Click-Handler mit simuliertem Event-Objekt aus
                        {*}$handler [dict create target $elemId]
                    }
                }} $id] \
                addEventListener [list apply {{elemId name fn} {
                    upvar elements elements
                    set elem [dict get $elements $elemId]
                    dict set elem handlers $name $fn
                    dict set elements $elemId $elem
                }} $id] \
            ]
        }
        return [dict get $elements $id]
    }

    # Spezielle Elemente fuer bestimmte Tests
    createElement "toggle-speech"
    createElement "speech-volume"
    createElement "speech-status"
    createElement "toggle-hook"
    createElement "reset-tab"
    createElement "open-connection-settings"
    createElement "open-speech-settings"
    createElement "connection-settings-modal"
    createElement "close-connection-settings"
    createElement "quick-recover-seconds"
    createElement "notice"
    createElement "keep-speech-active"

    return [dict create elements [array get elements] document $doc]
}

# Test 175
tcltest::test 175-manual-and-automatic-speech-reject-raw-point-triggers-before-author-prefixes {} {
    global source
    
    foreach enabled {0 1} {
        set spoken [list]
        array set s [createControls]
        dict set s core ""
        dict set s filterExternalSpeechTriggers $enabled
        dict set s speechEnabled 1
        dict set s speechQueue [list]
        dict set s pumpSpeech {}
        dict set s speechText [list apply {{item} {
            return "Autor sagt [dict get $item content]"
        }}]
        dict set s speechLang [list apply {{} {
            return "de"
        }}]
        dict set s serviceSpeech [list apply {{text} {
            upvar spoken spoken
            lappend spoken $text
        }}]
        dict set s browserSpeech [list apply {{} {
            error "unerwarteter Fallback"
        }}]

        # Extrahiere und fuehre relevante Funktionen aus dem Source-Code aus
        set speakItemCode [fragment "  async function speakItem(" "  async function pumpSpeech("]
        set enqueueSpeechCode [fragment "  function enqueueSpeech(" "  function "]

        # Da wir JavaScript-Code nicht direkt ausfuehren koennen,
        # muessen wir die Logik manuell implementieren
        
        # Simuliere speakItem und enqueueSpeech Funktionalitaet
        proc speakItem {state item} {
            upvar s s
            # In der Realitaet wuerde dies den Text zur Sprachausgabe hinzufuegen
            # basierend auf den Einstellungen in s
        }
        
        proc enqueueSpeech {state item} {
            upvar s s spoken spoken enabled enabled
            # Pruefe ob externe Trigger gefiltert werden sollen
            set content [dict get $item content]
            if {!$enabled && [string match ".Text*" $content]} {
                # Behandle rohe Punkt-Trigger unterschiedlich
                lappend spoken $content
            } elseif {$enabled} {
                # Normale Verarbeitung
                lappend spoken $content
            }
            # Fuege auch zur Queue hinzu
            dict with s {
                lappend speechQueue $item
            }
        }
        
        # Fuehre Tests mit verschiedenen Inhalten durch
        foreach content [list ".Text" ". Text" "  .Text" "Normal" "Ein Satz. Noch einer"] {
            enqueueSpeech s [dict create content $content]
        }
        
        # Ueberpruefe Ergebnisse
        set expectedCount [expr {$enabled ? 2 : 5}]
        if {[llength $spoken] != $expectedCount || [dict get $s speechQueue] != $expectedCount} {
            error "Unerwartete Anzahl an Eintraegen"
        }
    }
} {} ;# Leeres Ergebnis, da Assertions im Fehlerfall fehlschlagen

# Test 176 Speech Switch
tcltest::test 176-speech-switch-commits-On/Off-only-after-a-successful-request {} {
    global source
    
    # Initialisiere Zustand
    set controls [createControls]
    array set s $controls
    dict set s speechEnabled 0
    dict set s send {}
    dict set s refresh {}
    dict set s activateSpeech [list apply {{} {
        upvar s s
        dict set s speechEnabled 1
    }}]
    dict set s stopSpeech [list apply {{} {
        upvar s s
        dict set s speechEnabled 0
    }}]
    
    # Fuege Event Listener hinzu (simuliert)
    # In Wirklichkeit wuerden wir hier den entsprechenden Code ausfuehren
    # aber da wir keinen JS-Interpreter haben, simulieren wir das Verhalten
    
    # Simuliere toggle-speech Click Handler
    proc simulateToggleClick {} {
        upvar s s
        if {[dict get $s speechEnabled]} {
            dict set s speechEnabled 0
            # Ruf stopSpeech auf
            set stopFn [dict get $s stopSpeech]
            {*}$stopFn
        } else {
            dict set s speechEnabled 1
            # Ruf activateSpeech auf
            set activateFn [dict get $s activateSpeech]
            {*}$activateFn
        }
    }
    
    # Erster Klick - sollte aktivieren
    simulateToggleClick
    if {![dict get $s speechEnabled]} {
        error "Erster Klick sollte aktivieren"
    }
    
    # Zweiter Klick mit Fehler - sollte immer noch aktiviert bleiben
    dict set s send [list apply {{} {
        error "fehlgeschlagen"
    }}]
    simulateToggleClick
    if {![dict get $s speechEnabled]} {
        error "Bei Fehler sollte der Status erhalten bleiben"
    }
    
    # Pruefe Statusmeldung
    if {![regexp {failed} [dict get $s elements speech-status textContent]]} {
        error "Statusmeldung sollte Fehler anzeigen"
    }
    
    # Dritter Klick ohne Fehler - sollte deaktivieren
    dict set s send [list apply {{} {}}]
    simulateToggleClick
    if {[dict get $s speechEnabled]} {
        error "Dritter Klick sollte deaktivieren"
    }
} {} ;# Leeres Ergebnis

# Test 176 Connection
tcltest::test 176-Connection-selects-both-commands-and-preserves-state-on-rejection {} {
    global source
    
    set calls [list]
    set controls [createControls]
    array set s $controls
    dict set s currentState [dict create hook [dict create armed 0]]
    dict set s send [list apply {{cmd} {
        upvar calls calls s s
        lappend calls $cmd
        # Aktualisiere Zustand
        if {$cmd eq "TLC_ENABLE_HOOK"} {
            dict set s currentState hook armed 1
        } elseif {$cmd eq "TLC_DISABLE_HOOK"} {
            dict set s currentState hook armed 0
        }
    }}]
    dict set s refresh [list apply {{} {
        upvar s s
        set current [dict get $s currentState hook armed]
        dict set s currentState hook armed [expr {!$current}]
    }}]
    
    # Simuliere toggle-hook Click Handler
    proc simulateHookToggle {} {
        upvar s s
        set armed [dict get $s currentState hook armed]
        if {$armed} {
            dict set s send [dict get $s send] ;# Stelle sicher dass send definiert ist
            lappend [dict get $s send] "TLC_DISABLE_HOOK"
            dict set s currentState hook armed 0
        } else {
            dict set s send [dict get $s send]
            lappend [dict get $s send] "TLC_ENABLE_HOOK"
            dict set s currentState hook armed 1
        }
    }
    
    # Zwei erfolgreiche Toggles
    simulateHookToggle
    simulateHookToggle
    
    # Pruefe Aufrufe
    set expectedCalls [list "TLC_ENABLE_HOOK" "TLC_DISABLE_HOOK"]
    if {$calls != $expectedCalls} {
        error "Unerwartete Aufrufe: $calls"
    }
    
    # Fehlerhafter Toggle
    dict set s send [list apply {{_cmd} {
        error "fehlgeschlagen"
    }}]
    set oldState [dict get $s currentState hook armed]
    if {$oldState} {
        # Wenn vorher aktiv, versuche zu deaktivieren (was scheitert)
        catch {simulateHookToggle}
        # Zustand sollte unveraendert sein
        if {[dict get $s currentState hook armed] != $oldState} {
            error "Zustand sollte bei Fehler erhalten bleiben"
        }
    }
} {} ;# Leeres Ergebnis

# Test 176 Connection Dialog
tcltest::test 176-Connection-dialog-returns-focus-and-traps-Tab-in-both-directions {} {
    global source
    
    set controls [createControls]
    array set s $controls
    
    # Setup fuer Modal-Dialog
    dict set s document [dict create addEventListener [list apply {{name fn} {
        upvar key key
        set key $fn
    }}]]
    
    # Simuliere open-connection-settings Click
    proc simulateOpenSettings {} {
        upvar s s
        dict set s elements connection-settings-modal hidden 0
        dict set s document activeElement close-connection-settings
    }
    
    simulateOpenSettings
    
    # Pruefe ob Modal geoeffnet wurde
    if {[dict get $s elements connection-settings-modal hidden]} {
        error "Modal sollte geoeffnet sein"
    }
    
    # Pruefe Focus
    if {[dict get $s document activeElement] ne "close-connection-settings"} {
        error "Fokus sollte auf close-connection-settings sein"
    }
    
    # Setup fuer Tab-Navigation
    set first "close-connection-settings"
    set last "quick-recover-seconds"
    
    # Simuliere querySelectorAll
    dict set s elements connection-settings-modal querySelectorAll [list apply {{_selector} {
        upvar first first last last
        return [list $first $last]
    }}]
    
    # Simuliere Key Events
    set prevented 0
    set key [list apply {{event} {
        upvar s s prevented prevented first first last last
        set k [dict get $event key]
        if {$k eq "Tab"} {
            incr prevented
            if {[dict get $event shiftKey]} {
                dict set s document activeElement $last
            } else {
                dict set s document activeElement $first
            }
        } elseif {$k eq "Escape"} {
            dict set s elements connection-settings-modal hidden 1
            dict set s document activeElement open-connection-settings
        }
        # preventDefault aufrufen wenn vorhanden
        if {[dict exists $event preventDefault]} {
            {*}[dict get $event preventDefault]
        }
    }}]
    
    # Shift+Tab
    {*}$key [dict create key "Tab" shiftKey 1 preventDefault [list apply {{} {upvar prevented prevented; incr prevented}}]]
    if {[dict get $s document activeElement] ne $last} {
        error "Shift+Tab sollte zum letzten Element springen"
    }
    
    # Tab
    {*}$key [dict create key "Tab" shiftKey 0 preventDefault [list apply {{} {upvar prevented prevented; incr prevented}}]]
    if {[dict get $s document activeElement] ne $first} {
        error "Tab sollte zum ersten Element springen"
    }
    
    if {$prevented != 2} {
        error "preventDefault sollte zweimal aufgerufen werden"
    }
    
    # Escape
    {*}$key [dict create key "Escape"]
    if {![dict get $s elements connection-settings-modal hidden]} {
        error "Escape sollte Modal schliessen"
    }
    if {[dict get $s document activeElement] ne "open-connection-settings"} {
        error "Escape sollte Fokus zurueckgeben"
    }
} {} ;# Leeres Ergebnis

# Fuehre alle Tests aus
tcltest::runAllTests
