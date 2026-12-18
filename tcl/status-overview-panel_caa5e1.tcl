#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "2a665379fcf4adddeb4e3c1abffccff087e3d8f03cfa63db50bbca4bb858ee72", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "tcl"}
# status-overview-panel.css — portiert nach tcl
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# Erzeugt status-overview-panel.css aus einer strukturierten Regelbeschreibung.

proc render-rule {rule} {
    set selector [lindex $rule 0]
    set declarations [lindex $rule 1]
    set body [join $declarations "; "]
    return "$selector { $body; }"
}

set rules {
    {.overview-row {
        {display:grid}
        {grid-template-columns:24px minmax(0,1fr) 11px 22px auto}
        {gap:7px}
        {align-items:center}
        {margin:6px 0}
    }}
    {.overview-row input {
        {min-width:0}
        {width:100%}
    }}
    {.overview-state {
        {width:11px}
        {height:11px}
        {border-radius:50%}
        {background:#888}
    }}
    {.overview-state.online {
        {background:var(--good)}
        {box-shadow:0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)}
    }}
    {.overview-state.offline {
        {background:var(--bad)}
        {box-shadow:0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)}
    }}
    {.overview-state.checking {
        {background:var(--warn)}
    }}
    {.overview-state.error {
        {background:#e6c200}
    }}
    {.overview-count {
        {font-size:11px}
        {text-align:center}
        {font-variant-numeric:tabular-nums}
    }}
    {.overview-actions {
        {display:grid}
        {grid-template-columns:44px repeat(2,minmax(0,1fr))}
        {gap:6px}
        {align-items:stretch}
    }}
    {.overview-actions button {
        {min-width:0}
        {padding:8px 2px}
        {font-size:11px}
        {white-space:nowrap}
    }}
    __blank__
    {#overview-rows {
        {display:flex}
        {flex-direction:column}
    }}
    {.monitor-settings > label:not(.option-row) {
        {display:block}
        {margin:12px 0}
    }}
    {.monitor-settings .option-row input {
        {appearance:auto}
        {width:13px}
        {height:13px}
        {min-width:13px}
        {background:none}
    }}
    {.overview-link {
        {padding:8px 0}
        {border-bottom:1px solid #bbb}
        {overflow-wrap:anywhere}
    }}
    {.overview-link p {
        {margin:4px 0}
    }}
    __blank__
    {.overview-row .overview-retry {
        {width:24px}
        {min-width:24px}
        {height:26px}
        {min-height:26px}
        {padding:0}
        {background-image:var(--icon-reset)}
        {background-size:20px}
        {background-position:center}
        {background-repeat:no-repeat}
    }}
    __blank__
    {.top-setting input {
        {appearance:auto}
        {-webkit-appearance:checkbox}
        {width:13px}
        {height:13px}
        {min-width:13px}
        {background:none}
    }}
    __blank__
    {.overview-visually-hidden {
        {position:absolute}
        {width:1px}
        {height:1px}
        {padding:0}
        {margin:-1px}
        {overflow:hidden}
        {clip:rect(0,0,0,0)}
        {white-space:nowrap}
        {border:0}
    }}
    {.overview-row[hidden] {
        {display:none}
    }}
}

if {$argc != 1} {
    puts stderr "Usage: [file tail [info script]] <output-file>"
    exit 1
}

set outfile [lindex $argv 0]

set lines {}
foreach rule $rules {
    if {$rule eq "__blank__"} {
        lappend lines ""
    } else {
        lappend lines [render-rule $rule]
    }
}

set content [join $lines "\n"]
set content "$content\n"

set fh [open $outfile w]
puts -nonewline $fh $content
close $fh
