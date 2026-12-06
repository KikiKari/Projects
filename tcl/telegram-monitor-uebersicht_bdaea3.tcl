# abstraction-provenance: {"artifact_sha256": "775c885654f85d09b347a03ded738df5ace1b6f5fb39b4639d5b68243f5350e7", "source_sha256": "bdaea3cd05017579d05e8b52ede1035ca4c79a0f4611b00db39ddc11d8950ab4", "target_language": "tcl"}
# telegram-monitor-uebersicht.html — portiert nach tcl
# Quelle: html, Projects@Telegram-Monitor:telegram-monitor-uebersicht.html
# Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

falls under "blosses Einbetten als Zeichenkette". Let me think about a better generation strategy.

**Better idea**: Since Tcl 8.6 has no built-in JS engine, the pragmatic and honest port: the Tcl program generates the document, and the client-side logic must be emitted as JS. To make the generation "nachvollziehbar" and not a single embedded string:

1. Represent the document as a tree of nodes built by Tcl procs (structural generation).
2. CSS: list of {selector declarations} pairs → renderer.
3. JSON (BAKED): Tcl data (dicts/lists) → JSON serializer proc.
4. JS: split into *numbered, commented sections* (Tcl list `js_sections` of {title code}) which are concatenated in order with section comments — the assembly mirrors the program's logical structure. Each section stored as a braced Tcl string; risk of unbalanced braces minimal (I verified). But `}` inside strings... balanced overall per section.

Hmm, wait. Actually, brace-quoted strings in Tcl *can* contain unbalanced braces? No: "Braces do not provide substitution... a curly-bracketed word must have balanced braces except that a close brace inside a nested replaced?" Let me recall exact rule: In a braced word, the word ends at the first unmatched close brace. Braces inside must be balanced. So each section must have balanced braces — verified true.

However! There's a catch: Tcl brace words treat `\` specially? In braced words, backslash-newline is... In a braced word, everything is literal until unmatched `}`. Backslashes are literal (except backslash at end of line before `}`? no). Actually there IS one rule: in braced words, a backslash-newline combination... no, that's for quotes/normal words. In braces: no substitution at all. But `\` before `{` or `}`? Braces must nest: scanning counts `{` and `}` characters; backslash doesn't escape them in braced words. Hmm, actually the Tcl dodekaliss rule (`Tcl BraceQuotedWord`): "Braces are only special if they are not preceded by a backslash"? Let me recall: From Tcl docs (Tcl_Man / `Tcl_ParseBraces`): within a braced word, the word terminates at a `}` that is not preceded... no — in `Tcl_ParseBraces`, close braces terminate unless nested; there's NO backslash escaping of braces inside braced words? Actually there IS: the Tcl man page says: "In the case of braced words, ... a close-brace must be balanced by an open-brace; backslash sequences are not processed, but a backslash before a brace or backslash..." Hmm.

From Tcl_Man (man n Tcl): "Braces: ... { } — The braces themselves are not part of the word... If the word begins with an open brace, it ends at the matching close brace. ... backslash-newline sequences are processed (terminated?)..." I recall: "If a brace is preceded by a backslash it does not count for nesting"? The man page `dodekalogue` rule 6: "(Braces) ... braces may be preceded by backslash to make them not count for nesting"? I believe in braced words, `\{` and `\}` do count as escaped and don't affect nesting — yes! From the Tcl docs on rule 6: "In braced words, backslash sequences are not substituted, except that backslash before a brace or backslash is 'transparent'?" Hmm, I'm not 100% sure. Let me just avoid the issue: our JS has `\\/` etc but no `\{` or `\}` sequences. So nesting count is safe.

OK so plan: JS stored in Tcl as several braced-string sections. Each verified balanced.

But actually, hold on — maybe I should reduce risk differently: since I'm writing the Tcl source myself, I can ensure each braced section has balanced braces by construction. Also I could use a list-of-lines approach where each line is quoted individually — but braces per line are the issue; using `"` quotes would need escaping of `$`, `[`, `\` — worse. Braces are best.

Let me now think about **what exactly the generated output must be**, and then design the Tcl generator accordingly.

I'll generate the document with the same content. Let me define the Tcl program layout:

```tcl
#!/usr/bin/tclsh
#=======================================================================
# telegram-monitor-uebersicht.tcl  --  Tcl-8.6-Portierung von
# telegram-monitor-uebersicht.html
#
# Aufruf:  tclsh telegram-monitor-uebersicht.tcl <ausgabe
