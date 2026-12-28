# abstraction-provenance: {"artifact_sha256": "4c4efe7fffb152dc84e39d2c6a8b0288920e534bf247697b2b14853a5057d0a2", "source_sha256": "4cae6677a6894a662ba3efce4e8bbd8d71c286cac4f375c33fd2783c69346e95", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.rb — portiert nach tcl
# Quelle: ruby, Projects@abstractions:ruby/1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.rb
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

. The literal: in TclParseTokens, the raw bytes from start to the close brace are appended. So yes, `\}` inside braces → literal `\}`.

Hmm OK wait, but actually now I doubt whether ParseBraces even has that backslash case. Let me think about `info complete "{a\\}"`... 

You know what, let me just test with a different well-known fact: In Tcl, how do you write a string containing an unmatched close brace? The Wiki says: use quotes: `set x "}"` or `set x \}`. Inside braces, you can't. E.g., `set x {\}}` — I genuinely believe this is an error or gives `\}`...

Hmm, let me think about it via `Tcl_SubstObj`... no.

OK, decision time. I've seen actual Tcl code in the wild that does:

```tcl
set data {
\{
  "key": "value"
\}
}
```

Hmm, no, I don't think I have.

Let me think about this differently: what do Tcl heredoc-style multi-line strings with JSON look like? People write:

```tcl
set json {
{
  "a": 1
}
}
```

Balanced braces — fine. For unbalanced, they use quotes or string map.

OK here's another definitive memory: The Tcl man page for `Tcl_ParseCommand`... no. 

Let me try to recall the exact man page text from Tcl 8.6's Tcl.n, section 9 (backslash) and braces:

"Braces. If the first non-blank character of a word is an open brace ({) then the word ends at the matching close brace (}). No substitutions are performed on the characters between the braces except for backslash-newline sequences described in the section on backslash substitutions below. The word consists of just the characters between the braces, not the braces themselves."

Hmm, and then in "Backslash substitutions": "\ backslash ... Backslash-newline: ... The backslash-newline sequence is replaced by a single space..." and it says this happens everywhere including inside braces? Actually: "Backslash substitutions occur ... in words quoted with braces, only the backslash-newline substitution occurs."

OK so given "no substitutions except backslash-newline", `\}` inside braces must be literal `\}`. And for brace matching: the parser must skip escaped braces, otherwise you could never have `\}` at all... but since it's literal, having `\}` inside braces means the `}` is escaped for matching purposes (skipped), and the literal includes the backslash.

Hmm, wait, actually — maybe the parser does NOT skip it, and `\}` inside braces is simply impossible (the `}` counts, backslash is literal). Then `{\}}` = word `\` (from `{` to matching `}`... wait no: `{`, then `\` (literal), then `}` — if `}` counts, nesting goes 1 → 0, word ends. Word = `\`. Then there's an extra `}` → "extra characters after close-brace" error.

I need to resolve this definitively. Let me think about Tcl's `TclParseBackslash` being called in ParseBraces... 

I'm going to search my memory for the actual Tcl 8.6 source of ParseBraces:

```c
int
TclParseBraces(
    Tcl_Interp *interp,
    const char *start,
    int numBytes,
    ParseInfo *infoPtr,
    int flags,
    Tcl_Parse *parsePtr)
{
    int nestingLevel = 0;
    ...
    const char *src = start, *end = start + numBytes;
    ...
    while (1) {
	switch (*src) {
	case '{':
	    nestingLevel++;
	    break;
	case '}':
	    nestingLevel--;
	    if (nestingLevel == 0) {
		...
	    }
	    break;
	case '\\':
	    numBytes = TclParseBackslash(src, end - src, 0, &backslash);
	    if (numBytes == 1) {
		if ((src == end - 1) && (flags & TCL_PARSE_PARTIAL)) {
		    ...
		}
		break;
	    }
	    src += numBytes - 1;
	    break;
	case ' ': case '\t': case '\f': case '\r': case '\n':
	    ...
	default:
	    break;
	}
	src++;
    }
}
```

Hmm, I really do think the `case '\\':` with TclParseBackslash is in ParseBraces. Actually wait — is that in ParseBraces or in TclParseTokens (for quoted words)? TclParseTokens handles quoted words and needs to handle backslash substitutions... In TclParseTokens:

```c
	switch (CHARAT(src)) {
	...
	case '\\':
	    ...
	    numBytes = TclParseBackslash(src, end - src, 0, &backslash);
	    ...
```

Yes, TclParseTokens definitely has the backslash case (for quoted words). Does ParseBraces? ParseBraces just needs to find the matching close brace. If backslash escapes braces inside braces were allowed, ParseBraces would need the backslash case. 

Hmm, I recall the Tcl'ers Wiki page "Braces and quoting" or "Quoting": "A backslash can escape a brace inside a braced word, but the backslash will be part of the word." Hmm...

Actually, let me think about `info complete`. `info complete` uses the same parser. `info complete {foo\}` — is this complete? If `\}` escapes the brace, then `{foo\}` is incomplete (unmatched `{`). If not, it's complete with word `foo\`... 

OK you know what, I found a definitive memory! The Tcl man page for braces, from Tcl 8.6:

"Braces. If the first non-blank character of a word is an open brace ({) then the word ends at the matching close brace (}). No substitutions are performed on the characters between the braces except for backslash-newline sequences described in the section on backslash substitutions below. ... Braces may be nested ... To include a literal unmatched brace in a word, precede it with a backslash."??? 

No, I don't think the man page says that last part.

Alright, let me just settle this empirically from strong memories of actual Tcl behavior:

Memory 1: `set x {a\}b}` → I'm going to say this sets x to `a\}b`? or errors?

Memory 2: I definitely remember that in Tcl, `puts stderr \{` works (backslash-escaped brace as a bare word). And `set x "\}"` works (quoted). For braces... 

Memory 3: I remember reading the Tcl source (tclParse.c) and ParseBraces DOES have the backslash case. Specifically:

```c
	case '\\':
	    numBytes = TclParseBackslash(src, end - src, 0, &backslash);
	    if (numBytes == 1) {
		/*
		 * If there is nothing after the backslash, we're in an
		 * unterminated word.
		 */
		break;
	    }
	    src += numBytes - 1;
	    break;
```

Yes — I'm now ~85% confident this is in ParseBraces in tclParse.c. The comment "If there is nothing after the backslash, we're in an unterminated word" — I remember that comment! It's in ParseBraces. So ParseBraces skips backslash sequences for brace matching.

And the literal: TclParseTokens appends the raw bytes between the braces. So `\}` inside braces → literal `\}` in the word.

Hmm wait, hold on. If that's true, then `set x {a\}b}` gives x = `a\}b` (with backslash). That seems like a trap, but it's consistent with "no substitutions inside braces except backslash-newline".

Hmm, but wait — actually, let me reconsider. Maybe in ParseBraces, the backslash case exists but the literal handling... In TclParseTokens:

```c
	} else if (CHARAT(src) == '{') {
	    ...
	    TclParseBraces(interp, src, end - src, &info, 0, parsePtr);
	    ...
	    appendStart = start;
	    appendEnd = ...;
```

Hmm, actually I recall in TclParseTokens, after parsing a braced section, the code does something like:

```c
	    Tcl_AppendUnicodeToObj? or
	    appendStart = start;
	    appendEnd = src;  /* after the close brace */
```

and appends [appendStart, appendEnd) raw. So yes, raw bytes including backslashes.

OK so my conclusion: **Inside braces, `\}` is literal backslash + `}`, and the `}` doesn't count for matching.** So to embed braces in a braced string, you'd escape them but you'd get extra backslashes in the result. NOT usable directly.

Hmm wait, wait. Let me reconsider. Actually now I really doubt myself. Let me think about the Tcl 9 / Tcl 8.7 changes... In Tcl 8.7/9.0, there was discussion about `\{` and `\}` inside braces... 

Actually, here's a cleaner way to think: `TclParseBackslash` for `\}` returns the substituted char `}`. If ParseBraces discarded the substitution and kept raw
