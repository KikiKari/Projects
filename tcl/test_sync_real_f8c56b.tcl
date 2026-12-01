#!/usr/bin/tclsh
# abstraction-provenance: {"artifact_sha256": "38d2c227aae5f3e413c0576e690b21f69d02f864c0aec5c8aeed6e64775cea09", "source_sha256": "f8c56b5aecfa8cd091cc5fe50697c5613148d19f0d4e0eb311bf6d129c600018", "target_language": "tcl"}
# test_sync_real.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/test_sync_real.py
# auch in: OpenClaw@gateway2:scripts/test_sync_real.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Test echte Synchronisation

# Füge das Verzeichnis zum Suchpfad hinzu
lappend auto_path /home/openclaw/.openclaw/workspace/scripts

# Lade das benötigte Paket
package require sync_clawhub_git

# Test: db-maintainer ClawHub → Git (ECHT)
puts "=== TEST: db-maintainer sync (REAL) ==="
set skill "db-maintainer"
set result [sync_clawhub_git::sync_to_git $skill 0]

# Ausgabe des Ergebnisses
if {$result} {
    puts "Result: SUCCESS"
} else {
    puts "Result: FAILED"
}

# Prüfe Ergebnis
set target "/home/openclaw/.openclaw/workspace/git/skills/db-maintainer"
if {[file exists $target]} {
    puts "\n✅ Git-Repo erstellt: $target"
    
    # Durchlaufe rekursiv das Verzeichnis und zeige die Struktur
    proc walk_dir {path {level 0}} {
        set indent [string repeat " " [expr {$level * 2}]]
        puts "${indent}[file tail $path]/"
        
        set subindent [string repeat " " [expr {($level + 1) * 2}]]
        
        # Sortierte Liste der Dateien und Verzeichnisse
        set items [lsort [glob -nocomplain -directory $path *]]
        foreach item $items {
            if {[file isdirectory $item]} {
                walk_dir $item [expr {$level + 1}]
            } else {
                puts "${subindent}[file tail $item]"
            }
        }
    }
    
    walk_dir $target
}
