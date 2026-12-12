# abstraction-provenance: {"artifact_sha256": "2dfaf0d5051ee04184440f8ae93084290f624b3f0ee0817b5e903758afe668b6", "source_sha256": "89312486f85bee99fc6e66e4695bdadc341240a28fd312bb8444866432657175", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_762e02.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_762e02.js
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

then `;` — this would be a JS syntax error because `replace(` never closes...

Wait, let me recount the parens in the raw source text:

`function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]);}`

Parens: `esc(` 1 → `)` closes. `(` before `s==null` → `)` after `String(s)`: `String(` `)` — balanced; `(s==null?"":String(s))` — balanced pair. `.replace(` — open P1. `c=>(` — open P2. `{...}` object. `[c]`. `)` — closes P2. Then `;` — but P1 still open! Then `}` — closes the function brace... but P1 unclosed → JS syntax error!

Hmm wait, maybe I miscounted. Let me look at the exact text again from the problem:

```js
function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]);}
```

Hmm: `.replace(` ... `c=>(` ... `}` `[c]` `)` `;` `}`.

Count `(`: esc( , ( s==null, String( , replace( , ( {...} [c] ) — that's 5 opens.
Count `)`: esc) — wait: `esc(s)` — 1st close. `String(s)` — 2nd close. `(s==null?"":String(s))` — 3rd close. Then `({...}[c])` — 4th close. Then `;}` — no more `)`.

Opens: `esc(`1, `(s==null`2, `String(`3, `replace(`4, `(`5. Closes: `s)`1, `s)`2, `)`3 after String(s)), `)`4... wait the text has `('...'...}[c]);` — only one `)` there, closing P5 (the innermost `(`). So `replace(` — P4 — is never closed! The statement would be `...replace(/[...]/g,c=>({...}[c])` — missing one `)`.

So the original file as given appears to have a syntax error in the embedded browser JS? Hmm, wait — maybe not. Let me look at the exact characters again in the source:

`function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]);}`

Yes — I count the same. It seems one `)` is missing (the intended code is `.replace(/[&<>"]/g,c=>({'&':...,'"':'&quot;'}[c]));` — with `))` before `;`). But the given file has `]))`? No: `'&quot;'}[c]);}` — that's `}`, `[c]`, `)`, `;`, `}`. Only one `)`.

Hmm OK — but wait. This is a string in the outer JS file (the node script). The node script itself must be valid JS for the port to be meaningful... but I'm porting the given file, and if the given file has a syntax error in a string, that doesn't matter — the string content is what gets written. Actually wait — it doesn't matter whether the embedded browser-JS is syntactically valid; what matters is the node script parses the template literal and writes the string to the file. The string content is literally what's between the backticks (after escape processing). So the HTML file written would contain that possibly-buggy browser JS. Not my problem — I port faithfully.

BUT it matters for my brace-balance check for Tcl braced strings: parens don't matter for Tcl braces! Only `{` `}`. So this line's paren issue is irrelevant for Tcl. Good.

Let me recount braces on that line: `function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]);}` — `{` after `esc(s)` → depth 1. `{'&':...}` → object braces balanced. `}` at end → depth 0. Balanced. 

Wait — the arrow function: `c
