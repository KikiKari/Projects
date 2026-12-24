#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "7a261b92aee3b0e064f300b188295faf9b0168e3ec9c9c6a7875580118fcbc54", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "tcl"}
# TikTok-Live-Viewer.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
# Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

proc render-rule {selector declarations level} {
    set indent [string repeat "  " $level]
    set output "${indent}${selector} {\n"
    foreach declaration $declarations {
        lassign $declaration property value
        append output "${indent}  ${property}: ${value};\n"
    }
    append output "${indent}}\n"
    return $output
}

proc render-node {node level} {
    set kind [lindex $node 0]
    set indent [string repeat "  " $level]
    set output ""

    switch -- $kind {
        rule {
            return [render-rule [lindex $node 1] [lindex $node 2] $level]
        }
        media {
            append output "${indent}[lindex $node 1] {\n"
            foreach child [lindex $node 2] {
                append output [render-node $child [expr {$level + 1}]]
            }
            append output "${indent}}\n"
        }
        keyframes {
            append output "${indent}@keyframes [lindex $node 1] {\n"
            foreach frame [lindex $node 2] {
                append output [render-rule [lindex $frame 0] [lindex $frame 1] [expr {$level + 1}]]
            }
            append output "${indent}}\n"
        }
        default {
            error "Unbekannter CSS-Knotentyp: $kind"
        }
    }

    return $output
}

if {$argc != 1} {
    puts stderr "Verwendung: [file tail $argv0] AUSGABEDATEI"
    exit 2
}

set stylesheet [list \
    [list rule :root [list \
        [list --bg "#0f1115"] \
        [list --card "#171a21"] \
        [list --line "#262b36"] \
        [list --text "#f2f4f8"] \
        [list --muted "#9aa3b2"] \
        [list --tt "#fe2c55"] \
        [list --ok "#22c55e"] \
        [list --warn "#f59e0b"] \
        [list color-scheme dark]]] \
    [list media "(prefers-color-scheme: light)" [list \
        [list rule :root [list \
            [list --bg "#f6f7f9"] \
            [list --card "#fff"] \
            [list --line "#e3e6ea"] \
            [list --text "#16191d"] \
            [list --muted "#6b7280"]]]]] \
    [list rule "*" [list \
        [list box-sizing border-box]]] \
    [list rule body [list \
        [list margin 0] \
        [list background {var(--bg)}] \
        [list color {var(--text)}] \
        [list font {15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif}]]] \
    [list rule .wrap [list \
        [list max-width 1180px] \
        [list margin {0 auto}] \
        [list padding 16px]]] \
    [list rule header [list \
        [list display flex] \
        [list gap 12px] \
        [list align-items center] \
        [list flex-wrap wrap] \
        [list margin-bottom 12px]]] \
    [list rule h1 [list \
        [list font-size 17px] \
        [list margin 0] \
        [list font-weight 650]]] \
    [list rule .badge [list \
        [list display inline-flex] \
        [list align-items center] \
        [list gap 6px] \
        [list font-size 11.5px] \
        [list font-weight 700] \
        [list padding {3px 10px}] \
        [list border-radius 99px] \
        [list background "#2a2f3a"] \
        [list color {var(--muted)}]]] \
    [list rule .badge.live [list \
        [list background {var(--tt)}] \
        [list color "#fff"]]] \
    [list rule {.badge .dot} [list \
        [list width 6px] \
        [list height 6px] \
        [list border-radius 50%] \
        [list background currentColor]]] \
    [list rule {.badge.live .dot} [list \
        [list animation {pulse 1.6s infinite}]]] \
    [list keyframes pulse [list \
        [list {0%, 100%} [list [list opacity 1]]] \
        [list 50% [list [list opacity .25]]]]] \
    [list rule {input, select, button} [list \
        [list font inherit] \
        [list border-radius 8px] \
        [list border {1px solid var(--line)}] \
        [list background {var(--card)}] \
        [list color {var(--text)}] \
        [list padding {9px 12px}]]] \
    [list rule input [list \
        [list min-width 220px]]] \
    [list rule button [list \
        [list cursor pointer] \
        [list font-weight 600]]] \
    [list rule button.primary [list \
        [list background {var(--tt)}] \
        [list border-color {var(--tt)}] \
        [list color "#fff"]]] \
    [list rule .row [list \
        [list display flex] \
        [list gap 8px] \
        [list flex-wrap wrap] \
        [list align-items center] \
        [list margin-bottom 10px]]] \
    [list rule .grid [list \
        [list display grid] \
        [list grid-template-columns {minmax(0, 2fr) minmax(280px, 1fr)}] \
        [list gap 14px]]] \
    [list media "(max-width: 900px)" [list \
        [list rule .grid [list \
            [list grid-template-columns 1fr]]]]] \
    [list rule .card [list \
        [list background {var(--card)}] \
        [list border {1px solid var(--line)}] \
        [list border-radius 12px] \
        [list padding 14px]]] \
    [list rule .player [list \
        [list position relative] \
        [list width 100%] \
        [list aspect-ratio 9/16] \
        [list max-height 80vh] \
        [list background "#000"] \
        [list border-radius 12px] \
        [list overflow hidden] \
        [list border {1px solid var(--line)}]]] \
    [list rule {.player iframe} [list \
        [list position absolute] \
        [list inset 0] \
        [list width 100%] \
        [list height 100%] \
        [list border 0]]] \
    [list rule .ph [list \
        [list position absolute] \
        [list inset 0] \
        [list display flex] \
        [list flex-direction column] \
        [list gap 10px] \
        [list align-items center] \
        [list justify-content center] \
        [list color {var(--muted)}] \
        [list text-align center] \
        [list padding 26px]]] \
    [list rule h2 [list \
        [list font-size 11.5px] \
        [list text-transform uppercase] \
        [list letter-spacing .05em] \
        [list color {var(--muted)}] \
        [list margin {0 0 8px}] \
        [list font-weight 650]]] \
    [list rule .meta [list \
        [list color {var(--muted)}] \
        [list font-size 13px]]] \
    [list rule .strong [list \
        [list color {var(--text)}] \
        [list font-weight 600]]] \
    [list rule .stream [list \
        [list display flex] \
        [list gap 10px] \
        [list padding {6px 0}] \
        [list border-bottom {1px solid var(--line)}] \
        [list font-size 13px]]] \
    [list rule {.stream:last-child} [list \
        [list border-bottom 0]]] \
    [list rule {.stream .when} [list \
        [list color {var(--muted)}] \
        [list white-space nowrap] \
        [list font-variant-numeric tabular-nums]]] \
    [list rule {.stream .t} [list \
        [list flex 1] \
        [list min-width 0] \
        [list overflow hidden] \
        [list text-overflow ellipsis] \
        [list white-space nowrap]]] \
    [list rule .stream.now [list \
        [list color {var(--tt)}] \
        [list font-weight 650]]] \
    [list rule .hint [list \
        [list font-size 12.5px] \
        [list color {var(--muted)}] \
        [list line-height 1.45] \
        [list margin-top 10px]]] \
    [list rule a [list \
        [list color {var(--tt)}]]] \
    [list rule a:hover [list \
        [list text-decoration underline]]] \
    [list rule code [list \
        [list background {rgba(127, 127, 127, .15)}] \
        [list padding {1px 5px}] \
        [list border-radius 4px] \
        [list font-size 12.5px] \
        [list font-family {ui-monospace, SFMono-Regular, Menlo, monospace}]]]]

set output "/* abstraction-provenance: {\"artifact_sha256\": \"70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf\", \"source_sha256\": \"83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a\", \"target_language\": \"css\"} */\n"
append output "/* TikTok-Live-Viewer.html — portiert nach css */\n"
append output "/* Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html */\n"
append output "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n"

foreach node $stylesheet {
    append output [render-node $node 0]
    append output "\n"
}

set path [lindex $argv 0]
set channel [open $path w]
fconfigure $channel -encoding utf-8 -translation lf
puts -nonewline $channel $output
close $channel
