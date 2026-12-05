#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "eb9d8bbe8222a28723f57d9ffb6f47e0d9cefd3dfb9588f11ca789fcb8ad79b4", "source_sha256": "4051edeb8cf3a53e4fdc417f40a86a4e9f16f24bcbc4b7334babe6d8f7500c24", "target_language": "tcl"}
# index.html — portiert nach tcl
# Quelle: html, Projects@Telegram-Monitor:web/index.html
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# -----------------------------------------------------------------------------
# index.html von HTML nach Tcl 8.6 portiert.
#
# Das Programm baut das Dokument als Knotenbaum (Elemente, Text, Rohblöcke)
# auf und schreibt das Ergebnis in die Datei, die als erstes Argument
# uebergeben wird (Vorgabe: index.html).
#
# Aufruf:  tclsh index.tcl ?ausgabe.html?
# -----------------------------------------------------------------------------

package require Tcl 8.6

# --- Bausteine fuer den Dokumentbaum ----------------------------------------

# Leere Elemente, die ohne schliessendes Tag notiert werden.
proc isVoid {tag} {
    set void {meta link input br hr img source area base col embed track wbr}
    expr {[lsearch -exact $void $tag] >= 0}
}

# HTML-Escaping fuer Text und Attributwerte.
proc esc {s} {
    string map {& &amp; < &lt; > &gt; \" &quot;} $s
}

# Knoten-Konstruktoren.
proc txt {s} {list text $s }
proc raw {s} {list raw  $s }
proc el {tag attrs children} {list elem $tag $attrs $children}

# fuegt einem Element ein Kind (oder mehrere) an
proc add {elemVar args} {
    upvar 1 $elemVar e
    foreach c $args { lappend e [lindex $e 2 end] }
    return
}

# --- Einrueckung von Rohbloecken (CSS/JS) ------------------------------------

proc dedent {s} {
    set lines [split [string trim $s \n] \n]
    set min 100000
    foreach l $lines {
        if {[string trim $l] eq {}} continue
        regexp {^ *} $l pre
        set n [string length $pre]
        if {$n < $min} { set min $n }
    }
    set out {}
    foreach l $lines {
        append out [string range $l $min end] \n
    }
    return [string trimright $out \n]
}

# --- Rendering ---------------------------------------------------------------

proc renderAttrs {attrs} {
    set s {}
    dict for {k v} $attrs {
        if {$v eq {}} {
            append s " $k"
        } else {
            append s " $k=\"[esc $v]\""
        }
    }
    return $s
}

# Ein Element rendern; Tiefe steuert die Einrueckung (zwei Leerzeichen je Stufe).
proc renderElem {node depth} {
    lassign $node _tag _tag tag attrs children
    set pad [string repeat {  } $depth]
    set open "<$tag[renderAttrs $attrs]>"

    if {[isVoid $tag]} {
        return "$pad$open"
    }
    if {[llength $children] == 0} {
        return "$pad$open</$tag>"
    }

    # Nur Textkinder: in einer Zeile zusammenfassen.
    set allText 1
    foreach c $children {
        if {[lindex $c 0] ne {text}} { set allText 0 ; break }
    }
    if {$allText} {
        set s {}
        foreach c $children { append s [esc [lindex $c 1]] }
        return "$pad$open$s</$tag>"
    }

    # Genau ein Rohblock: Inhalt unverbatim (CSS bzw. JavaScript).
    if {[llength $children] == 1 && [lindex $children 0 0] eq {raw}} {
        set inner "$pad  "
        set out "$pad$open\n"
        foreach l [split [dedent [lindex $children 0 1]] \n] {
            append out "$inner$l\n"
        }
        append out "$pad</$tag>"
        return $out
    }

    set out "$pad$open\n"
    foreach c $children {
        append out "[renderNode $c [expr {$depth + 1}]]\n"
    }
    append out "$pad</$tag>"
    return $out
}

proc renderNode {node depth} {
    switch -- [lindex $node 0] {
        text { return [esc [lindex $node 1]] }
        raw  { return [lindex $node 1] }
        elem { return [renderElem $node $depth] }
        default {
            return -code error "unbekannter Knotentyp: [lindex $node 0]"
        }
    }
}
