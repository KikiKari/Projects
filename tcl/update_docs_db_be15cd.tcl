# abstraction-provenance: {"artifact_sha256": "bd5fdff8e1ce8baa7c142f7106793962de3e4194043dd8145d1e7071abb3701e", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "tcl"}
# update_docs_db.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

binary format iiii ... 
```

Hmm, `binary format i` with values > 2^31 — truncation concern again. Safer: format each byte manually:

```tcl
    set out {}
    foreach v [list $A $B $C $D] {
        append out [format %08x $v]
    }
```

Wait, but that's big-endian per word; MD5 output is little-endian per word: the digest is A in little-endian byte order. So hex of A little-endian = reverse bytes of %08x. So:

```tcl
    set out {}
    foreach v [list $A $B $C $D] {
        set h [format %08x $v]
        append out [string range $h 6 7][string range $h 4 5][string range $h 2 3][string range $h 0 1]
    }
    return $out
```

That gives the standard MD5 hex digest. Let me double check with a known vector: MD5("") = d41d8cd98f00b204e9800998ecf8427e. A=0x67452301 → little-endian hex: 01 23 45 67 → "01234567". B=0xefcdab89 → "89abcdef". C=0x98badcfe → "fedcba98". D=0x10325476 → "76543210". Concatenated: "0123456789abcdeffedcba9876543210". Yes, that's the standard initial-state little-endian representation. Correct.

MD5("abc") should be 900150983cd24fb0d6963f7d28e17f72. I'll trust the algorithm.

Now, `format %08x $v` — v is positive < 2^32, format %x handles up to wide. Good.

Also note: `append data \x80` — in Tcl, `\x80` in a double-quoted... in a braced or quoted argument, `\x80` is a byte escape producing byte 0x80. In `append data \x80` — the word `\x80` is the single byte 0x80. Good. But careful: `\x80` followed by other chars could parse more hex digits? `\x` takes up to two hex digits. `\x80` = byte 128. Good.

Padding loop: `while {[string length $data] % 64 != 56}` — appending zeros. Note: if len % 64 == 56 after appending 0x80... e.g., original len ≡ 55 mod 64 → after 0x80, len ≡ 56 → loop doesn't execute → append length. Correct per MD5 spec.

But wait — appending `\x00` bytes: `append data \x00` — hmm, `\x00` is a byte with value 0, which in Tcl strings is fine (Tcl strings are counted, not null-terminated). Good.

Performance: for large files this pure-Tcl MD5 is slow, but acceptable.

Actually, hold on. Should I even implement MD5 in pure Tcl, or use `package require md5`? Tcllib's md5 package might not be installed. The rule says "Wo eine Bibliothek fehlt, loese es mit Bordmitteln der Zielsprache" — where a library is missing, solve with built-in means. Since I can't know if Tcllib is present, implementing MD5 in pure Tcl is the safe, self-contained choice. I'll do that.

For SQLite: `package require sqlite3` — this is the standard Tcl SQLite binding. There's no pure-Tcl alternative. I'll use it. Hmm, but what if it's not installed? Then the script fails. But there's genuinely no way to do SQLite in pure Tcl reasonably. The Tcl SQLite extension is the "Mittel der Zielsprache" for SQLite. I'll use it.

Now the rest of the port:

**word_count**: Python `text.split()` splits on arbitrary whitespace (spaces, tabs, newlines) and counts tokens. Tcl: read file, decode... Python reads with encoding='utf-8', errors='ignore'. Tcl: `open $path r`, `fconfigure -encoding utf-8`... Tcl's utf-8 decoding of invalid sequences: Tcl replaces invalid sequences with U+FFFD or falls back? Tcl's UTF decoding is lenient — invalid bytes typically get converted to the replacement char or treated as latin-1 depending. Close enough to errors='ignore'.

Word splitting:
