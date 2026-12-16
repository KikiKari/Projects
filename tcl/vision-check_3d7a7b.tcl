# abstraction-provenance: {"artifact_sha256": "d00521be1e5a873cbb322f5bfb6f1ea5c4f346a001bc972817810d52feea767c", "source_sha256": "3d7a7b0aa71c3512fc49596db32d25164fd3579fa1ec65bf661daa85dd427813", "target_language": "tcl"}
# vision-check.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/vision-check.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

/* ─── PIXEL INSPECTOR ─── */`. After `.color-swatch{...}` blank line, `/* ─── PROGRESS ─── */`. Then rules to the end, no trailing blank? The file ends with `footer{...}` and presumably a trailing newline.

So I can model blank lines as a node `blank` or just emit blank line before each section comment. I'll include explicit `blank` nodes (or `space`). Simplest: node `{blank}` renders empty line. Or I make comments render with preceding blank line if flagged. I'll just use explicit blank nodes in the data for clarity.

Now, the header comments (provenance etc.) — keep them as comment nodes at the top.

Now let me write the Tcl program.

Structure:

```tcl
#!/usr/bin/env tclsh
# vision-check.css — portiert nach Tcl 8.6
# Quelle: css, Projects@Vision-Check:Vision-Check/vision-check.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

package require Tcl 8.6
```

Wait — comments in the original: The original CSS file's comments are part of the document content (provenance comments). The Tcl program itself can have its own comments too. Rule 5: "Kommentare uebernimmst du sinngemaess in der Sprache des Originals." The original comments are German ("portiert nach css", "Quelle:", "Erzeugt:"). So in the Tcl program, comments should be German where they mirror the original.

Program outline:

```tcl
#!/usr/bin/env tclsh

# vision-check.css — portiert nach Tcl 8.6
# Quelle: css, Projects@Vision-Check:Vision-Check/vision-check.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

use strict / warnings — n/a in Tcl.

# Data: stylesheet as list of nodes.
```

Let me define the renderer:

```tcl
proc renderDecls {decls} {
    set out {}
    foreach decl $decls {
        lassign $decl prop value
        lappend out "$prop:$value"
    }
    return [join $out ";"]
}

proc renderRule {selector lines style} {
    set renderedLines {}
    foreach line $lines {
        lappend renderedLines [renderDecls $line]
    }
    if {$style eq "block"} {
        set body [join $renderedLines ";\n  "]
        # each line terminated with ';' and closing brace on own line
        return "$selector\{\n  $body;\n\}"
    } else {
        set body [join $renderedLines ";\n  "]
        return "$selector\{$body\}"
    }
}
```

Wait for block style: `:root,[data-theme="dark"]{\n  line1;\n  line2;\n...\n}` — each line ends with `;`. So body = each line + `;`, joined by `\n  `, with first line prefixed by `\n  `. So:

```tcl
set parts {}
foreach l $renderedLines { lappend parts "  $l;" }
return "$selector\{\n[join $parts \n]\n\}"
```

For flow style: `$selector\{[join $renderedLines ";\n  "]\}`.

Single-line = flow with one line.

Keyframes:

```tcl
proc renderKeyframes {name steps} {
    set out "@keyframes $name\{"
    foreach step $steps {
        lassign $step stop decls
        append out "$stop\{[renderDecls $decls]\}"
    }
    append out "\}"
    return $out
}
```

Media:

```tcl
proc renderMedia {query rules} {
    set inner {}
    foreach r $rules {
        lassign $r type selector lines style
        lappend inner [renderRule $selector $lines $style]
    }
    return "@media($query)\{[join $inner {}]\}"
}
```

Hmm, but rules inside media — I want them rendered as flow/single-line. `.grid{grid-template-columns:1fr}` — single line, flow style with one line. Good.

Group node:

```tcl
proc renderGroup {rules} {
    set out {}
    foreach r $rules {
        lassign $r _ selector lines style
        lappend out [renderRule $selector $lines $style]
    }
    return [join $out ""]
}
```

Main render:

```tcl
proc renderStylesheet {nodes} {
    set out {}
    foreach node $nodes {
        set type
