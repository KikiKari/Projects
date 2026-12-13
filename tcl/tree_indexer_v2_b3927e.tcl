#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "8d733966c06959ddbdccc9b0d8debd81414eb15a00ab0ea6f7c82be7de2b87cd", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "tcl"}
# tree_indexer_v2.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# Tree Indexer v2 - Erweitertes Tracking mit Metadaten
# Portiert von Python nach Tcl 8.6.
# Da Tcl 8.6 keine SQLite- und MD5-Bindings in den Bordmitteln enthaelt,
# werden Persistenz (tree.db) und MD5 mit Tcl-Bordmitteln implementiert.

# ---------------------------------------------------------------------------
# Konfiguration
# ---------------------------------------------------------------------------
set WORKSPACE /home/openclaw/.openclaw/workspace
set DB_DIR    $WORKSPACE/db

# ---------------------------------------------------------------------------
# MD5 (pure Tcl, RFC 1321) - fuer die eindeutige Datei-ID
# ---------------------------------------------------------------------------
namespace eval MD5 {
    variable K {}
    variable R {}
    if {[llength $K] == 0} {
        for {set i 1} {$i <= 64} {incr i} {
            lappend K [expr {wide(abs(sin(double($i))) * 4294967296.0)}]
        }
        foreach grp {{7 12 17 22} {5 9 14 20} {4 11 16 23} {6 10 15 21}} {
            for {set j 0} {$j < 4} {incr j} {
                foreach s $grp { lappend R $s }
            }
        }
    }
}

proc md5_hex {msg} {
    variable ::MD5::K
    variable ::MD5::R

    set msgLen [string length $msg]
    set bitLen [expr {wide($msgLen) * 8}]
    append msg "\x80"
    while {[string length $msg] % 64 != 56} {
        append msg "\x00"
    }
    append msg [binary format w $bitLen]

    set A 0x67452301
    set B 0xefcdab89
    set C 0x98badcfe
    set D 0x10325476
    set A0 $A
    set B0 $B
    set C0 $C
    set D0 $D

    set n 0
    set numBlocks [expr {[string length $msg] / 64}]
    for {set blk 0} {$blk < $numBlocks} {incr blk} {
        set block [string range $msg [expr {$blk * 64}] [expr {$blk * 64 + 63}]]
        binary scan $block i16 M

        set a $A0
        set b $B0
        set c $C0
        set d $D0

        set i 0
        foreach k $K r $R {
            if {$i < 16} {
                set F [expr {($b & $c) | ((~$b) & $d)}]
                set g [expr {$i & 0xF}]
            } elseif {$i < 32} {
                set F [expr {($d & $b) | ((~$d) & $c)}]
                set g [expr {($i * 5 + 1) & 0xF}]
            } elseif {$i < 48} {
                set F [expr {$b ^ $c ^ $d}]
                set g [expr {($i * 3 + 5) & 0xF}]
            } else {
                set F [expr {$c ^ ($b | (~$d & 0xFFFFFFFF))}]
                set g [expr {($i * 7) & 0xF}]
            }
            set F [expr {($F + $a + $k + [lindex $M $g]) & 0xFFFFFFFF}]
            set a $d
            set d $c
            set c $b
            set F [expr {(($F << $r) | ($F >> (32 - $r))) & 0xFFFFFFFF}]
            set b [expr {($b + $F) & 0xFFFFFFFF}]
            incr i
        }

        set A0 [expr {($A0 + $a) & 0xFFFFFFFF}]
        set B0 [expr {($B0 + $b) & 0xFFFFFFFF}]
        set C0 [expr {($C0 + $c) & 0xFFFFFFFF}]
        set D0 [expr {($D0 + $d) & 0xFFFFFFFF}]
    }

    set bin [binary format iiii $A0 $B0 $C0 $D0]
    return [binary encode hex $bin]
}

# ---------------------------------------------------------------------------
# Kleine JSON-Ausgabe (Bordmittel, da Tcl 8.6 kein JSON-Paket mitbringt)
#
