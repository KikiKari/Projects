#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "2f16e1b83dcf19d7841bd1f522adeab6961f2a3a4a26d933bda6d2ddb112894d", "source_sha256": "8780fd3b730020944ddee0cfabb1d6dde324ba0be8de46b91510150d0b3f4e96", "target_language": "tcl"}
# sync_git_to_clawhub.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:scripts/sync_git_to_clawhub.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

# Sync die 4 Git-Repos zu ClawHub

# Log-Funktion
proc log {msg} {
    puts $msg
}

# Sync-Funktion: kopiert ein Repo von Git nach ClawHub
proc sync_to_clawhub {repo {dry_run 0}} {
    set src "/home/openclaw/.openclaw/workspace/git/$repo"
    set dst "/home/openclaw/.openclaw/workspace/clawhub/$repo"
    if {$dry_run} {
        log "Dry run: would sync $src to $dst"
        return
    }
    if {![file exists $src]} {
        error "Source $src does not exist"
    }
    if {[file exists $dst]} {
        file delete -force $dst
    }
    file mkdir [file dirname $dst]
    file copy -force $src $dst
}

# Die 4 Git-Repos die zu ClawHub müssen
set git_repos {
    abstractions-utils
    sub-agents-utils
    multi-nodes-utils
    Abstraktionen
}

# Check if in git/
set git_path "/home/openclaw/.openclaw/workspace/git"
foreach repo $git_repos {
    if {[file exists "$git_path/$repo"]} {
        log "Syncing $repo from Git to ClawHub..."
        # Rename für sync function
        if {$repo eq "Abstraktionen"} {
            continue  ;# Skip - ist kein Skill
        }
        sync_to_clawhub $repo 0
        log "✅ $repo synced to ClawHub"
    }
}
