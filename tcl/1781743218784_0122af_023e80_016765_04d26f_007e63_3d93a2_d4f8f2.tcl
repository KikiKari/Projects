# abstraction-provenance: {"artifact_sha256": "3a4496e5bb9839683bd791621839efd7318c0240b2d9db898fdce65d67e8461a", "source_sha256": "d4f8f2836dadf4acea7832165192cfdfa9515d520703a2f41dcc2f73212c03e9", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3d93a2.ps1 — portiert nach tcl
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_007e63_3d93a2.ps1
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

...data-addf="${esc(name)}">${tr("addField")}</button></div>`;
```

That's fine in braced Tcl literal.

Now double-check for any `\` character one more time in content... In `esc` function: `replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]))` — no backslashes. CSS gradients have no backslashes. Good. Percent values `.04` fine.

Also there's `#e8ecff` etc. — `#` inside braced word is fine (only special at command position; inside a braced word everything literal).

Now also consider: Tcl braced words and the content contains `{` immediately after `=>` etc. All fine.

One thing to double check: the content begins with `<!DOCTYPE html>` right after `{` — fine. Ends with `</html>` followed by `}` closing the brace — I'll put the closing brace on its own line? In Tcl, `set htmlContent {`...`\n...</html>\n}` — closing brace must be at the start of a line? No, doesn't need to be — just needs to be a matching unescaped `}`. But careful: the content's last line is `</html>` and then I close with `}` on the next line. Since the content itself doesn't end with... Let me just write:

```tcl
set htmlContent {<!DOCTYPE html>
...
</html>
}
```

Wait — that adds a trailing newline inside the braced string! `set htmlContent {` then content lines then `}` on its own line — the string would include the newline before the closing `}`? The braced word: after the opening `{`, everything until matching `}` is included. If I write:

```
set htmlContent {line1
line2
}
```

the string is "line1\nline2\n" — includes final newline before `}`. Hmm, actually the characters between braces: "line1\nline2\n" — the newline after "line2" is part of the string because the `}` follows it. Yes. So the string would be "...html>\n" — wait: content ends with `</html>` line, then newline, then `}`. So string = "<!DOCTYPE html>\n...\n</html>\n"? Let me recompute: opening brace `{`, then immediately `<!DOCTYPE html>` newline... last content line `</html>` then newline then `}`. So the string includes everything from after `{` to before `}`: that is `<!DOCTYPE html>\n...\n</html>\n`. Hmm wait: is there a newline between `<!DOCTYPE html>` and the next line — yes, all newlines inside are included. And the final newline before `}` is included. So the string ends with "\n".

In PowerShell, the here-string `@'` ... `'@`: here-strings in PowerShell: the newline immediately after `@'` is NOT part of the string, and the string ends at the line before `'@` — the final newline before `'@` IS part of the string? PowerShell here-string semantics: `@'` followed by newline, then content lines, then `'@` must be at start of line. The string contains the content lines joined with newlines plus a trailing newline? Let me recall: In PowerShell, here-string content includes a trailing newline before the closing delimiter? Actually the closing `'@` must be at the very start of a line; the newline preceding it (i.e., at end of the last content line) is part of the string. So `$htmlContent` = "<!DOCTYPE html>\n...\n</html>\n" — including the final newline after `</html>`? Hmm: the content lines are each terminated by newline; the last content line "</html>" is followed by a newline which separates it from the "'@" line. Is that newline part of the string? I believe yes: in PowerShell here-strings, the string includes the newline characters at the end of each line including the last content line. Let me verify mentally: 

```powershell
$x = @'
abc
'@
$x.Length
```

The content is "abc" — with or without trailing newline? I recall that here-strings do NOT include a trailing newline after the last line. Hmm. Let me think carefully. In PowerShell, a here-string:

```
@'
line1
line2
'@
```

The value is "line1\nline2" — I believe the newline before '@ is consumed as the delimiter, so no trailing newline. Yes — PowerShell here-strings: "the newline preceding the closing mark is not included"? Actually I need to be careful
