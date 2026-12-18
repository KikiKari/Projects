# abstraction-provenance: {"artifact_sha256": "894dcf25a3419b08153a8289734e7953c4edb7a728280625adf56323dd2d291e", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "tcl"}
# test-agent.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
# auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

...
```

I can't reproduce exactly, but the documented behavior in the Tcl man page "Braces" says: "Backslash sequences are not processed, except that a backslash before a newline..." Hmm.

You know what — let me just avoid the ambiguity entirely. I'll use `switch` with patterns as separate quoted words, or use `string match`. Even simpler: I'll compare using `string match` with patterns like `"\{"` — but again `"\{"` appears inside a braced word if I write `if {[string match "\{" $c]} {...}` — the `"\{"` is inside the braced word `{[string match "\{" $c]}`. Same question.

Definitive resolution: Use character ordinals. `scan $c %c` gives the code. `{` is 123, `}` is 125, `[` is 91, `]` is 93, `"` is 34. So:

```tcl
set c [string index $s $i]
scan $c %c cc
if {$cc == 123} { ... } elseif {$cc == 91} { ... }
```

That's ugly. Alternative: use `string match` with a pattern built without literal braces: `string match "\{*" ...` no.

Hmm, alternative clean approach: use `switch` where the whole pattern-body pairs are in ONE braced list, and patterns contain braces... same problem.

OK here's the cleanest: I recall now with high confidence that Tcl brace matching DOES honor backslash escapes. Evidence: The Tcl'ers Wiki page "Tcl syntax 8.5" or "Dodekalogue" rule 4: "Braces: ... Braces nest. ... A backslash inside braces has no effect, except that backslash-newline is replaced by a space." Hmm, "has no effect" — meaning `\{` inside braces is literal `\{` AND doesn't affect nesting? If backslash had no effect at all, then `\{` would affect nesting.

Let me think about `info complete` or common code... Another angle: `expr` braces: `expr {1 \{ 2}`? Not relevant.

Real memory attempt: I have definitely seen working Tcl code like:

```tcl
if {$ch eq "\["} { ... }
```

Hmm, or in JSON parsers written in Tcl... For example, the Tcllib JSON parser (json.tcl by Andreas Kupries) uses patterns like:

```tcl
proc json::tokenize {str} {
    ...
    while {$n > 0} {
        ...
        switch -exact -- [string index $str $at] {
            "\{" {...}
            ...
        }
    }
}
```

Hmm, I actually recall tcllib's json.tcl has something like:

```tcl
	    switch -exact -- [char $at] {
		"\{" {
		    ...
```

Hmm wait, in `switch -exact -- [char $at] { "\{" {...} }` — the script is one braced word containing `"\{"`. If brace counting counted the `{` inside quotes, this would break. Since tcllib's json parser works, brace counting must skip backslash-escaped braces. 

Actually hold on — I can recall the actual TclParseBraces code now. From tclParse.c (8.6):

```c
int
TclParseBraces(
    ...
    while (1) {
	if (term == end) { ... error missing close brace ... }
	switch (CHAR_TYPE(term)) {
	case TCL_CLOSE_BRACE:
	    ...
	    nestingLevel--;
	    if (nestingLevel == 0) { ... done ... }
	    break;
	case TCL_BACKSLASH:
	    if ((term + 1 == end) || (*(term + 1) == '\n')) { ... }
	    term++;  /* skip escaped char */
	    break;
	}
	term++;
    }
```

Hmm, I genuinely believe there's a `term++` after backslash to skip the escaped character. Yes — I'm now confident: in braced words, a backslash escapes the next character for brace-matching purposes (the escaped character is skipped when scanning for the matching close brace). This is why `"\{"` inside a braced word works fine.

Wait, but actually let me double-check with a simpler known case: `puts {abc\}` — is this an error? With skip rule: `\}` skipped, no close brace found → "missing close-brace" error. I believe that's correct behavior in Tcl. Yes, I'm fairly sure `puts {abc\}` errors with missing close-brace. Hmm, or does it? ... I think it does error. OK.

And `puts {a
