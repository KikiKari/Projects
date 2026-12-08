#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "bd431fec2dab4461eb253396d5c57de141b534a507dc0bfcbd19a872c46a7862", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "tcl"}
# 3d_f358b1.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/3d_f358b1.css
# Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"}
# 3d.html — portiert nach css
# Quelle: html, Projects@Telegram-Monitor:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

# --- Bausteine zur Erzeugung der CSS-Struktur -----------------------------

# Schreibt eine Folge von Eigenschaft/Wert-Paaren als Deklarationsblock.
proc css_deklarationen {dekls {einzug "  "}} {
    set text ""
    foreach {eigenschaft wert} $dekls {
        append text $einzug $eigenschaft ":" $wert ";\n"
    }
    return $text
}

# Erzeugt eine Regel: Selektor gefolgt von einem Deklarationsblock.
proc css_regel {selektor dekls {einzug ""}} {
    set rumpf [css_deklarationen $dekls "$einzug  "]
    return "$einzug$selektor\{\n$rumpf$einzug\}\n"
}

# Erzeugt eine @media-Regel, die bereits erzeugte Regeln umschliesst.
proc css_medien {abfrage inhalt {einzug ""}} {
    return "$einzug@media $abfrage\{\n$inhalt$einzug\}\n"
}

# --- Dokumentaufbau -------------------------------------------------------

set bloecke {}

# Farbvariablen fuer den hellen Modus
lappend bloecke [css_regel ":root" {
    --bg          #fbfaf7
    --panel       #fff
    --line        #e6e3dc
    --text        #16191d
    --muted       #5f6773
    --ac          #2481cc
    --buehne      #0e1420
    --buehne-line #1d2739
    color-scheme  light
}]

# Farbvariablen fuer den dunklen Modus
lappend bloecke [css_medien "(prefers-color-scheme: dark)" [css_regel ":root" {
    --bg         #0f1115
    --panel      #171a21
    --line       #262b36
    --text       #f2f4f8
    --muted      #9aa3b2
    color-scheme dark
}]]

lappend bloecke [css_regel "*" {
    box-sizing border-box
}]

lappend bloecke [css_regel "body" {
    margin    0
    background var(--bg)
    color      var(--text)
    font       15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif
}]

lappend bloecke [css_regel ".wrap" {
    max-width 1240px
    margin    0 auto
    padding   34px 22px 60px
}]

lappend bloecke [css_regel ".technik" {
    font-size      12px
    font-weight    700
    letter-spacing .1em
    text-transform uppercase
    color          var(--ac)
    margin         0 0 10px
}]

lappend bloecke [css_regel "h1" {
    font-size      clamp(30px,5vw,52px)
    line-height    1.05
    margin         0 0 14px
    letter-spacing -.03em
}]

lappend bloecke [css_regel ".lede" {
    font-size  16.5px
    color      var(--muted)
    max-width  62ch
    margin     0 0 26px
}]

lappend bloecke [css_regel ".raster" {
    display               grid
    grid-template-columns minmax(0,1fr) 288px
    gap                   18px
    align-items           start
}]

lappend bloecke [css_medien "(max-width:880px)" [css_regel ".raster" {
    grid-template-columns 1fr
} "  "]]

lappend bloecke [css_regel ".buehne" {
    position      relative
    background    var(--buehne)
    border-radius 14px
    overflow      hidden
    min-height    520px
    aspect-ratio  16/11
}]

lappend bloecke [css_regel ".buehne canvas" {
    display block
    width   100%
    height  100%
}]

lappend bloecke [css_regel ".knoepfe" {
    position absolute
    top      14px
    right    14px
    display  flex
    gap      8px
    z-index  2
}]

lappend bloecke [css_regel "button" {
    font          inherit
    font-size     14px
    font-weight   650
    padding       9px 14px
    border-radius 9px
    border        1px solid var(--line)
    background    var(--panel)
    color         var(--text)
    cursor        pointer
}]

lappend bloecke [css_regel "button:hover" {
    border-color var(--ac)
}]

lappend bloecke [css_regel {button[aria-pressed="true"]} {
    background   var(--ac)
    border-color var(--ac)
    color        #fff
}]

lappend bloecke [css_regel ".karte" {
    background    var(--panel)
    border        1px solid var(--line)
    border-radius 14px
    padding       20px
}]

lappend bloecke [css_regel ".karte h2" {
    font-size      11px
    font-weight    700
    letter-spacing .09em
    text-transform uppercase
    color          var(--muted)
    margin         0 0 12px
}]

lappend bloecke [css_regel ".karte h3" {
    font-size      23px
    margin         0 0 4px
    letter-spacing -.02em
}]

lappend bloecke [css_regel ".karte .sub" {
    color      var(--muted)
    margin     0 0 18px
    font-size  14.5px
}]

lappend bloecke [css_regel ".feld" {
    border-top 1px solid var(--line)
    padding    12px 0 0
    margin     0 0 12px
}]

lappend bloecke [css_regel ".feld dt" {
    font-size      11px
    font-weight    700
    letter-spacing .08em
    text-transform uppercase
    color          var(--muted)
    margin         0 0 3px
}]

lappend bloecke [css_regel ".feld dd" {
    margin      0
    font-weight 650
}]

lappend bloecke [css_regel ".blaettern" {
    display    flex
    gap        8px
    margin-top 16px
}]

lappend bloecke [css_regel ".blaettern button" {
    flex       1
    text-align center
    line-height 1.25
    padding    11px 8px
}]

lappend bloecke [css_regel ".legende" {
    display    flex
    gap        22px
    flex-wrap  wrap
    margin     16px 0 0
    font-size  13.5px
    color      var(--muted)
}]

lappend bloecke [css_regel ".legende span" {
    display     inline-flex
    align-items center
    gap         9px
}]

lappend bloecke [css_regel ".strich" {
    width            30px
    height           0
    border-top-width 3px
    border-top-style solid
    display          inline-block
}]

lappend bloecke [css_regel ".fuss" {
    margin     14px 0 0
    font-size  13px
    color      var(--muted)
    max-width  80ch
}]

lappend bloecke [css_regel ".fehler" {
    padding    40px
    text-align center
    color      var(--muted)
}]

lappend bloecke [css_regel "a" {
    color var(--ac)
}]

set dokument [join $bloecke "\n"]

# --- Ausgabe --------------------------------------------------------------

if {[llength $argv] < 1} {
    puts stderr "Aufruf: [file tail [info script]] <zieldatei.css>"
    exit 1
}

set ziel [lindex $argv 0]

if {[catch {
    set kanal [open $ziel w]
    fconfigure $kanal -encoding utf-8 -translation lf
    puts -nonewline $kanal $dokument
    close $kanal
} fehler]} {
    puts stderr "Fehler beim Schreiben von \"$ziel\": $fehler"
    exit 1
}

exit 0
