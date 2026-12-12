# abstraction-provenance: {"artifact_sha256": "817cce8bf79e15d75a2163bea8a9f952b907bbe2e0e677752123c9d34d19e961", "source_sha256": "d9002ddf17b13d98e4b6bf6d020fa6c160fcf09c7268a0dacd96b6e2127bc159", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6ea0cc.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_6ea0cc.js
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

Tcl_Eval, which does its own parsing including backslash-newline handling. If the stored body string contained " \n" (substituted), evaluation would break. Since such code works in practice, the body must retain the literal `\<nl>`. Therefore, inside braces, backslash-newline is NOT substituted — it's kept literally.

Hmm, but then the man page... Let me re-read what I wrote from memory: "If a backslash-newline occurs within the word, it is replaced by a space and a newline as described in rule 5." — hmm, if inside braces `\<nl>` → "space + newline", then proc body line continuation breaks. But it works. Contradiction. Unless the man page rule means something subtler.

Actually — WAIT. I need to be careful. Let me reconsider: maybe inside braces `\<nl>` → replaced by "space + newline"?? And let me re-examine whether proc-body continuation actually works...

I've definitely written Tcl like:
```tcl
proc foo {a b} {
    set x [expr {$a + \
            $b}]
    return $x
}
```

The continuation `\` before newline is inside `[expr {...}]` — inside braces! When the proc body (a braced argument) is parsed, if the `\<nl>` inside braces were substituted to " \n", the body string would contain:

```
set x [expr {$a + 
            $b}]
```

Then evaluating the body: `expr {$a + \n $b}]`... — `expr {...}` with a newline inside the braces: expr evaluates "…+ …\n…". In expr, a newline inside braced argument — when the braced expr string is evaluated by expr, newline inside braces is just whitespace to expr? Expr scripts: newline is a command separator in expr too... `$a + \n $b` would be two "commands" `$a +` and `$b`... syntax error in expr. But this code WORKS in practice (I've written it). So inside braces, `\<nl>` must be preserved literally. 

Hold on, hold on. Let me reconsider: maybe expr handles `\<nl>`→space... no wait, the premise is about what's in the string.

OK here's the thing — I should just carefully remember `TclParseBraces` from the actual source. Tcl 8.6 tclParse.c:

```c
int
TclParseBraces(
    Tcl_Interp *interp,
    const char *start,
    int numBytes,
    Tcl_Parse *parsePtr,
    int *termPtr)
{
    int nestingLevel = 1;	/* Braces nesting level */
    const char *src = start, *end;
    ...
    while (1) {
	...
	switch (*src) {
	case '{':
	    nestingLevel++;
	    break;
	case '}':
	    nestingLevel--;
	    if (nestingLevel == 0) {
		end = src;
		goto endOfWord;
	    }
	    break;
	case '\\':
	    /*
	     * Backslash-newline substitution: replace the backslash and
	     * newline with a space? or skip?
	     */
```

Hmm, I genuinely can't reconstruct the code from memory precisely. Let me instead recall the documented behavior from the Tcl 8.6 man page `Tcl(n)`, which I have read. The section is "COMMANDS" → "Words" → numbered rules? No... The man page structure:

"--- DETAILS ---

1. [Script] ...
2. [Command] ...
...

--- WORDS ---

--- COMMENTS ---

--- BACKSLASH SUBSTITUTION ---"

And the "WORDS" section says:

"Words are separated by unquoted white space.

Quotes: If the first character of a word is a double quote (") then the word is terminated by the next double quote character. ... 

Braces: If the first character of a word is an open brace ({) then the word ends at the matching close brace. Braces nest within the word. ... A semicolon, close bracket, or whitespace character (other than space) may be included in a braced word without quoting it. Backslash sequences can be included in a braced word, but they have no special meaning except for backslash-newline substitution as described below. (Other substitutions are never performed on the characters between the braces.) ... 

Backslash-newline: ... A backslash-newline sequence (backslash at the end of a line) is replaced by a space and a newline character. In other words, backslash-newline is substituted everywhere, including inside braces and quotes: the backslash itself is dropped and a space is inserted before the newline? ..."

Hmm hmm hmm. "Backslash-newline is substituted EVERY
