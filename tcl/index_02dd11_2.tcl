# abstraction-provenance: {"artifact_sha256": "27c698d98695cf81502e919809835f946461f58f8fe4ca38af6ac724eb077df3", "source_sha256": "02dd111b283ac08d7a9f3fbbe30150fb6db98097ed7bc68f2677c6df9c744bfb", "target_language": "tcl"}
# index.html — portiert nach tcl
# Quelle: html, Projects@Vision-Check:Vision-Check/app/index.html
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

}` — string map processes chars simultaneously? Actually `string map` maps each character once, scanning left to right; `&` → `&amp;` then `&` in `&amp;` won't be re-mapped because string map does a single pass. Yes, `string map` does one pass. Good.

For attributes: values contain quotes? Let me check: style values like `display:flex;align-items:center;gap:6px` — no quotes. `content="Lokale KI-gestützte Bildanalyse für Tiere & Insekten"` — no quotes. placeholder values: `sk-proj-...` no quotes. hrefs no quotes. `title="Einstellungen / API-Keys"` fine. OK but escape anyway.

Now the file structure in Tcl: I'll define a big proc `build-document` returning root element, then render and write.

Also handle the parameter: output filename from `lindex $argv 0`. If no arg given → usage message to stderr and exit 1. Also optional: `-` or no arg → stdout? Keep simple: if no parameter, print usage and exit non-zero. The task: "erzeugt und schreibt über einen Parameter in eine Datei" — so parameter = output file.

Add `#!/usr/bin/env tclsh`.

Encoding: write UTF-8. `fconfigure $chan -encoding utf-8`. Also final newline.

Now let me carefully build the Tcl source. The whole tree in Tcl list syntax will be long. To keep readable, I'll define small helper aliases:

```tcl
proc E {tag attrs children} { list element $tag $attrs $children }
proc T {s} { list text $s }
proc C {s} { list comment $s }
```

attrs: flat list {name value name value ...}. Children list: list of nodes.

For bare attributes (no value, e.g. `autoplay`, `defer`, `disabled`, `checked`, `playsinline`, `muted`), value = "" → render just name. Implementation:

```tcl
proc render-attrs {attrs} {
    set out {}
    foreach {name value} $attrs {
        if {$value eq ""} {
            lappend out $name
        } else {
            lappend out "$name=\"[esc-attr $value]\""
        }
    }
    if {[llength $out] == 0} { return "" }
    return " [join $out { }]"
}
```

Note: `defer`, `autoplay` etc. must come in correct positions; using flat list preserves order.

Wait: careful — some attributes genuinely empty? e.g. none in this doc. Fine.

Escaping attribute values: also `&`→`&amp;`, `"`→`&quot;`, `<`,`>` too.

Now special text: `⚙ Einstellungen & API-Keys` — text node gets escaped → `&amp;`. Good.

Comments contain `══════════` etc. — fine as-is.

Also inline comments in original like `<!-- /right-panel -->`, `<!-- /board -->`, `<!-- /app -->` — I'll add them as comment nodes.

Let me also double-check the settings-modal structure and all details against the original:

- `<div id="settings-modal">` directly inside body. Then `.modal-box` with style width:560px.

- The "Sicherheitshinweis" div contains only text "🔒 Alle API-Keys bleiben ausschließlich lokal in deinem Browser (localStorage). Kein Backend, keine Weiterleitung." — I'll put a text node inside. It'll render on its own line with indentation. OK.

- Claude section: after `p.settings-hint` with the first "Aus ... console.anthropic.com" link, there are labels and inputs as siblings inside `.settings-section`.

Order within Claude section:
1. div.settings-section-title (color layer-3-claude) "Anthropic Claude — Opus 4.8 / Fable 5"
2. label.settings-label "API-Key (sk-ant-…)"
3. input.settings-input type=password id=claude-key placeholder="sk-ant-..."
4. p.settings-hint: "Aus " a(console.anthropic.com) 
   Original: `<p class="settings-hint">Aus <a href="https://console.anthropic.com" target="_blank" style="color:var(--accent)">console.anthropic.com</a></p>` — note: no trailing text after `</a>`? Let me check original: `Aus <a ...>console.anthropic.com</a></p>` — yes, nothing after.
5. label.settings-label style="margin-top:12px" "Modell"
