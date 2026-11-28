#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "ed005fb43debc6dffc59d2d3530df70ac97c7b93eec553acec3f48ed0aad0602", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "tcl"}
# sync_clawhub_git.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Bidirektionale ClawHub ↔ Git Synchronisation

# Konfiguration
set CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
set GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
set BACKUP_DIR "/home/openclaw/.openclaw/workspace/backups/sync"
set LOG_FILE "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"

# Erstelle Verzeichnisse
file mkdir $GIT_DIR
file mkdir $BACKUP_DIR
file mkdir [file dirname $LOG_FILE]

# Logging
proc log {message {level "INFO"}} {
    set timestamp [clock format [clock seconds] -format "%Y-%m-%d %H:%M:%S"]
    set entry "\[$timestamp\] \[$level\] $message"
    puts $entry
    set f [open $::LOG_FILE a]
    puts $f $entry
    close $f
}

# Validierung
proc validate_skill {skill_dir} {
    # Prüft Skill-Struktur - SKILL.md required, scripts/ optional
    if {![file exists [file join $skill_dir SKILL.md]]} {
        log "Validation failed: [file tail $skill_dir] missing SKILL.md" "ERROR"
        return 0
    }
    return 1
}

# Backup
proc create_backup {source skill_name} {
    # Erstellt Backup eines Skills
    set timestamp [clock format [clock seconds] -format "%Y%m%d_%H%M%S"]
    set backup_path [file join $::BACKUP_DIR "${skill_name}_${timestamp}"]
    
    # Backup verzeichnis löschen falls es existiert
    if {[file exists $backup_path]} {
        if {[catch {file delete -force $backup_path} error]} {
            log "Failed to remove existing backup $backup_path: $error" "ERROR"
            return 0
        } else {
            log "Removed existing backup: $backup_path"
        }
    }
    
    if {[catch {file copy $source $backup_path} error]} {
        log "Backup failed: $error" "ERROR"
        return 0
    } else {
        log "Backup created: $backup_path"
        return 1
    }
}

# Hash-Vergleich
proc get_file_hash {file_path} {
    # SHA256-Hash einer Datei
    if {[catch {set f [open $file_path r]} error]} {
        log "Could not open file $file_path: $error" "ERROR"
        return ""
    }
    fconfigure $f -translation binary
    set data [read $f]
    close $f
    return [sha256 $data]
}

# Sync Richtung ClawHub → Git
proc sync_to_git {skill_name dry_run} {
    # Synchronisiert ClawHub Skill zu Git
    set source [file join $::CLAWHUB_DIR $skill_name]
    set target [file join $::GIT_DIR $skill_name]
    
    if {![validate_skill $source]} {
        return 0
    }
    
    # Backup vor Änderungen (nur wenn target existiert)
    if {!$dry_run && [file exists $target]} {
        if {![create_backup $target $skill_name]} {
            return 0
        }
    }
    
    # Änderungen erkennen
    set changes [list]
    foreach item [recursive_glob $source] {
        set rel_path [string range $item [string length $source]+1 end]
        set src_file $item
        set tgt_file [file join $target $rel_path]
        
        # Vergleich
        if {![file exists $tgt_file]} {
            lappend changes "ADD $rel_path"
        } elseif {[get_file_hash $src_file] ne [get_file_hash $tgt_file]} {
            lappend changes "UPDATE $rel_path"
        }
    }
    
    # Dry-Run Report
    if {$dry_run} {
        log "DRY-RUN: $skill_name - [llength $changes] changes"
        foreach change $changes {
            log "  $change"
        }
        return 1
    }
    
    # Echte Synchronisation
    log "SYNC: $skill_name - Applying [llength $changes] changes"
    if {[file exists $target]} {
        if {[catch {copy_tree_with_ignore $source $target .git} error]} {
            log "Copy failed: $error" "ERROR"
            return 0
        }
    } else {
        if {[catch {copy_tree_with_ignore $source $target .git} error]} {
            log "Copy failed: $error" "ERROR"
            return 0
        }
    }
    log "SYNC: $skill_name - Complete"
    return 1
}

# Sync Richtung Git → ClawHub
proc sync_to_clawhub {skill_name dry_run} {
    # Synchronisiert Git Skill zu ClawHub
    set source [file join $::GIT_DIR $skill_name]
    set target [file join $::CLAWHUB_DIR $skill_name]
    
    if {![validate_skill $source]} {
        return 0
    }
    
    # Backup vor Änderungen (nur wenn target existiert)
    if {!$dry_run && [file exists $target]} {
        if {![create_backup $target $skill_name]} {
            return 0
        }
    }

    # Änderungen erkennen (gleiche Logik wie oben)
    set changes [list]
    foreach item [recursive_glob $source] {
        set rel_path [string range $item [string length $source]+1 end]
        set src_file $item
        set tgt_file [file join $target $rel_path]

        if {![file exists $tgt_file]} {
            lappend changes "ADD $rel_path"
        } elseif {[get_file_hash $src_file] ne [get_file_hash $tgt_file]} {
            lappend changes "UPDATE $rel_path"
        }
    }

    # Dry-Run Report
    if {$dry_run} {
        log "DRY-RUN: $skill_name - [llength $changes] changes"
        foreach change $changes {
            log "  $change"
        }
        return 1
    }

    # Echte Synchronisation
    log "SYNC: $skill_name - Applying [llength $changes] changes"
    if {[file exists $target]} {
        if {[catch {copy_tree_with_ignore $source $target .git} error]} {
            log "Copy failed: $error" "ERROR"
            return 0
        }
    } else {
        if {[catch {copy_tree_with_ignore $source $target .git} error]} {
            log "Copy failed: $error" "ERROR"
            return 0
        }
    }
    log "SYNC: $skill_name - Complete"
    return 1
}

# Hilfsfunktionen für Tcl
proc recursive_glob {dir} {
    set result [list]
    if {[file isdirectory $dir]} {
        foreach item [glob -nocomplain -directory $dir *] {
            if {[file isdirectory $item]} {
                set subitems [recursive_glob $item]
                set result [concat $result $subitems]
            } else {
                lappend result $item
            }
        }
    }
    return $result
}

proc copy_tree_with_ignore {source target ignore_pattern} {
    # Kopiert Baumstruktur und ignoriert bestimmte Muster
    set items [recursive_glob $source]
    foreach item $items {
        set rel_path [string range $item [string length $source]+1 end]
        if {[string match "*$ignore_pattern*" $rel_path]} {
            continue
        }
        set dest_item [file join $target $rel_path]
        set dest_dir [file dirname $dest_item]
        if {![file exists $dest_dir]} {
            file mkdir $dest_dir
        }
        file copy -force $item $dest_item
    }
}

# Hauptfunktion
proc main {} {
    global argc argv
    
    # Argumente parsen
    set skill ""
    set direction ""
    set dry_run 0
    set force 0
    
    for {set i 0} {$i < $argc} {incr i} {
        set arg [lindex $argv $i]
        switch -- $arg {
            "--skill" {
                incr i
                set skill [lindex $argv $i]
            }
            "--direction" {
                incr i
                set direction [lindex $argv $i]
            }
            "--dry-run" {
                set dry_run 1
            }
            "--force" {
                set force 1
            }
            default {
                # Ignoriere unbekannte Argumente
            }
        }
    }
    
    if {$skill eq "" || $direction eq ""} {
        puts "Usage: $argv0 --skill <skill> --direction <to-git|to-clawhub> \[--dry-run\] \[--force\]"
        exit 1
    }
    
    log "Starting sync: $skill ($direction)"
    
    set success 0
    if {$direction eq "to-git"} {
        set success [sync_to_git $skill $dry_run]
    } else {
        set success [sync_to_clawhub $skill $dry_run]
    }
    
    if {!$success} {
        log "Sync failed" "ERROR"
        exit 1
    }
    
    log "Sync completed"
}

# Starte Hauptprogramm
main
