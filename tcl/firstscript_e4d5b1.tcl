#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "df8a96a35bdd52640a87bba14951fb2eab9ac06a24213bf734b9052cfc517dbd", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "tcl"}
# firstscript.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/firstscript.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

if {[llength $argv] < 1} {
    puts stderr "Usage: [file tail [info script]] <output.css>"
    exit 1
}
set outfile [lindex $argv 0]

set doc {}

proc addComment {text} {
    global doc
    lappend doc [list comment $text]
}

proc addRule {selector declarations} {
    global doc
    lappend doc [list rule $selector $declarations]
}

addComment {abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"}}
addComment {firstscript.html — portiert nach css}
addComment {Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html}
addComment {auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html}
addComment {Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py}

addRule {body} {
    {margin 0}
    {padding 0}
    {font-family sans-serif}
}

addRule {.header-wrapper} {
    {role banner}
}

addRule {.header} {
    {display flex}
    {justify-content space-between}
    {align-items center}
    {padding 10px}
}

addRule {.headertitle a} {
    {text-decoration none}
    {color inherit}
}

addRule {.rel} {
    {role navigation}
    {aria-label {related navigation}}
}

addRule {.content-wrapper} {
    {display flex}
}

addRule {.content} {
    {display flex}
}

addRule {.sidebar} {
    {width 250px}
    {padding 20px}
}

addRule {.sidebar h3} {
    {margin-top 1.5em}
}

addRule {.sidebar ul} {
    {list-style-type none}
    {padding-left 0}
}

addRule {.sidebar li} {
    {margin-bottom 5px}
}

addRule {.sidebar .toctree-l1 a} {
    {text-decoration none}
}

addRule {.sidebar .toctree-l1.current a} {
    {font-weight bold}
}

addRule {.sidebar .caption} {
    {role heading}
    {font-weight bold}
    {margin-top 20px}
}

addRule {.search} {
    {margin-top 10px}
}

addRule {.search input[type="text"]} {
    {width 100%}
    {box-sizing border-box}
}

addRule {.document} {
    {flex-grow 1}
    {padding 20px}
}

addRule {.documentwrapper} {
    {display flex}
}

addRule {.bodywrapper} {
    {flex-grow 1}
}

addRule {.body} {
    {role main}
}

addRule {.section} {
    {margin-bottom 30px}
}

addRule {.section h1} {
    {border-bottom {1px solid #ccc}}
    {padding-bottom 10px}
}

addRule {.highlight-default} {
    {background-color #f5f5f5}
    {padding 10px}
    {overflow-x auto}
}

addRule {.highlight pre} {
    {margin 0}
    {white-space pre}
}

addRule {.footer-wrapper} {
    {clear both}
}

addRule {.footer} {
    {display flex}
    {justify-content space-between}
    {align-items center}
    {padding 10px}
    {border-top {1px solid #ccc}}
}

addRule {.footer .left} {
    {flex 1}
}

addRule {.footer .right} {
    {flex 1}
    {text-align right}
}

addRule {.clearer} {
    {clear both}
}

proc render {doc} {
    set out ""
    foreach item $doc {
        set kind [lindex $item 0]
        if {$kind eq "comment"} {
            append out "/* [lindex $item 1] */\n"
        } elseif {$kind eq "rule"} {
            if {$out ne "" && [string range $out end-1 end] ne "\n\n"} {
                append out "\n"
            }
            set selector [lindex $item 1]
            set decls [lindex $item 2]
            append out "$selector {\n"
            foreach d $decls {
                append out "  [lindex $d 0]: [lindex $d 1];\n"
            }
            append out "}\n"
        }
    }
    return $out
}

set fh [open $outfile w]
fconfigure $fh -encoding utf-8
puts -nonewline $fh [render $doc]
close $fh
