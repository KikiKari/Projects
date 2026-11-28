#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "f84831d919f90785c0099ceb27ab37cd0df4306976d05bc9fd03cd35f66f4bd1", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "tcl"}
# sync_agent.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Permanenter ClawHub ↔ Git Sync Agent
# Multi-Node fähig, stündliche Ausführung

package require json
package require fileutil

# Pfade definieren
set CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
set GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
set STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"

# Globale Variablen für reservierte Namen und Logs
set RESERVED_SKILL_NAMES [list]
set LOG_ENTRIES [list]

# Lade externe Funktionen
source "/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.tcl"

proc load_state {} {
    global STATE_FILE
    if {[file exists $STATE_FILE]} {
        set fd [open $STATE_FILE r]
        set data [read $fd]
        close $fd
        return [::json::json2dict $data]
    }
    return [dict create sync_history [list] pending [list]]
}

proc save_state {state} {
    global STATE_FILE
    # Stelle sicher, dass das Verzeichnis existiert
    set dir [file dirname $STATE_FILE]
    if {![file isdirectory $dir]} {
        file mkdir $dir
    }
    set fd [open $STATE_FILE w]
    puts $fd [::json::dict2json $state]
    close $fd
}

proc get_all_skills {} {
    global CLAWHUB_DIR GIT_DIR RESERVED_SKILL_NAMES
    set clawhub_skills [dict create]
    set git_skills [dict create]
    
    # Hole Skills aus ClawHub
    if {[file isdirectory $CLAWHUB_DIR]} {
        foreach item [glob -nocomplain -directory $CLAWHUB_DIR *] {
            if {[file isdirectory $item] && 
                ![string match .* [file tail $item]] && 
                [lsearch -exact $RESERVED_SKILL_NAMES [file tail $item]] == -1 &&
                [file exists [file join $item SKILL.md]]} {
                    dict set clawhub_skills [file tail $item] 1
            }
        }
    }
    
    # Hole Skills aus Git
    if {[file isdirectory $GIT_DIR]} {
        foreach item [glob -nocomplain -directory $GIT_DIR *] {
            if {[file isdirectory $item] && 
                ![string match .* [file tail $item]] && 
                [lsearch -exact $RESERVED_SKILL_NAMES [file tail $item]] == -1 &&
                [file exists [file join $item SKILL.md]]} {
                    dict set git_skills [file tail $item] 1
            }
        }
    }
    
    # Vereinige beide Mengen
    set all_skills [dict keys $clawhub_skills]
    foreach skill [dict keys $git_skills] {
        if {[lsearch -exact $all_skills $skill] == -1} {
            lappend all_skills $skill
        }
    }
    return $all_skills
}

proc init_git_repo {skill_path skill_name} {
    if {![file exists [file join $skill_path .git]]} {
        set oldpwd [pwd]
        cd $skill_path
        exec git init
        exec git add .
        exec git commit -m "Initial commit: $skill_name skill"
        log "Git initialized for $skill_name"
        cd $oldpwd
    }
}

proc sync_skill_bidirectional {skill_name} {
    global CLAWHUB_DIR GIT_DIR
    set clawhub_path [file join $CLAWHUB_DIR $skill_name]
    set git_path [file join $GIT_DIR $skill_name]
    
    # Fall 1: Nur in ClawHub → zu Git
    if {[file exists $clawhub_path] && ![file exists $git_path]} {
        log "NEW in ClawHub: $skill_name → syncing to Git"
        if {[sync_to_git $skill_name 0]} {
            init_git_repo $git_path $skill_name
            return "synced_to_git"
        }
    } elseif {[file exists $git_path] && ![file exists $clawhub_path]} {
        # Fall 2: Nur in Git → zu ClawHub
        log "NEW in Git: $skill_name → syncing to ClawHub"
        if {[sync_to_clawhub $skill_name 0]} {
            return "synced_to_clawhub"
        }
    } elseif {[file exists $clawhub_path] && [file exists $git_path]} {
        # Fall 3: In beiden vorhanden
        if {![validate_skill $clawhub_path]} {
            log "Validation failed for ClawHub skill: $skill_name" ERROR
            return "error"
        }
        if {![validate_skill $git_path]} {
            log "Validation failed for Git skill: $skill_name" ERROR
            return "error"
        }

        set clawhub_changes [preview_changes $clawhub_path $git_path]
        set git_changes [preview_changes $git_path $clawhub_path]

        if {![llength $clawhub_changes] && ![llength $git_changes]} {
            log "Content is identical for: $skill_name"
            return "no_change"
        }

        if {[llength $clawhub_changes] && ![llength $git_changes]} {
            log "Content difference detected for: $skill_name"
            log "UPDATE: $skill_name ClawHub content is newer or different → syncing to Git"
            if {[sync_to_git $skill_name 0]} {
                set oldpwd [pwd]
                cd $git_path
                exec git add .
                exec git commit -m "Sync from ClawHub content diff: [clock format [clock seconds] -format {%Y-%m-%d %H:%M}]"
                cd $oldpwd
                return "updated_git"
            }
            log "Failed to sync $skill_name to Git after content diff" ERROR
            return "error"
        }

        if {[llength $git_changes] && ![llength $clawhub_changes]} {
            log "Content difference detected for: $skill_name"
            log "UPDATE: $skill_name Git content is newer or different → syncing to ClawHub"
            if {[sync_to_clawhub $skill_name 0]} {
                return "updated_clawhub"
            }
            log "Failed to sync $skill_name to ClawHub after content diff" ERROR
            return "error"
        }

        log "Content difference detected for: $skill_name"
        if {[newest_mtime $clawhub_path] >= [newest_mtime $git_path]} {
            log "UPDATE: $skill_name ClawHub content is newer or different → syncing to Git"
            if {[sync_to_git $skill_name 0]} {
                set oldpwd [pwd]
                cd $git_path
                exec git add .
                exec git commit -m "Sync from ClawHub content diff: [clock format [clock seconds] -format {%Y-%m-%d %H:%M}]"
                cd $oldpwd
                return "updated_git"
            }
        } else {
            log "UPDATE: $skill_name Git content is newer or different → syncing to ClawHub"
            if {[sync_to_clawhub $skill_name 0]} {
                return "updated_clawhub"
            }
        }

        log "Failed to resolve content diff for $skill_name" ERROR
        return "error"
    }
    
    return "no_change"
}

proc get_hashes {skill_dir} {
    set hashes [dict create]
    foreach {file_path rel_path} [iter_sync_files $skill_dir] {
        dict set hashes $rel_path [get_file_hash $file_path]
    }
    return $hashes
}

proc preview_changes {source_dir target_dir} {
    set changes [list]
    foreach {src_file rel_path} [iter_sync_files $source_dir] {
        set tgt_file [file join $target_dir $rel_path]
        if {![file exists $tgt_file]} {
            lappend changes "ADD $rel_path"
        } else {
            if {[get_file_hash $src_file] ne [get_file_hash $tgt_file]} {
                lappend changes "UPDATE $rel_path"
            }
        }
    }
    return $changes
}

proc newest_mtime {skill_dir} {
    set mtimes [list]
    foreach {file_path rel_path} [iter_sync_files $skill_dir] {
        lappend mtimes [file mtime $file_path]
    }
    if {[llength $mtimes] > 0} {
        return [tcl::mathfunc::max {*}$mtimes]
    }
    return 0.0
}

proc main {} {
    global LOG_ENTRIES
    log "=== ClawHub ↔ Git Sync Agent gestartet ==="
    
    # Lade vorherigen Zustand
    set state [load_state]
    set all_skills [get_all_skills]
    log "Gefundene Skills: [llength $all_skills]"
    
    # Dry-Run Phase: nur Änderungen melden, keine tatsächlichen Modifikationen
    log "--- Dry-Run Phase Start ---
"
    foreach skill [lsort $all_skills] {
        # Führe Dry-Run-Sync in beide Richtungen durch, um potenzielle Änderungen zu erfassen
        sync_to_git $skill 1
        sync_to_clawhub $skill 1
    }
    log "--- Dry-Run Phase End ---
"
    
    array set results [list \
        synced_to_git [list] \
        synced_to_clawhub [list] \
        updated_git [list] \
        updated_clawhub [list] \
        no_change [list] \
        errors [list] \
    ]
    
    # Tatsächliche Sync-Phase
    foreach skill [lsort $all_skills] {
        if {[catch {sync_skill_bidirectional $skill} result]} {
            log "ERROR syncing $skill: $result" ERROR
            lappend results(errors) $skill
        } else {
            lappend results($result) $skill
        }
    }
    
    # Zusammenfassung
    log "
=== SYNC ZUSAMMENFASSUNG ==="
    log "Neu in Git: [llength $results(synced_to_git)] - $results(synced_to_git)"
    log "Neu in ClawHub: [llength $results(synced_to_clawhub)] - $results(synced_to_clawhub)"
    log "Git aktualisiert: [llength $results(updated_git)] - $results(updated_git)"
    log "ClawHub aktualisiert: [llength $results(updated_clawhub)] - $results(updated_clawhub)"
    log "Keine Änderung: [llength $results(no_change)]"
    log "Fehler: [llength $results(errors)] - $results(errors)"
    
    # Zustand speichern
    if {![dict exists $state sync_history]} {
        dict set state sync_history [list]
    }
    dict lappend state sync_history [dict create \
        timestamp [clock format [clock seconds] -format {%Y-%m-%dT%H:%M:%S}] \
        results [array get results]]
    # Nur letzte 100 Einträge behalten
    set history [dict get $state sync_history]
    if {[llength $history] > 100} {
        set history [lrange $history end-99 end]
    }
    dict set state sync_history $history
    save_state $state
    
    log "=== Sync Agent beendet ===
"
}

# Hauptprogramm starten
if {$::argv0 eq [info script]} {
    main
}
