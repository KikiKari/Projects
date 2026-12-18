# abstraction-provenance: {"artifact_sha256": "8f97b1d75e90b34d67fa58e65543decf20cddc01f3e4240be0876b49e43dfa89", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "tcl"}
# sidepanel.css — portiert nach tcl
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

is before the comment `/* Header controls ... */`. And the file ends with `.connection-status { display: flex; align-items: center; gap: 8px; }` followed by a newline (the source shows a blank line before "----- Ende", which likely means the file ends with `\n` after the last rule line... actually the blank line before the Ende marker suggests the file content ends with a newline and then the marker is on the next line — i.e., the file ends with exactly one trailing newline after the last rule, and the display adds an empty line. Hmm, hard to tell. Typically these fenced blocks: content ends with `\n` and then the end marker is on the next line. The blank line suggests the content ends with `\n\n`? Let me look: 

```
.connection-status { display: flex; align-items: center; gap: 8px; }

----- Ende sidepanel.css -----
```

There's an empty line between the last rule and the end marker. If the file ended with a single `\n`, the marker would be directly on the next line without an empty line. So the file likely ends with `\n\n`? Or the author added a blank line for readability. Hmm. Also at the beginning: "----- Beginn sidepanel.css -----\n\nsidepanel.css content" — there's a blank line after the Beginn marker too. That's probably just formatting of the message. I'll go with a single trailing newline... Actually, to be safe and match the visible structure (blank line before Ende marker), maybe end with one newline after the last line. The blank line after Beginn marker is symmetric formatting. I'll produce the file ending with a single newline after the last rule line. That's the most standard.

Hmm, but wait — should I reproduce the exact formatting at all, or is a canonical pretty-printed output acceptable? The task says "Erhalte Verhalten, Ein- und Ausgaben" — preserve behavior, inputs and outputs. The output of this program is the CSS file. To preserve outputs, byte-identical output is the gold standard. I'll aim for byte-identical to the original as displayed (with single trailing newline).

Now, the Tcl program structure. Let me design it nicely:

```tcl
#!/usr/bin/env tclsh
# sidepanel.css generator (CSS -> Tcl 8.6 port)
# Usage: sidepanel.tcl <output-file>
```

Components:

1. `proc decl {property value}` — maybe not needed; I'll store declarations as pairs directly.

2. Data: `variable rules` — a list of nodes. Node types:
   - `{rule <selectors-list> <declarations-list> <layout>}` where layout is `compact` or `block`.
   - `{media <query> <rules-list>}`
   - `{comment <text>}`
   - `{blank}` for the blank line? Or handle blank line implicitly. I'll add a `blank` node type for the empty line before the comment. That keeps the document structure explicit.

3. Rendering procs:

```tcl
proc render_declarations {declarations} {
    set chunks {}
    foreach declaration $declarations {
        lassign $declaration property value
        lappend chunks "$property: $value;"
    }
    return [join $chunks " "]
}

proc render_rule {rule} {
    lassign $rule selectors declarations layout
    set selector [join $selectors ", "]
    if {$layout eq "block"} {
        set lines [list "$selector \{"]
        foreach declaration $declarations {
            lassign $declaration property value
            lappend lines "  $property: $value;"
        }
        lappend lines "\}"
        return [join $lines "\n"]
    }
    return "$selector \{ [render_declarations $declarations] \}"
}
```

Wait — careful with `\{` in Tcl: inside double quotes, `{` and `}` don't need escaping; they're literal. Actually in Tcl, braces inside double-quoted strings are literal characters, no escaping needed. `"$selector {"` is fine. But `{` at the start of a word in a script is special; inside a quoted string it's fine. So `"$selector {"` works. However, to be safe and clear, I can just write it plainly.

Hmm, but there's a subtlety: `lassign $rule selectors declarations layout` — `$rule` is a list like `{rule {:root} {...} block}`. `lassign` unpacks. Good.

For media:

```tcl
proc render_media {node} {
    lassign $node _ query rules
    set inner {}
    foreach rule $rules {
        lappend inner [render_rule_compact $rule]
    }
