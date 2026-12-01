#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "5c8b6969d495c74edae1658b6c4e1ee21d36c52539dd0e1ba7290e34a88fb9bb", "source_sha256": "daf78be577ece366a1908ac16ff31d6e57298b1256bb88185a5bc1cf5294a804", "target_language": "tcl"}
# test_sync.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/test_sync.py
# auch in: OpenClaw@gateway2:scripts/test_sync.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Test für Sync-Script

lappend auto_path /home/openclaw/.openclaw/workspace/scripts
source /home/openclaw/.openclaw/workspace/scripts/sync_clawhub_git.tcl

# Test: db-maintainer ClawHub → Git (DRY-RUN)
puts "=== TEST: db-maintainer sync (DRY-RUN) ==="
set skill "db-maintainer"
set result [sync_to_git $skill -dry_run true]
puts "Result: [expr {$result ? "SUCCESS" : "FAILED"}]"

puts "\n=== LOG-Inhalt ==="
set f [open "/home/openclaw/.openclaw/workspace/logs/sync.log" r]
set content [read $f]
close $f
puts $content
