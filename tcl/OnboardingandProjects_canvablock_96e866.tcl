#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "ce8d5021520399ed9bb245e7bf3276b234395939b1ed538354e934b6116b3dfe", "source_sha256": "96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836", "target_language": "tcl"}
# OnboardingandProjects_canvablock.html — portiert nach tcl
# Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# -*- tcl -*-
#
# OnboardingandProjects_canvablock.html — Generator (Port von HTML nach Tcl 8.6).
#
# Erzeugt das Originaldokument strukturiert (Doctype, <head>, <body>,
# <x-dc>-Templatebaum, <helmet>-Inhalt, Logik-Script) und schreibt es in
# die als Parameter uebergebene Datei.
#
# Aufruf:  tclsh OnboardingandProjects_canvablock.tcl Zieldatei.html

package require Tcl 8.6

# ---------------------------------------------------------------------------
# Ausgabe-Puffer: alle Schreiboperationen laufen ueber W/RAW und landen in
# einem Buffer, der am Ende als Ganzes in die Datei geschrieben wird.
# ---------------------------------------------------------------------------

proc W {args} {
    # Text (Element-Inhalt) schreiben — Zeichen werden wie im Original
    # verwendet (das Template nutzt bereits HTML-Escapes wie &rarr;).
    foreach part $args { append ::BUF $part }
    return
}

proc NL {} {
    append ::BUF \n
    return
}

proc OPENTAG {tag {attrs {}} {nl 1}} {
    W "<" $tag
    foreach pair $attrs {
        if {[llength $pair] != 2} { error "bad attr pair: $pair" }
        lassign $pair k v
        if {$v eq ""} {
            W " " $k
        } else {
            W " " $k "=\"" $v "\""
        }
    }
    W ">"
    if {$nl} { NL }
    return
}

proc CLOSETAG {tag {nl 1}} {
    W "</" $tag ">"
    if {$nl} { NL }
    return
}

proc RAW {text} {
    # Roher Textabschnitt (Script-/Style-Inhalt) — unverändert uebernehmen.
    append ::BUF $text
    return
}

# ---------------------------------------------------------------------------
# Grobstruktur: <html>, <head>, <body>
# ---------------------------------------------------------------------------

proc emitDoctype {} {
    W "<!DOCTYPE html>"
    NL
}

proc emitHead {} {
    OPENTAG head
    OPENTAG title
    W "Onboarding and Projects"
    NL
    CLOSETAG title
    OPENTAG meta [list [list charset utf-8]] 0
    NL
    OPENTAG meta [list [list name viewport] \
                       [list content "width=device-width, initial-scale=1"]] 0
    NL
    emitBootScript
    CLOSETAG head
}

# Das dc-Runtime-Boot-Script (aus dc-runtime/src/*.ts generiertes Bundle).
proc emitBootScript {} {
    OPENTAG script
    RAW [runtimeSource]
    CLOSETAG script
}

proc runtimeSource {} {
    return {…}]
}
```

Wait — that's getting awkward with my placeholder. Let me just write the final code straight, without meta commentary. I need to produce the complete Tcl file with the full embedded content. Let me carefully re-derive the whole thing and write it out.

One issue: I defined procs `W`, `OPENTAG` etc. that write into `::BUF`, but the big script procs return strings. Simplify: `RAW [runtimeSource]`.

Let me also double check Tcl list parsing of attributes with values containing `"` and spaces — e.g.:

```tcl
[list [list content "width=device-width, initial-scale=1"]]
```

fine.

Now, writing the full runtime source as one brace block. I must transcribe it exactly. This is the bulk of the work. Let me carefully re-read the original head script and prepare it.

Note the original script content starts after `<script>` newline with `// GENERATED from dc-runtime/src/*.ts — do not edit. Rebuild with `cd dc-runtime && bun run build`.` — contains backticks — fine in Tcl braces.

One more check on `RAW`: inside braces, sequences like `\u2014` are preserved literally. Good. Sequences like `\n` preserved. Good.

BUT: there's one more Tcl-brace hazard — a brace-quoted string may not contain an unescaped `}` that closes early... we rely on balance. Also, backslash at end of line — none.

Also careful: within brace quoting, `\` before a newline is substituted (line continuation, replaced by single space). If a line in the JS ends with `\`... e.g. in dc-runtime: `const s = document.createElement("style");` no. In CSS: `background:linear-gradient(90deg
