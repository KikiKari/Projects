#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "43b4b1a3f176be220ffa9adfffb9fd9617292a304fe3d126fc814876d52c954a", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "tcl"}
# sync_agent.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Permanenter ClawHub ↔ Git Sync Agent
# Multi-Node fähig, stündliche Ausführung

package require json
package require fileutil

# Globale Konfiguration
set CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
set GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
set STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"
set BACKUP_ROOT "/home/openclaw/.openclaw/workspace/backups/sync_agent"

# Lade externe Funktionen
source "/home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.tcl"

proc load_state {} {
    # Lädt den Sync-State
    global STATE_FILE
    if {[file exists $STATE_FILE]} {
        set fd [open $STATE_FILE r]
        set data [read $fd]
        close $fd
        return [::json::json2dict $data]
    }
    return {"sync_history {} pending {}"}
}

proc save_state {state} {
    # Speichert den Sync-State
    global STATE_FILE
    file mkdir [file dirname $STATE_FILE]
    set fd [open $STATE_FILE w]
    puts $fd [::json::dict2json $state]
    close $fd
}

proc get_all_skills {} {
    # Findet nur valide Skill-Verzeichnisse in beiden Verzeichnissen.
    global CLAWHUB_DIR GIT_DIR
    
    set clawhub_skills {}
    foreach dir [glob -nocomplain -directory $CLAWHUB_DIR -type d *] {
        set dirname [file tail $dir]
        if {![string match {.*} $dirname] && ![string match {_*} $dirname] && [file exists "$dir/SKILL.md"]} {
            lappend clawhub_skills $dirname
        }
    }
    
    set git_skills {}
    foreach dir [glob -nocomplain -directory $GIT_DIR -type d *] {
        set dirname [file tail $dir]
        if {![string match {.*} $dirname] && ![string match {_*} $dirname] && [file exists "$dir/SKILL.md"]} {
            lappend git_skills $dirname
        }
    }
    
    # Vereinigung beider Listen
    set all_skills {}
    foreach skill $clawhub_skills {
        if {$skill ni $all_skills} {
            lappend all_skills $skill
        }
    }
    foreach skill $git_skills {
        if {$skill ni $all_skills} {
            lappend all_skills $skill
        }
    }
    return $all_skills
}

proc init_git_repo {skill_path skill_name} {
    # Initialisiert Git-Repo wenn nötig
    if {![file exists "$skill_path/.git"]} {
        set oldpwd [pwd]
        cd $skill_path
        exec git init
        exec git add .
        exec git commit -m "Initial commit: $skill_name skill"
        log "Git initialized for $skill_name"
        cd $oldpwd
    }
}

proc backup_skill_dir {skill_path skill_name} {
    # Creates a timestamped tar.gz backup of a skill directory.
    global BACKUP_ROOT
    if {![file exists $skill_path]} {
        return
    }
    set timestamp [clock format [clock seconds] -format "%Y%m%d%H%M%S"]
    set backup_dir "$BACKUP_ROOT/$timestamp"
    file mkdir $backup_dir
    set archive_name "${skill_name}_${timestamp}.tar.gz"
    set archive_path "$backup_dir/$archive_name"
    exec tar czf $archive_path -C $skill_path .
    log "Backup created for $skill_name at $archive_path"
}

proc get_hashes {skill_dir} {
    # Erzeugt ein Dictionary von Datei-Hashes für einen Skill-Ordner.
    set hashes {}
    foreach file [glob -nocomplain -directory $skill_dir -type f **] {
        # Ignoriere .git Verzeichnisse
        if {[string first ".git" $file] == -1} {
            set relpath [string range $file [string length $skill_dir]+1 end]
            dict set hashes $relpath [get_file_hash $file]
        }
    }
    return $hashes
}

proc sync_skill_bidirectional {skill_name {dry_run false}} {
    # Bidirektionale Synchronisation eines Skills
    global CLAWHUB_DIR GIT_DIR
    
    set clawhub_path "$CLAWHUB_DIR/$skill_name"
    set git_path "$GIT_DIR/$skill_name"
    
    # Fall 1: Nur in ClawHub → zu Git
    if {[file exists $clawhub_path] && ![file exists $git_path]} {
        log "NEW in ClawHub: $skill_name → syncing to Git"
        if {!$dry_run} {
            backup_skill_dir $clawhub_path "${skill_name}_clawhub"
        }
        if {[sync_to_git $skill_name $dry_run]} {
            if {!$dry_run} {
                init_git_repo $git_path $skill_name
            }
            return "synced_to_git"
        }
    } elseif {[file exists $git_path] && ![file exists $clawhub_path]} {
        # Fall 2: Nur in Git → zu ClawHub
        log "NEW in Git: $skill_name → syncing to ClawHub"
        if {!$dry_run} {
            backup_skill_dir $git_path "${skill_name}_git"
        }
        if {[sync_to_clawhub $skill_name $dry_run]} {
            return "synced_to_clawhub"
        }
    } elseif {[file exists $clawhub_path] && [file exists $git_path]} {
        # Fall 3: In beiden vorhanden → Vergleiche Timestamps
        
        # Stelle sicher, dass beide als gültige Skills validiert werden
        if {![validate_skill $clawhub_path]} {
            log "Validation failed for ClawHub skill: $skill_name" "ERROR"
            return "error"
        }
        if {![validate_skill $git_path]} {
            log "Validation failed for Git skill: $skill_name" "ERROR"
            return "error"
        }
        
        # Berechne Hashes für clawhub und git
        set clawhub_hashes [get_hashes $clawhub_path]
        set git_hashes [get_hashes $git_path]
        
        if {$clawhub_hashes ne $git_hashes} {
            log "Content difference detected for: $skill_name"
            
            # Einfache (aber oft ausreichende) Logik: Wenn clawhub neuer ist, lade hoch.
            # Eine detailliertere Strategie (z.B. welche Version von Git übernehmen)
            # könnte hier implementiert werden, falls nötig.
            # Für jetzt: Wenn sie sich unterscheiden, priorisieren wir ClawHub > Git
            # und aktualisieren Git.
            
            set clawhub_time [file mtime $clawhub_path]
            set git_time [file mtime $git_path]
            set direction [expr {$clawhub_time >= $git_time ? "to-git" : "to-clawhub"}]
            log "UPDATE: $skill_name → syncing $direction"
            if {!$dry_run} {
                backup_skill_dir $clawhub_path "${skill_name}_clawhub"
                backup_skill_dir $git_path "${skill_name}_git"
            }
            set sync_func [expr {$direction eq "to-git" ? "sync_to_git" : "sync_to_clawhub"}]
            if {[$sync_func $skill_name $dry_run]} {
                if {!$dry_run && $direction eq "to-git"} {
                    set oldpwd [pwd]
                    cd $git_path
                    exec git add .
                    exec git commit -m "Sync from ClawHub content diff: [clock format [clock seconds] -format {%Y-%m-%d %H:%M}]"
                    cd $oldpwd
                }
                return [expr {$direction eq "to-git" ? "updated_git" : "updated_clawhub"}]
            } else {
                log "Failed to sync $skill_name to Git after content diff" "ERROR"
                return "error"
            }
        } else {
            log "Content is identical for: $skill_name"
            return "no_change"
        }
    }
    return "no_change"
}

proc main {argv} {
    # Hauptfunktion des Sync-Agents
    set dry_run false
    if {[lsearch -exact $argv "--dry-run"] != -1} {
        set dry_run true
    }
    
    log "=== ClawHub ↔ Git Sync Agent gestartet ==="
    
    set state [load_state]
    set all_skills [get_all_skills]
    log "Gefundene Skills: [llength $all_skills]"
    
    array set results {
        synced_to_git {}
        synced_to_clawhub {}
        updated_git {}
        updated_clawhub {}
        no_change {}
        errors {}
    }
    
    foreach skill [lsort $all_skills] {
        if {[catch {sync_skill_bidirectional $skill $dry_run} error]} {
            log "ERROR syncing $skill: $error" "ERROR"
            lappend results(errors) $skill
        } else {
            set result [sync_skill_bidirectional $skill $dry_run]
            lappend results($result) $skill
        }
    }
    
    # Zusammenfassung
    log "\n=== SYNC ZUSAMMENFASSUNG ==="
    log "Neu in Git: [llength $results(synced_to_git)] - $results(synced_to_git)"
    log "Neu in ClawHub: [llength $results(synced_to_clawhub)] - $results(synced_to_clawhub)"
    log "Git aktualisiert: [llength $results(updated_git)] - $results(updated_git)"
    log "ClawHub aktualisiert: [llength $results(updated_clawhub)] - $results(updated_clawhub)"
    log "Keine Änderung: [llength $results(no_change)]"
    log "Fehler: [llength $results(errors)] - $results(errors)"
    
    # Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
    if {!$dry_run} {
        if {![dict exists $state sync_history]} {
            dict set state sync_history {}
        }
        dict lappend state sync_history [dict create \
            timestamp [clock format [clock seconds] -format "%Y-%m-%dT%H:%M:%S"] \
            results [array get results]]
        # Nur letzte 100 Einträge behalten
        set history [dict get $state sync_history]
        if {[llength $history] > 100} {
            set history [lrange $history end-99 end]
            dict set state sync_history $history
        }
        save_state $state
    }
    
    log "=== Sync Agent beendet ===\n"
}

# Starte das Programm
main $argv
