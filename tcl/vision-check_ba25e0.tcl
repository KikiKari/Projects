# abstraction-provenance: {"artifact_sha256": "d00d1eb324a9bff0d357ef07777bc8862aa49593626bb2c6bd280be7d815e068", "source_sha256": "ba25e0062f053531eb81db51a723bac0eba81b1baba5991a6851f1aeb7114dd7", "target_language": "tcl"}
# vision-check.html — portiert nach tcl
# Quelle: html, Projects@Vision-Check:Vision-Check/vision-check.html
# auch in: Onboarding@main:docs/reference-library/examples/vision-check.html
# Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

without `/` fine in HTML.

But polyline in svg: `<polyline points="17 8 12 3 7 8"/>` — polyline is not in my voidTags list, so it would render `<polyline ...></polyline>` — fine. `<input ...>` void — fine. `<img>`, `<br>`, `<link>`, `<meta>` void — fine.

Careful: `circle`, `line`, `path`, `rect` — I'll let them render as normal elements with open+close: `<circle ...></circle>` — valid in SVG? `<circle></circle>` — yes valid XML and SVG; HTML parser in foreign content: `<circle>` starts element, `</circle>` closes it. Fine.

Alternatively add svg self-closing tags to void list: area base br col embed hr img input link meta param source track wbr — HTML voids only. Keep svg elements as open/close pairs.

Now `style` raw content: I'll store CSS in a variable and pass as raw node: node style {} [list raw $css]? My render signature for rawTags: `return "$pad$open\n$payload\n$pad</$tag>"`. Let me define: for rawTags, children must be a single raw node:

Actually simpler: treat `script`/`style` node whose payload is a list containing raw/text nodes; render them verbatim concatenated. Let me just special-case: if tag in rawTags → collect all children's payload strings joined by \n, output between tags without escaping and without indentation:

```tcl
if {$tag in $rawTags} {
    set body {}
    foreach child $payload {
        lassign $child ctype ctag cattrs cdata
        # text/raw beides ohne Escape (Skript-Inhalt ist Rohdaten)
        append body $cdata
    }
    return "$pad$open\n$body\n$pad</$tag>"
}
```

Hmm but careful: within script content, there are lines starting with e.g. `// ─── STATE ───` — fine.

Also `<script src=...></script>` with no children → payload empty → body empty → `<script src="..."></script>` on one line: `$pad$open\n\n$pad</$tag>` would produce empty line — better: if body empty → `$pad$open</$tag>`.

Now indentation with tabs or spaces — original uses 2 spaces at top-level; I'll use 2-space units.

Text nodes inside elements that contain inline text with child elements — I'll just render each child on its own line; acceptable.

But hold on: `<button ...>📷 Kamera starten</button>` — text child on its own indented line → extra whitespace inside button: renders fine (button text trimmed? whitespace inside button becomes part of text but browsers collapse; leading/trailing whitespace in button text is trimmed visually? Actually button's value is its text content; whitespace at start/end is collapsed but included — e.g. `<button>📷 Kamera starten</button>` vs multi-line — the text will still show; there may be a tiny space. It's fine.

Hmm, one more consideration: to be maximally faithful, maybe inline rendering: if a node's children are all text/comments/inline elements, render on one line? Too complex. Multi-line is fine.

Now the giant CSS. I need to embed it as a Tcl braced string. It contains `{` `}` balanced — checked. It contains `"` quotes — fine inside braces. It contains `;` `:` etc fine. No backslash-newlines. It contains `$`? No. Let me scan CSS for `$`: none. Backslashes: none. Great — CSS can go in braces verbatim.

But wait: CSS contains `url(...)`? No. `rgba(0,0,0,0.4)` fine.

CSS contains the sequence `&display=swap`? No that's the link href.

The link href: `https://fonts.googleapis.com/css2?family=Inter:wght@300..700&family=JetBrains+Mono:wght@400;600&display=swap` — contains `&`, `..`, `;`, `:` — as attr value in a list: `{href https://...}` — the URL contains spaces? No spaces. But it contains `;` and `&` — fine in a braced list element? The element would be parsed... I'll pass attrs like:

```tcl
node link [list rel stylesheet href {https://fonts.googleapis.com/css2?family=Inter:wght@300..700&family=JetBrains+Mono:wght@400;600&display=swap}] {}
```

Using `[list ...]` to construct attrs robustly. Or braced: `{rel
