#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "6545d08d6f68598a3826fdf84d4f27764a5f45c8d4d8845fda0eb8e06a046b67", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "tcl"}
# sync_git_to_clawhub.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

# Sync die aktiven Skill-Repositories zu ClawHub.

set script_dir /home/openclaw/.openclaw/workspace/scripts
if {[file isdirectory $script_dir]} {
    lappend auto_path $script_dir
}

# Versuche das Modul zu laden
if {[catch {package require sync_clawhub_git} err]} {
    set module_file [file join $script_dir sync_clawhub_git.tcl]
    if {[file exists $module_file]} {
        source $module_file
    } else {
        error "Cannot load sync_clawhub_git: $err"
    }
}

# Nur aktive Skill-Repositories synchronisieren.
set git_repos {
    sub-agents-utils
    multi-nodes-utils
}

# Check if in git/
set git_path /home/openclaw/.openclaw/workspace/git
foreach repo $git_repos {
    if {[file exists [file join $git_path $repo]]} {
        log "Syncing $repo from Git to ClawHub..."
        sync_to_clawhub $repo 0
        log "✅ $repo synced to ClawHub"
    }
}
