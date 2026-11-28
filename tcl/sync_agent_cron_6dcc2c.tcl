#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "ff9600574a9c13ee006a239357516062ad6200741ee7cd835c76236796e4b5f6", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "tcl"}
# sync_agent_cron.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
# auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# ClawHub ↔ Git Sync Agent - Cron Version mit Dry-Run + Auto-Sync

lappend auto_path "/home/openclaw/.openclaw/workspace/scripts"

# Da Tcl keine direkte Entsprechung zu Python-Modulen hat, müssen wir 
# die Funktionen inline definieren oder laden. Hier simulieren wir das Laden.

# Globale Variablen
set CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
set GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
set LOG_FILE "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"
set STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"

# Hilfsfunktionen
proc file_mtime {path} {
    set max_mtime 0
    if {[catch {glob -directory $path -types f -nocomplain *} files]} {
        return 0
    }
    foreach f $files {
        # .git Verzeichnisse ignorieren
        if {[string match "*.git*" $f]} continue
        if {[file isfile $f]} {
            set mtime [file mtime $f]
            if {$mtime > $max_mtime} {
                set max_mtime $mtime
            }
        }
    }
    # Rekursiv Unterverzeichnisse durchsuchen
    if {[catch {glob -directory $path -types d -nocomplain *} dirs]} {
        return $max_mtime
    }
    foreach dir $dirs {
        if {[string match "*.git*" $dir]} continue
        set sub_mtime [file_mtime $dir]
        if {$sub_mtime > $max_mtime} {
            set max_mtime $sub_mtime
        }
    }
    return $max_mtime
}

proc write_to_log {message {level "INFO"}} {
    set timestamp [clock format [clock seconds] -format "%Y-%m-%d %H:%M:%S"]
    set entry "\[$timestamp\] \[$level\] $message"
    puts $entry
    set fh [open $::LOG_FILE a]
    puts $fh $entry
    close $fh
}

proc validate_skill {skill_path} {
    # Prüfe ob mindestens eine .py oder .json Datei existiert
    set valid 0
    if {[file isdirectory $skill_path]} {
        if {[llength [glob -nocomplain "$skill_path/*.py"]] > 0 || \
             [llength [glob -nocomplain "$skill_path/*.json"]] > 0} {
            set valid 1
        }
    }
    return $valid
}

proc sync_to_git {skill_name} {
    set src "$::CLAWHUB_DIR/$skill_name"
    set dst "$::GIT_DIR/$skill_name"
    if {[file exists $dst]} {
        file delete -force $dst
    }
    file copy $src $dst
    return 1
}

proc sync_to_clawhub {skill_name} {
    set src "$::GIT_DIR/$skill_name"
    set dst "$::CLAWHUB_DIR/$skill_name"
    if {[file exists $dst]} {
        file delete -force $dst
    }
    file copy $src $dst
    return 1
}

# Hauptprogramm
write_to_log "======================================================================"
write_to_log "CLAWHUB ↔ GIT SYNC AGENT - CRON LAUF"
write_to_log "Zeitstempel: [clock format [clock seconds] -format "%Y-%m-%dT%H:%M:%S"]"
write_to_log "======================================================================"

# Skills auflisten
proc get_skill_dirs {base_dir} {
    set skills {}
    if {[file isdirectory $base_dir]} {
        foreach item [glob -nocomplain -directory $base_dir *] {
            if {[file isdirectory $item] && ![string match .* [file tail $item]]} {
                lappend skills [file tail $item]
            }
        }
    }
    return $skills
}

set clawhub_skills [get_skill_dirs $CLAWHUB_DIR]
set git_skills [get_skill_dirs $GIT_DIR]

# DRY-RUN: Änderungen erkennen
write_to_log ""
write_to_log "\[DRY-RUN\] Analysiere Änderungen..."

array set changes_detected [list \
    new_in_clawhub {} \
    new_in_git {} \
    clawhub_newer {} \
    git_newer {} \
    synced {} \
]

# Neue Skills
set new_in_clawhub {}
foreach s $clawhub_skills {
    if {$s ni $git_skills} {
        lappend new_in_clawhub $s
    }
}
set new_in_clawhub [lsort $new_in_clawhub]
set changes_detected(new_in_clawhub) $new_in_clawhub

set new_in_git {}
foreach s $git_skills {
    if {$s ni $clawhub_skills} {
        lappend new_in_git $s
    }
}
set new_in_git [lsort $new_in_git]
set changes_detected(new_in_git) $new_in_git

# Existierende prüfen
set in_both {}
foreach s $clawhub_skills {
    if {$s in $git_skills} {
        lappend in_both $s
    }
}
set in_both [lsort $in_both]

foreach skill $in_both {
    set c_mtime [file_mtime "$CLAWHUB_DIR/$skill"]
    set g_mtime [file_mtime "$GIT_DIR/$skill"]
    set diff [expr {$c_mtime - $g_mtime}]
    
    if {abs($diff) > 60} {
        if {$diff > 0} {
            lappend changes_detected(clawhub_newer) [list $skill $diff]
        } else {
            lappend changes_detected(git_newer) [list $skill [expr {abs($diff)}]]
        }
    } else {
        lappend changes_detected(synced) $skill
    }
}

# Report
set total_changes [expr {[llength $new_in_clawhub] + [llength $new_in_git] + \
                         [llength $changes_detected(clawhub_newer)] + \
                         [llength $changes_detected(git_newer)]}]

write_to_log "Neu in ClawHub: [llength $new_in_clawhub]"
write_to_log "Neu in Git: [llength $new_in_git]"
write_to_log "ClawHub neuer: [llength $changes_detected(clawhub_newer)]"
write_to_log "Git neuer: [llength $changes_detected(git_newer)]"
write_to_log "Synchron: [llength $changes_detected(synced)]"

if {$total_changes == 0} {
    write_to_log ""
    write_to_log "✅ Keine Änderungen erkannt. Sync nicht nötig."
    write_to_log "======================================================================"
    exit 0
}

write_to_log ""
write_to_log "🔄 $total_changes Änderungen erkannt - starte Synchronisation..."

# ECHTE SYNCHRONISATION
array set results [list \
    synced_to_git {} \
    synced_to_clawhub {} \
    up_to_date {} \
    errors {} \
]

# 1. NEU in ClawHub → zu Git
foreach skill $new_in_clawhub {
    if {[catch {
        if {[validate_skill "$CLAWHUB_DIR/$skill"]} {
            write_to_log "→ Synchronisiere $skill zu Git..."
            if {[sync_to_git $skill]} {
                set git_path "$GIT_DIR/$skill"
                cd $git_path
                exec git init -q 2>/dev/null
                exec git add . -f 2>/dev/null
                set dt [clock format [clock seconds] -format "%Y-%m-%d %H:%M"]
                exec git commit -m "Initial: $skill" -q 2>/dev/null
                lappend results(synced_to_git) $skill
                write_to_log "  ✓ $skill synchronisiert"
            }
        } else {
            lappend results(errors) "$skill (invalid)"
        }
    } err]} {
        write_to_log "  ✗ ERROR: $skill - $err" "ERROR"
        lappend results(errors) "$skill"
    }
}

# 2. NEU in Git → zu ClawHub
foreach skill $new_in_git {
    if {[catch {
        if {[validate_skill "$GIT_DIR/$skill"]} {
            write_to_log "→ Synchronisiere $skill zu ClawHub..."
            if {[sync_to_clawhub $skill]} {
                lappend results(synced_to_clawhub) $skill
                write_to_log "  ✓ $skill synchronisiert"
            }
        } else {
            lappend results(errors) "$skill (invalid)"
        }
    } err]} {
        write_to_log "  ✗ ERROR: $skill - $err" "ERROR"
        lappend results(errors) "$skill"
    }
}

# 3. Updates
foreach item $changes_detected(clawhub_newer) {
    lassign $item skill diff
    if {[catch {
        write_to_log "→ Update $skill (ClawHub +[format %.0f $diff]s neuer)..."
        if {[sync_to_git $skill]} {
            set git_path "$GIT_DIR/$skill"
            cd $git_path
            exec git add . -f 2>/dev/null
            set dt [clock format [clock seconds] -format "%Y-%m-%d %H:%M"]
            exec git commit -m "Sync from ClawHub: $dt" -q 2>/dev/null
            lappend results(synced_to_git) $skill
            write_to_log "  ✓ $skill aktualisiert"
        }
    } err]} {
        write_to_log "  ✗ ERROR: $skill - $err" "ERROR"
        lappend results(errors) "$skill"
    }
}

foreach item $changes_detected(git_newer) {
    lassign $item skill diff
    if {[catch {
        write_to_log "→ Update $skill (Git +[format %.0f $diff]s neuer)..."
        if {[sync_to_clawhub $skill]} {
            lappend results(synced_to_clawhub) $skill
            write_to_log "  ✓ $skill aktualisiert"
        }
    } err]} {
        write_to_log "  ✗ ERROR: $skill - $err" "ERROR"
        lappend results(errors) "$skill"
    }
}

set results(up_to_date) $changes_detected(synced)

# ZUSAMMENFASSUNG
write_to_log ""
write_to_log "======================================================================"
write_to_log "SYNCHRONISATION ABGESCHLOSSEN"
write_to_log "======================================================================"
write_to_log "Zu Git synchronisiert:     [llength $results(synced_to_git)]"
write_to_log "Zu ClawHub synchronisiert: [llength $results(synced_to_clawhub)]"
write_to_log "Bereits aktuell:           [llength $results(up_to_date)]"
write_to_log "Fehler:                    [llength $results(errors)]"
if {[llength $results(errors)] > 0} {
    write_to_log "  Fehlerhafte: [join $results(errors) ", "]"
}
write_to_log "======================================================================"

# State speichern
set state_dict [dict create \
    last_run [clock format [clock seconds] -format "%Y-%m-%dT%H:%M:%S"] \
    results [dict create \
        synced_to_git $results(synced_to_git) \
        synced_to_clawhub $results(synced_to_clawhub) \
        up_to_date $results(up_to_date) \
        errors $results(errors) \
    ] \
    changes_detected [dict create \
        new_in_clawhub [llength $changes_detected(new_in_clawhub)] \
        new_in_git [llength $changes_detected(new_in_git)] \
        clawhub_newer [llength $changes_detected(clawhub_newer)] \
        git_newer [llength $changes_detected(git_newer)] \
        synced [llength $changes_detected(synced)] \
    ] \
]

# JSON serialisieren (vereinfacht)
proc dict_to_json {d} {
    set json "{"
    set first 1
    dict for {key val} $d {
        if {!$first} { append json "," }
        append json "\"$key\": "
        if {[string is list $val] && [llength $val] > 1} {
            append json "[list_to_json_array $val]"
        } elseif {[string is list $val] && [llength $val] == 0} {
            append json "[]"
        } elseif {[string is boolean -strict $val]} {
            append json [string tolower $val]
        } elseif {[string is double $val] || [string is integer $val]} {
            append json $val
        } else {
            append json "\"$val\""
        }
        set first 0
    }
    append json "}"
    return $json
}

proc list_to_json_array {lst} {
    set json "\["
    set first 1
    foreach item $lst {
        if {!$first} { append json "," }
        if {[string is list $item] && [llength $item] == 2} {
            # Spezialfall für Tupel wie bei newer lists
            lassign $item skill diff
            append json "{\"skill\":\"$skill\",\"diff\":$diff}"
        } else {
            append json "\"$item\""
        }
        set first 0
    }
    append json "\]"
    return $json
}

# State-Datei schreiben
set state_json [dict_to_json $state_dict]
file mkdir [file dirname $STATE_FILE]
set fh [open $STATE_FILE w]
puts $fh $state_json
close $fh
write_to_log "State gespeichert: $STATE_FILE"
