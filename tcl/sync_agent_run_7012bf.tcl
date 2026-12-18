#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "3b701dc0ca6dbc4c75e665b335f225045a02943e05767fcd82ac7aa1d24061f0", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "tcl"}
# sync_agent_run.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
# auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# ClawHub ↔ Git Sync Agent - Produktionslauf

package require Tcl 8.6
package require fileutil
package require json

# Hilfsfunktionen
proc log {msg {level "INFO"}} {
    if {$level eq "ERROR"} {
        puts stderr "[$level] $msg"
    } else {
        puts "[$level] $msg"
    }
}

proc file_mtime {path} {
    set maxTime 0
    if {[file isdirectory $path]} {
        catch {
            set files [glob -nocomplain -type f -directory $path **/*]
            foreach f $files {
                if {[string match *".git"* $f]} continue
                if {[file isfile $f]} {
                    set mtime [file mtime $f]
                    if {$mtime > $maxTime} {
                        set maxTime $mtime
                    }
                }
            }
        }
    }
    return $maxTime
}

proc validate_skill {skillPath} {
    # Einfache Validierung: skillPath muss ein Verzeichnis sein und mindestens eine Datei enthalten
    if {![file isdirectory $skillPath]} {
        return 0
    }
    set files [glob -nocomplain -type f -directory $skillPath **/*]
    if {[llength $files] == 0} {
        return 0
    }
    return 1
}

# Pfade definieren
set CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
set GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"

# Importiere externe Module (simuliert durch source)
set scriptDir "/home/openclaw/.openclaw/workspace/scripts"
if {[file exists $scriptDir/sync_clawhub_git.tcl]} {
    source $scriptDir/sync_clawhub_git.tcl
} else {
    log "Fehler: sync_clawhub_git.tcl nicht gefunden unter $scriptDir" "ERROR"
    exit 1
}

# Initialisierung
log [string repeat "=" 70]
log "CLAWHUB ↔ GIT SYNC AGENT - PRODUKTIONS-LAUF"
log "Zeitstempel: [clock format [clock seconds] -format {%Y-%m-%dT%H:%M:%S}]"
log [string repeat "=" 70]

# Verzeichnisse einlesen
set clawhub_skills {}
if {[file isdirectory $CLAWHUB_DIR]} {
    foreach d [glob -nocomplain -type d -directory $CLAWHUB_DIR *] {
        set name [file tail $d]
        if {[string match .* $name]} continue
        lappend clawhub_skills $name
    }
}
set git_skills {}
if {[file isdirectory $GIT_DIR]} {
    foreach d [glob -nocomplain -type d -directory $GIT_DIR *] {
        set name [file tail $d]
        if {[string match .* $name]} continue
        lappend git_skills $name
    }
}

# Ergebnis-Struktur initialisieren
array set results {
    synced_to_git {}
    synced_to_clawhub {}
    up_to_date {}
    errors {}
}

# Phase 1: ClawHub → Git
log ""
log "[PHASE 1] ClawHub → Git Synchronisation"
log [string repeat "-" 40]

set new_in_clawhub [lsort [lsearch -not -exact -all $clawhub_skills $git_skills]]
foreach skill $new_in_clawhub {
    set skillPath [file join $CLAWHUB_DIR $skill]
    if {[validate_skill $skillPath]} {
        log "→ Synchronisiere $skill zu Git..."
        if {[sync_to_git $skill 0]} {
            # Git init
            set git_path [file join $GIT_DIR $skill]
            if {[file isdirectory $git_path]} {
                cd $git_path
                exec -ignorestderr git init -q 2>@1
                exec -ignorestderr git add . -f 2>@1
                set dt [clock format [clock seconds] -format {%Y-%m-%d %H:%M}]
                exec -ignorestderr git commit -m "Initial: $skill" -q 2>@1
                lappend results(synced_to_git) $skill
                log "  ✓ $skill synchronisiert & Git initialisiert"
            } else {
                lappend results(errors) "$skill (git dir missing)"
            }
        } else {
            lappend results(errors) "$skill (sync failed)"
        }
    } else {
        lappend results(errors) "$skill (invalid)"
    }
}

# Phase 2: Prüfe existierende Skills auf Änderungen
log ""
log "[PHASE 2] Prüfe existierende Skills auf Änderungen"
log [string repeat "-" 40]

set in_both [lsort [lsearch -exact -all $clawhub_skills $git_skills]]
foreach skill $in_both {
    set c_mtime [file_mtime [file join $CLAWHUB_DIR $skill]]
    set g_mtime [file_mtime [file join $GIT_DIR $skill]]
    set diff [expr {$c_mtime - $g_mtime}]

    if {[expr {abs($diff)}] > 60} {
        if {$diff > 0} {
            log "→ $skill: ClawHub neuer (+[format %.0f $diff]s) → sync zu Git"
            if {[sync_to_git $skill 0]} {
                set git_path [file join $GIT_DIR $skill]
                cd $git_path
                exec -ignorestderr git add . -f 2>@1
                set dt [clock format [clock seconds] -format {%Y-%m-%d %H:%M}]
                exec -ignorestderr git commit -m "Sync from ClawHub: $dt" -q 2>@1
                lappend results(synced_to_git) $skill
            } else {
                lappend results(errors) "$skill (update failed)"
            }
        } else {
            log "→ $skill: Git neuer (+[format %.0f [expr {abs($diff)}]]s) → sync zu ClawHub"
            if {[sync_to_clawhub $skill 0]} {
                lappend results(synced_to_clawhub) $skill
            } else {
                lappend results(errors) "$skill (update failed)"
            }
        }
    } else {
        lappend results(up_to_date) $skill
    }
}

# Zusammenfassung
log ""
log [string repeat "=" 70]
log "SYNCHRONISATION ABGESCHLOSSEN"
log [string repeat "=" 70]
log "Zu Git synchronisiert:     [llength $results(synced_to_git)]"
if {[llength $results(synced_to_git)] > 0} {
    log "  [join $results(synced_to_git) {, }]"
}
log "Zu ClawHub synchronisiert: [llength $results(synced_to_clawhub)]"
if {[llength $results(synced_to_clawhub)] > 0} {
    log "  [join $results(synced_to_clawhub) {, }]"
}
log "Bereits aktuell:           [llength $results(up_to_date)]"
log "Fehler:                    [llength $results(errors)]"
if {[llength $results(errors)] > 0} {
    log "  [join $results(errors) {, }]"
}
log [string repeat "=" 70]

# State speichern
set STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"
set stateDir [file dirname $STATE_FILE]
file mkdir $stateDir

set state {
    last_run [clock format [clock seconds] -format {%Y-%m-%dT%H:%M:%S}]
    results {
        synced_to_git $results(synced_to_git)
        synced_to_clawhub $results(synced_to_clawhub)
        up_to_date $results(up_to_date)
        errors $results(errors)
    }
}

# JSON serialisieren
set jsonResults {}
dict set jsonResults synced_to_git $results(synced_to_git)
dict set jsonResults synced_to_clawhub $results(synced_to_clawhub)
dict set jsonResults up_to_date $results(up_to_date)
dict set jsonResults errors $results(errors)

set jsonState {}
dict set jsonState last_run [clock format [clock seconds] -format {%Y-%m-%dT%H:%M:%S}]
dict set jsonState results $jsonResults

set f [open $STATE_FILE w]
puts $f [json::json2dict [dict get [json::dict2json $jsonState]]]
close $f

log "State gespeichert: $STATE_FILE"
