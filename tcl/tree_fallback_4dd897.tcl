#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "2034f90bfec337a2b6f43b4f9fa14b42c4b132422acf92d214134b06766d0c15", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "tcl"}
# tree_fallback.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# Fallback tree generator for when the `tree` binary is unavailable.
#
# Produces output similar to `tree -a -L <depth>` and writes it to
# important/openclaw-tree.txt with a timestamp header.

set WORKSPACE /workspace
set DEPTH 6
set SKIP [dict create \
    .git 1 \
    node_modules 1 \
    __pycache__ 1 \
    venv 1 \
    .cache 1 \
    .npm 1 \
    .local 1]
set OUT [file join $WORKSPACE important openclaw-tree.txt]

# Sortierung: Verzeichnisse zuerst, dann alphabetisch nach Name.
proc compare_entries {a b} {
    set a_dir [file isdirectory $a]
    set b_dir [file isdirectory $b]
    if {$a_dir != $b_dir} {
        return [expr {$b_dir - $a_dir}]
    }
    return [string compare [file tail $a] [file tail $b]]
}

proc walk {path {prefix ""} {depth 0}} {
    global DEPTH SKIP
    set lines {}
    if {$depth >= $DEPTH} {
        return $lines
    }
    # Verzeichnis einlesen; bei Fehlern (z. B. fehlende Rechte) leer zurueckgeben.
    if {[catch {glob -nocomplain -directory $path *} entries]} {
        return $lines
    }
    set filtered {}
    foreach entry $entries {
        set name [file tail $entry]
        if {$name eq "." || $name eq ".."} {
            continue
        }
        if {[dict exists $SKIP $name]} {
            continue
        }
        lappend filtered $entry
    }
    set sorted [lsort -command compare_entries $filtered]
    set n [llength $sorted]
    set i 0
    foreach entry $sorted {
        set name [file tail $entry]
        set last [expr {$i == $n - 1}]
        if {$last} {
            set connector "\u2514\u2500\u2500 "
            set extension "    "
        } else {
            set connector "\u251c\u2500\u2500 "
            set extension "\u2502   "
        }
        set suffix [expr {[file isdirectory $entry] ? "/" : ""}]
        lappend lines "$prefix$connector$name$suffix"
        if {[file isdirectory $entry] && [file type $entry] ne "link"} {
            lappend lines {*}[walk $entry "$prefix$extension" [expr {$depth + 1}]]
        }
        incr i
    }
    return $lines
}

proc main {} {
    global WORKSPACE DEPTH OUT
    set lines [list $WORKSPACE]
    lappend lines {*}[walk $WORKSPACE]
    set body "[join $lines "\n"]\n"
    set timestamp [clock format [clock seconds] -format {%Y-%m-%dT%H:%M:%S}]
    set header "# OpenClaw Workspace Tree\n"
    append header "# Generiert: $timestamp\n"
    append header "# Fallback (tree binary nicht verfuegbar), Tiefe $DEPTH\n"
    append header "# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n"
    file mkdir [file dirname $OUT]
    set fh [open $OUT w]
    fconfigure $fh -encoding utf-8
    puts -nonewline $fh $header$body
    close $fh
    puts "openclaw-tree.txt aktualisiert (Fallback): $OUT ([llength $lines] Eintraege)"
}

main
