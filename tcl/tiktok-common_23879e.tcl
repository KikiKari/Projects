# abstraction-provenance: {"artifact_sha256": "621571b8f50eee0ed5548399f281d827a3111cecd2969adc256b890c85cee5c2", "source_sha256": "23879e22856f8bcfb0ddda7c9b1d7b0d7f3af474cea8620c1f7c10511ef03ed5", "target_language": "tcl"}
# tiktok-common.js — portiert nach tcl
# Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.js
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

Wait, but what if abs is applied to NaN — does `expr {abs(nan)}` error? `abs` is a math function; abs(NaN) → NaN probably. Then `NaN < c` → 0. Should be OK. But there is a subtlety: Tcl 8.6 might raise an error on NaN in expr? I don't think so.

Actually, safer approach avoiding NaN/Inf in expr entirely: since I parse strings, I can validate with a regex for plain decimal numbers, which excludes "inf"/"nan":

JS Number accepts: decimal integer/float with optional sign, exponent; "Infinity"; hex/binary/octal prefixes; whitespace around. Env vars realistically: decimal.

Let me define ToFiniteNumber using regex:

```tcl
proc ::tiktok::common::ToFiniteNumber {value} {
    # Approximates JS Number(): surrounding whitespace ignored, "" -> 0,
    # returns "" when the value is not a finite number.
    set s [string trim $value]
    if {$s eq ""} {return 0.0}
    if {![regexp {^[+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?$} $s]} {
        # also allow hex/octal/binary spellings like JS Number()? JS accepts 0x, 0o, 0b
        if {[regexp {^0[xX][0-9a-fA-F]+$} $s]} { set s [expr ...]}
        return ""
    }
    set x [expr {double($s)}]
    if {abs($x) >= 1.7976931348623157e308} { return "" }  ;# overflowed to Inf
    return $x
}
```

Wait but `double($s)` — if the regex matched, $s is a valid decimal literal; double() parses it. If it overflows (1e400), strtod → Inf, abs → Inf >= max → "". Good, no NaN generated. 

But hold on — `expr {double("1e400")}` → Inf. Then `abs($x)` in expr: `expr {abs(Inf) >= 1.79...}` → Inf >= max → 1 → return "". OK, Inf in comparisons works fine (only NaN is problematic, and we never create it).

Also JS accepts "Infinity" → Infinity (non-finite). My regex rejects "Infinity" → "" → invalid → throws. JS: Number("Infinity")=Infinity, isFinite false → throws too. Same outcome. 

What about hex: JS Number("0x10") = 16 (finite). My code would return "" → throw. Edge case; unlikely env var. I could add hex support for faithfulness. Let me add: if matches `^[+-]?0[xX][0-9a-fA-F]+$` → compute via expr 0x... Hmm, `expr {0x10}` works in Tcl. And `+0x10`? Tcl expr doesn't accept leading + on hex? Actually `expr {+0x10}` — hmm. I can handle sign manually. Meh — I'll add it for completeness, it's cheap:

```tcl
if {[regexp {^([+-]?)0[xX]([0-9a-fA-F]+)$} $s -> sign hexdigits]} {
    set x [expr {0x$hexdigits}]
    if {$sign eq "-"} {set x [expr {-$x}]}
    return [expr {double($x)}]
}
```

Wait `expr {0x$hexdigits}` — substitution inside braces? `expr {0x$hexdigits}` — expr does variable substitution on the braced script? Yes, expr substitutes $var inside braces before evaluating. So `expr {0x$hexdigits}` evaluates "0xA" as hex literal → 10. Good. But hexdigits could be huge → integer overflow? Tcl integers are 64-bit wide; "0xFFFFFFFFFFFFFFFFF" overflow → error? `expr {0xFFFFFFFFFFFFFFFFFF}` → error "integer value too large"? Hmm, in Tcl 8.6, hex literals exceeding 64 bits raise error. I'd need catch. Meh. Wrap in catch → return "" on error. Actually simpler: skip hex support — but rule 3 says preserve behavior... The realistic domain of these env vars is decimal loads. I'll include hex handling with catch for robustness.

Actually — hold on. Let me reconsider. Is it worth it? `Number(env.TIKTOK_TEST_LOAD_PER_CPU)` — someone setting it to "0x1" would be perverse. But to be
