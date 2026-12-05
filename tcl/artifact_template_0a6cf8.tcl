# abstraction-provenance: {"artifact_sha256": "a1acdb8e4dc3662d4acc91745135f4acb62af7427ba0654010a4c47dcf7161ce", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "tcl"}
# artifact_template.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/artifact_template.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# Ende artifact_template.css -----rule * {
    box-sizing border-box
}
rule body {
    margin 0
    background var(--bg)
    color var(--text)
    font {15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
}
rule .wrap {
    max-width 940px
    margin {0 auto}
    padding {4px 2px 40px}
}
rule h1 {
    font-size 20px
    margin {0 0 4px}
}
rule h2 {
    font-size 14px
    margin {26px 0 10px}
    text-transform uppercase
    letter-spacing .05em
    color var(--muted)
    font-weight 650
}
...
```

Hmm wait — inside a braced block, `#` at line start — is it a comment? No! Inside braces, everything is literal; `#` is not a comment. But the values with `#` are not at command positions anyway (they're just list elements within braces). Fine.

But careful: `.05em` etc. — fine.

One risk: in `rule body {...}`, the block contains newlines — it's one argument (braced word) containing newlines; list parsing splits on whitespace including newlines. Good.

Another consideration: values like `font: 15px/1.55 ...` contain a space and quotes. As list element in braces: `{15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}` — need braces around it since it contains spaces. Inside those braces, `"` are literal? In list parsing, quotes inside a braced element... wait: the element is `15px/1.55 -apple-system,...` — I wrap it in braces to make it one element: `{15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}`. When the outer braced block is parsed as a list, this inner `{...}` is a brace-quoted element; contents literal, quotes preserved literally. When later used via `foreach {prop value}`, `$value` = `15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif` — exactly as needed. 

But hmm — one subtlety: within a braced element in a list, do quotes get processed? The list parser treats a `"` at the *start of an element* as quote-open. Here the element starts with `1` (15px...), and quotes are mid-element → literal. But wait — the brace: element starts with `{` → brace-quote mode until matching `}`; inside brace-quote mode, quotes are definitely literal. Yes.

However! There's a catch with backslashes — none present.

Now `@keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}`. Model:

```tcl
keyframes pulse {
    {0%,100%} {opacity 1}
    50%      {opacity .3}
}
```

Render as `@keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}` — with inner rules joined without separator (matching original). Or join with nothing. I'll join inner rules directly.

Also there are two rules on one line in original: `a{color:var(--accent);text-decoration:none} a:hover{text-decoration:underline}`. In my output, separate lines — fine.

Now, the writing: The program takes the target file as parameter:

```tcl
if {$argc != 1} {
    puts stderr "Aufruf: [file tail $argv0] <Zieldatei.css>"
    exit 1
}
set target [lindex $argv 0]
```

Then render and write:

```tcl
set css [render_stylesheet]

set fh [open $target w]
chan configure $fh -translation lf
puts -nonewline $fh $css  ;# or with trailing newline
close $fh
```

Add trailing newline (original file ends with newline presumably).

Also maybe print a status message to stdout? The original "program" is a CSS file — no runtime behavior. The ported program's behavior: write file. A small confirmation message could be okay, but better keep it quiet or minimal. I'll print nothing on success (Unix-y), or maybe a short message. Hmm — the instruction "Erhalte Verhalten, Ein- und Ausgaben, Aufrufparameter und Rueckgabewerte" — for a file artifact, the artifact is the "output". I'll keep stdout clean; exit code 0 on success. Maybe write
