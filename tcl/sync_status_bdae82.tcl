#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "540f90edb23874f42d82e6e3275ce3cd9c35f4f8918bdba1a097060c2497024a", "source_sha256": "bdae82d3ec0fc4e8614fc802f7059942e7aba36bab0cd06bdf01f8376c3c863c", "target_language": "tcl"}
# sync_status.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_status.py
# auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_status.py
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# Sync Status - Zeigt Status aller Skills

package require Tcl 8.6
package require fileutil
package require json

# Import sync functions
lappend auto_path /home/openclaw/.openclaw/workspace/scripts
source /home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.tcl

set CLAWHUB_DIR "/home/openclaw/.openclaw/workspace/skills"
set GIT_DIR "/home/openclaw/.openclaw/workspace/git/skills"
set STATE_FILE "/home/openclaw/.openclaw/workspace/db/sync_state.json"

proc check_skill_status {skill_name} {
    global CLAWHUB_DIR GIT_DIR
    
    set clawhub_path [file join $CLAWHUB_DIR $skill_name]
    set git_path [file join $GIT_DIR $skill_name]
    
    set status [list \
        name $skill_name \
        in_clawhub [file exists $clawhub_path] \
        in_git [file exists $git_path] \
        has_git_repo [expr {[file exists $git_path] && [file exists [file join $git_path .git]]}] \
        status "unknown" \
        last_modified [list] \
    ]
    
    # Status bestimmen
    set in_clawhub [dict get $status in_clawhub]
    set in_git [dict get $status in_git]
    
    if {$in_clawhub && !$in_git} {
        dict set status status "only_clawhub"
    } elseif {$in_git && !$in_clawhub} {
        dict set status status "only_git"
    } elseif {$in_clawhub && $in_git} {
        # Timestamps vergleichen
        catch {
            set clawhub_mtime 0
            set git_mtime 0
            
            # ClawHub timestamps
            set clawhub_files [glob -nocomplain -directory $clawhub_path -type f -r *]
            foreach f $clawhub_files {
                if {[file isfile $f]} {
                    set mtime [file mtime $f]
                    if {$mtime > $clawhub_mtime} {
                        set clawhub_mtime $mtime
                    }
                }
            }
            
            # Git timestamps (excluding .git directory)
            set git_files [glob -nocomplain -directory $git_path -type f -r *]
            foreach f $git_files {
                if {[file isfile $f] && [string first ".git" $f] == -1} {
                    set mtime [file mtime $f]
                    if {$mtime > $git_mtime} {
                        set git_mtime $mtime
                    }
                }
            }
            
            # Format timestamps
            set clawhub_fmt [clock format $clawhub_mtime -format "%Y-%m-%d %H:%M:%S"]
            set git_fmt [clock format $git_mtime -format "%Y-%m-%d %H:%M:%S"]
            
            dict set status last_modified clawhub $clawhub_fmt
            dict set status last_modified git $git_fmt
            
            set diff [expr {abs($clawhub_mtime - $git_mtime)}]
            if {$diff < 60} {
                dict set status status "synced"
            } elseif {$clawhub_mtime > $git_mtime} {
                dict set status status "clawhub_newer"
            } else {
                dict set status status "git_newer"
            }
        } err {
            dict set status status "error"
        }
    }
    
    return $status
}

proc main {} {
    global STATE_FILE
    
    puts [string repeat "=" 80]
    puts "ClawHub ↔ Git Sync Status"
    puts [string repeat "=" 80]
    puts "Zeitpunkt: [clock format [clock seconds] -format "%Y-%m-%d %H:%M:%S"]"
    puts ""
    
    # Alle Skills finden
    set all_skills [list]
    
    if {[file isdirectory $::CLAWHUB_DIR]} {
        foreach d [glob -nocomplain -directory $::CLAWHUB_DIR -type d *] {
            set name [file tail $d]
            if {[string index $name 0] ne "."} {
                lappend all_skills $name
            }
        }
    }
    
    if {[file isdirectory $::GIT_DIR]} {
        foreach d [glob -nocomplain -directory $::GIT_DIR -type d *] {
            set name [file tail $d]
            if {[string index $name 0] ne "."} {
                if {[lsearch -exact $all_skills $name] == -1} {
                    lappend all_skills $name
                }
            }
        }
    }
    
    # Sortieren
    set all_skills [lsort -unique $all_skills]
    
    # Status-Kategorien
    set categories {
        synced {}
        clawhub_newer {}
        git_newer {}
        only_clawhub {}
        only_git {}
        error {}
    }
    
    # Status für jeden Skill prüfen
    foreach skill $all_skills {
        set status [check_skill_status $skill]
        set cat [dict get $status status]
        lappend categories($cat) $status
    }
    
    # Ausgabe
    puts "📊 Gesamt: [llength $all_skills] Skills\n"
    
    # Synchronisiert
    if {[llength $categories(synced)] > 0} {
        puts "✅ Synchronisiert ([llength $categories(synced)])"
        foreach s $categories(synced) {
            puts "   - [dict get $s name]"
        }
        puts ""
    }
    
    # ClawHub neuer
    if {[llength $categories(clawhub_newer)] > 0} {
        puts "🔄 ClawHub neuer ([llength $categories(clawhub_newer)])"
        foreach s $categories(clawhub_newer) {
            set cm [dict get $s last_modified clawhub]
            puts "   - [dict get $s name] (ClawHub: $cm)"
        }
        puts ""
    }
    
    # Git neuer
    if {[llength $categories(git_newer)] > 0} {
        puts "🔄 Git neuer ([llength $categories(git_newer)])"
        foreach s $categories(git_newer) {
            set gm [dict get $s last_modified git]
            puts "   - [dict get $s name] (Git: $gm)"
        }
        puts ""
    }
    
    # Nur in ClawHub
    if {[llength $categories(only_clawhub)] > 0} {
        puts "📦 Nur in ClawHub ([llength $categories(only_clawhub)])"
        foreach s $categories(only_clawhub) {
            puts "   - [dict get $s name]"
        }
        puts ""
    }
    
    # Nur in Git
    if {[llength $categories(only_git)] > 0} {
        puts "📁 Nur in Git ([llength $categories(only_git)])"
        foreach s $categories(only_git) {
            puts "   - [dict get $s name]"
        }
        puts ""
    }
    
    # Fehler
    if {[llength $categories(error)] > 0} {
        puts "❌ Fehler ([llength $categories(error)])"
        foreach s $categories(error) {
            puts "   - [dict get $s name]"
        }
        puts ""
    }
    
    # State-File Info
    if {[file exists $::STATE_FILE]} {
        set state [json::json2dict [fileutil::cat $::STATE_FILE]]
        set last_sync [dict get $state last_sync {}]
        set last_runs [lsort -dictionary [dict keys $last_sync]]
        if {[llength $last_runs] > 0} {
            puts "📅 Letzter automatischer Sync: [lindex $last_runs end]"
        }
    }
    
    puts [string repeat "=" 80]
}

main
