# abstraction-provenance: {"artifact_sha256": "f1863327c6f92f61a845864ddd58b480409dd3897fd62a2daf7f6bdad8b45fea", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "tcl"}
# viewer_5570a0.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/viewer_5570a0.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

a4cbbe97186e123bc07bcc14", "target_language": "css"}}` — hmm wait, I need to be careful: the text itself is `abstraction-provenance: {"artifact_sha256": "c7a...", "source_sha256": "5570...", "target_language": "css"}`. If I wrap it in braces: `{abstraction-provenance: {"artifact_sha256": "c7a...", ...}}` — the inner `{` after `abstraction-provenance: ` opens a nested brace, and the `}` at the end of JSON closes it, then my final `}` closes the outer. Balanced. 

But wait — there's a subtlety: within brace-quoted words, everything is literal except braces and backslashes. The JSON contains `"` — fine inside braces. So this works.

Alternatively, to be safe and readable, I could store the provenance as a Tcl dict and render the JSON myself:

```tcl
set provenance [dict create \
    artifact_sha256 c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320 \
    source_sha256 5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14 \
    target_language css]
```

Then render: `/* abstraction-provenance: {"artifact_sha256": "...", "source_sha256": "...", "target_language": "css"} */`. That's more "nachvollziehbar" — generating the JSON from structured data. I like that. I'll write a small proc `json_object` that renders a dict as a JSON object with `", "` separators and `"key": "value"` format.

Order of keys must be preserved: artifact_sha256, source_sha256, target_language. Tcl 8.6 dicts preserve insertion order. Good.

Now the overall design:

```tcl
#!/usr/bin/env tclsh

# ------- Hilfsprozeduren zum Aufbau des Stylesheets -------

# JSON-Objekt aus einem Tcl-Dict erzeugen (Schluessel in Einfuegungsreihenfolge).
proc json_object {kv} {
    set parts {}
    dict for {k v} $kv {
        lappend parts "\"$k\": \"$v\""
    }
    return "\{[join $parts {, }]\}"
}
```

Wait, `"\{[join $parts {, }]\}"` — in Tcl, `\{` in a double-quoted string is a literal `{`. Yes, `"\{"` gives `{`. Fine. Or use `{` and `}` via concatenation: `return "\{...\}"` works.

Comment renderer:

```tcl
proc css_comment {text} {
    return "/* $text */"
}
```

Declaration handling: I'll store declarations as strings "prop:value" already formatted (e.g., `--bg:#0f1115`, `font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif`). The values contain commas, quotes, spaces — as Tcl list elements they need proper quoting. E.g., `font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif` — contains spaces and quotes; as a Tcl list element I'd write it as `{font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}` — braces handle quotes and spaces fine (no braces/backslashes inside). Good.

`border:1px solid var(--line)` — spaces, fine in braces.

`grid-template-columns:minmax(0,2fr) minmax(280px,1fr)` — spaces, fine.

`animation:pulse 1.6s infinite` — fine.

`font-family:ui-monospace,SFMono-Regular,Menlo,monospace` — fine.

`font:inherit` etc.

`background:rgba(127,127,127,.15)` — fine.

`margin:0 0 8px` — fine.

`padding:3px 10px` — fine.

`aspect-ratio:9/16` — fine.

`letter-spacing:.05em` — fine.

OK. Now the node model. Let me define the stylesheet as a list of nodes, each a 2+ element list: `{tag args...}`.

Tags:
- `comment <text>`
- `rule <selector> <lines...>` where lines is a single argument that is a
