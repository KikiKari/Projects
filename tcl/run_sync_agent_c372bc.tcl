#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "7fe03d89ea8b347f550e973e9363b14dd0bc03c6ed8c0011c96ed4984f5bece7", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "tcl"}
# run_sync_agent.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

# Sandbox-Wrapper für sync_agent.py: mappt hartcodierte Host-Pfade auf /workspace.

# Füge Pfade zum Auto-load hinzu
lappend auto_path "/workspace/scripts"
lappend auto_path "/workspace/skills/clawhub-git-sync-agent/scripts"

# Lade sync_agent (muss als Tcl-Datei vorliegen)
source "/workspace/scripts/sync_agent.tcl"

# Setze globale Variablen für Pfade
set WS "/workspace"
set ::sync_agent::CLAWHUB_DIR "$WS/skills"
set ::sync_agent::GIT_DIR "$WS/git/skills"
set ::sync_agent::STATE_FILE "$WS/db/sync_state.json"

# Hauptprogramm aufrufen
if {![info exists ::sync_agent::main_called]} {
    set ::sync_agent::main_called 1
    ::sync_agent::main
}
