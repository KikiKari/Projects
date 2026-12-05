#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "147b0dbbb79fc0986911fdb220c2e309f0a5eb941483f89400a755081d26eb74", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "tcl"}
# index.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/index.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Erzeugt index.css (Portierung des CSS-Dokuments nach Tcl 8.6).
# Aufruf: tclsh index.tcl <ausgabedatei.css>

# --- Datenmodell ---------------------------------------------------------
# Ein CSS-Dokument ist eine Liste von Knoten:
#   {comments {zeile1 zeile2 ...}}
#   {rule <selektoren> {{<eigenschaft> <wert>} ...}}
#   {atrule <name> <prelude> {<knoten> ...}}

proc cssComments {lines} {
    return [list comments $lines]
}

proc cssRule {selectors declarations} {
    return [list rule $selectors $declarations]
}

proc cssAtRule {name prelude body} {
    return [list atrule $name $prelude $body]
}

# --- Serialisierung ------------------------------------------------------

proc renderDeclarations {declarations indent} {
    set lines {}
    foreach declaration $declarations {
        lappend lines "$indent[lindex $declaration 0]: [lindex $declaration 1];"
    }
    return [join $lines "\n"]
}

proc renderNode {node indent} {
    switch -- [lindex $node 0] {
        comments {
            set lines {}
            foreach text [lindex $node 1] {
                lappend lines "$indent/* $text */"
            }
            return [join $lines "\n"]
        }
        rule {
            set selectors    [lindex $node 1]
            set declarations [lindex $node 2]
            set out "$indent$selectors {\n"
            append out [renderDeclarations $declarations "$indent  "]
            append out "\n$indent}"
            return $out
        }
        atrule {
            set name    [lindex $node 1]
            set prelude [lindex $node 2]
            set body    [lindex $node 3]
            set inner {}
            foreach child $body {
                lappend inner [renderNode $child "$indent  "]
            }
            set out "$indent@$name $prelude {\n"
            append out [join $inner "\n\n"]
            append out "\n$indent}"
            return $out
        }
        default {
            error "Unbekannter Knoten: [lindex $node 0]"
        }
    }
}

proc renderDocument {nodes} {
    set parts {}
    foreach node $nodes {
        lappend parts [renderNode $node ""]
    }
    return [join $parts "\n\n"]
}

# --- Dokument ------------------------------------------------------------

set document [list \
    [cssComments {
        {abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"}}
        {index.html — portiert nach css}
        {Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html}
        {auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html}
        {Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py}
    }] \
    [cssComments {{Allgemeine Stilrichtlinien}}] \
    [cssRule body {
        {font-family {Arial, sans-serif}}
        {margin 0}
        {padding 0}
        {background-color #f8f8f8}
        {color #333}
    }] \
    [cssComments {{Header-Bereich}}] \
    [cssRule .header-wrapper {
        {background-color #333}
        {color white}
        {padding {10px 20px}}
        {box-shadow {0 2px 4px rgba(0,0,0,0.1)}}
    }] \
    [cssRule .header {
        {display flex}
        {justify-content space-between}
        {align-items center}
        {max-width 1200px}
        {margin {0 auto}}
    }] \
    [cssRule {.headertitle a} {
        {color white}
        {text-decoration none}
        {font-size 1.5em}
        {font-weight bold}
    }] \
    [cssRule {.rel a} {
        {color white}
        {text-decoration none}
        {padding {5px 10px}}
        {border {1px solid #555}}
        {border-radius 3px}
        {transition {background-color 0.3s}}
    }] \
    [cssRule {.rel a:hover} {
        {background-color #555}
    }] \
    [cssComments {{Hauptinhalt}}] \
    [cssRule .content-wrapper {
        {max-width 1200px}
        {margin {20px auto}}
        {padding {0 20px}}
        {display flex}
        {gap 20px}
    }] \
    [cssComments {{Sidebar}}] \
    [cssRule .sidebar {
        {width 250px}
        {background-color #fff}
        {padding 15px}
        {border-radius 5px}
        {box-shadow {0 1px 3px rgba(0,0,0,0.1)}}
        {height fit-content}
    }] \
    [cssRule {.sidebar h3} {
        {margin-top 0}
        {color #333}
        {border-bottom {1px solid #eee}}
        {padding-bottom 5px}
    }] \
    [cssRule {.sidebar ul} {
        {list-style-type none}
        {padding-left 0}
    }] \
    [cssRule {.sidebar li} {
        {margin {5px 0}}
    }] \
    [cssRule {.sidebar a} {
        {text-decoration none}
        {color #0066cc}
    }] \
    [cssRule {.sidebar a:hover} {
        {text-decoration underline}
    }] \
    [cssRule {.sidebar .caption} {
        {font-weight bold}
        {margin-top 20px}
    }] \
    [cssComments {{Dokumentenbereich}}] \
    [cssRule .document {
        {flex 1}
        {background-color #fff}
        {padding 20px}
        {border-radius 5px}
        {box-shadow {0 1px 3px rgba(0,0,0,0.1)}}
    }] \
    [cssRule {.document h1, .document h2, .document h3} {
        {color #333}
    }] \
    [cssRule {.document p} {
        {line-height 1.6}
    }] \
    [cssRule {.document ul} {
        {line-height 1.6}
    }] \
    [cssRule {.document a} {
        {color #0066cc}
        {text-decoration none}
    }] \
    [cssRule {.document a:hover} {
        {text-decoration underline}
    }] \
    [cssRule {.document .headerlink} {
        {visibility hidden}
        {font-size 0.8em}
        {margin-left 5px}
    }] \
    [cssRule ".document h1:hover .headerlink,\n.document h2:hover .headerlink,\n.document h3:hover .headerlink" {
        {visibility visible}
    }] \
    [cssComments {{Suchbereich in der Sidebar}}] \
    [cssRule {.sidebar .search} {
        {margin-top 20px}
    }] \
    [cssRule {.sidebar .search input[type="text"]} {
        {width 100%}
        {padding 8px}
        {margin-top 5px}
        {box-sizing border-box}
        {border {1px solid #ccc}}
        {border-radius 3px}
    }] \
    [cssRule {.sidebar .search input[type="submit"]} {
        {width 100%}
        {padding 8px}
        {margin-top 10px}
        {background-color #0066cc}
        {color white}
        {border none}
        {border-radius 3px}
        {cursor pointer}
    }] \
    [cssRule {.sidebar .search input[type="submit"]:hover} {
        {background-color #0052a3}
    }] \
    [cssComments {{Footer-Bereich}}] \
    [cssRule .footer-wrapper {
        {background-color #333}
        {color white}
        {padding {20px 0}}
        {margin-top 40px}
    }] \
    [cssRule .footer {
        {max-width 1200px}
        {margin {0 auto}}
        {padding {0 20px}}
        {display flex}
        {justify-content space-between}
        {align-items center}
    }] \
    [cssRule {.footer a} {
        {color white}
        {text-decoration none}
    }] \
    [cssRule {.footer a:hover} {
        {text-decoration underline}
    }] \
    [cssComments {{Responsive Design}}] \
    [cssAtRule media "(max-width: 768px)" [list \
        [cssRule .content-wrapper {
            {flex-direction column}
        }] \
        [cssRule .sidebar {
            {width 100%}
        }] \
        [cssRule .header {
            {flex-direction column}
            {text-align center}
        }] \
        [cssRule .rel {
            {margin-top 10px}
        }] \
    ]] \
]

# --- Ausgabe -------------------------------------------------------------

if {[llength $argv] < 1} {
    puts stderr "Aufruf: [file tail [info script]] <ausgabedatei.css>"
    exit 1
}

set outfile [lindex $argv 0]
set channel [open $outfile w]
fconfigure $channel -encoding utf-8 -translation lf
puts -nonewline $channel "[renderDocument $document]\n"
close $channel
