# abstraction-provenance: {"artifact_sha256": "8b3aa3630db87dcabfba3af8bd0ef495dafbac25d066025306e85f30bcf1ee43", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "tcl"}
# tavily_search.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
# auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
# Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

` with 0x1F600 prints emoji fine in most 8.6 builds. Fine either way.)

Simplify: `append out [format %c $cp]` for all cp; no special utf8 needed since Tcl handles unicode chars natively. For surrogate handling, just combine and format %c.

json_parse_number:

```tcl
proc json_parse_number {data _pos} {
    upvar 1 $_pos pos
    if {[regexp -start $pos -- {\s*-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?} $data m]} { ... }
}
```

Careful: `regexp -start` with `^`? Use pattern without anchors and match at start pos: `regexp -start $pos -- {---?[0-9]} $data m` — with -start, the match must begin at or after start; regexp finds leftmost match, which would be at pos if number present (since regexp finds earliest match). But `\s*` at pattern start could consume leading ws — I've already skipped ws. Use pattern `-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?` and match with `regexp -start $pos -- $pattern $data m`; but the leftmost-match semantics: if data at pos isn't a number, regexp could match a number further along — that'd be wrong. Guard: after match, check `[expr {$matchStartIdx == $pos}]`? Simpler: examine char by char.

Simplest robust approach: use regexp anchored to pos by slicing: `set s [string range $data $pos end]` then `regexp -- {-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?} $s m` — leftmost match of this pattern on s: pattern starts with optional `-`; if s starts with other junk, the pattern can't match at offset 0, but could match later — e.g., s = "abc-12..." would match "-12". That would be wrong, but such input is invalid JSON anyway and would only occur on malformed input; still, better to validate: check first char is `-` or digit. Do:

```tcl
proc json_parse_number {data _pos} {
    upvar 1 $_pos pos
    set s [string range $data $pos end]
    if {![regexp -- {-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?} $s m]} {
        error "invalid JSON value"
    }
    incr pos [string length $m]
    return [list number $m]
}
```

Since we only call this when first char is `-` or digit (checked by caller dispatch), matching will start at 0. Good. Also validate number format? Keep as-is; light validation: `string is double`? JSON numbers are Tcl-valid doubles mostly (except leading zeros handled by pattern). Fine.

json_parse_literal:

```tcl
proc json_parse_literal {data _pos word tag} {
    upvar 1 $_pos pos
    set n [string length $word]
    if {[string range $data $pos [expr {$pos+$n-1}]] eq $word} {
        incr pos $n
        if {$tag eq "null"} { return {null} }
        return [list boolean $tag]
    }
    error "invalid JSON literal"
}
```

Wait — I pass tag as "1"/"0" for booleans. Let me restructure: pass `result` directly: `json_parse_literal $data pos true [list boolean 1]` and for null pass `[list null]`... but `return [list null]` → `{null}` is a one-element list "null". And `return $result`. OK:

```tcl
proc json_parse_literal {data _pos word result} {
    upvar 1 $_pos pos
    set n [string length $word]
    if {[string range $data $pos [expr {$pos+$n-1}]] eq $word} {
        incr pos $n
        return $result
    }
    error "invalid JSON literal at position $pos"
}
```

Caller: `t { json_parse_literal $data pos true {boolean 1} }` etc.

json_parse_array:

```tcl
proc json_parse_array {data _pos} {
    upvar 1 $_pos pos
    incr pos ;
