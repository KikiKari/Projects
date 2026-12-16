# abstraction-provenance: {"artifact_sha256": "b1568d9d08cb55593b2b22b9acf995c4de0a6b04b45c7b0813abc5e588a9006d", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "tcl"}
# websearch-crawl.sh — portiert nach tcl
# Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
# auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

"string". Good, tags disambiguate.

Edge: what if the top-level response isn't an object (e.g., error string)? `lindex $obj 0] ne "object"` → default. Good.

Now the serializer for pretty-printing (jq '.'):

```tcl
proc json::dump {data {indent 0}} {
    ...produce pretty JSON with 2-space indent like jq
}
```

jq default indent is 2 spaces. Let me implement:

```tcl
proc json::dump {data {level 0}} {
    set tag [lindex $data 0]
    switch -- $tag {
        null { return "null" }
        bool { return [expr {[lindex $data 1] ? "true" : "false"}] }
        number { return [lindex $data 1] }
        string { return [json::quote [lindex $data 1]] }
        array {
            set items [lindex $data 1]
            if {[llength $items] == 0} { return "\[\]" }
            set pad [string repeat "  " [expr {$level + 1}]]
            set endpad [string repeat "  " $level]
            set parts {}
            foreach it $items {
                lappend parts "$pad[json::dump $it [expr {$level + 1}]]"
            }
            return "\[[join $parts ",\n"]\n$endpad\]"
        }
        object {
            set d [lindex $data 1]
            if {[llength $d] == 0} { return "\{\}" }
            set pad [string repeat "  " [expr {$level + 1}]]
            set endpad [string repeat "  " $level]
            set parts {}
            dict for {k v} $d {
                lappend parts "$pad[json::quote $k]: [json::dump $v [expr {$level + 1}]]"
            }
            return "\{[join $parts ",\n"]\n$endpad\}"
        }
    }
    error "interner Fehler: unbekannter JSON-Typ '$tag'"
}
```

Careful with `\[` and `\]` and `\{` `\}` in Tcl strings: `"\[\]"` → "[]" fine. `"\{"` → "{".

quote proc:

```tcl
proc json::quote {s} {
    set out "\""
    foreach ch [split $s ""] {
        switch -- $ch {
            "\"" { append out "\\\"" }
            "\\" { append out "\\\\" }
            "\b" { append out "\\b" }
            "\f" { append out "\\f" }
            "\n" { append out "\\n" }
            "\r" { append out "\\r" }
            "\t" { append out "\\t" }
            default {
                if {[scan $ch %c] < 0x20} {
                    append out [format "\\u%04x" [scan $ch %c]]
                } else {
                    append out $ch
                }
            }
        }
    }
    return $out
}
```

Hmm, `scan $ch %c` — scan with %c on a single char returns its code point. If ch is empty? split never yields empty. OK. But `scan` returns empty string on failure? `scan "a" %c` → 97. Fine. But careful: scan %c with a character — works.

Wait, `foreach ch [split $s ""]` — splits into chars. OK.

Also `switch -- $ch` with `"\b"` etc. — `"\b"` is backspace char. OK.

Now, HTTP. Use `::http::geturl`:

```tcl
package require http
# HTTPS benötigt das tls-Paket
if {![catch {package require tls} err]} {
    ::http::register https 443 ::tls::socket
}
```

Hmm, but if tls missing, https calls fail. Should we then fall back to... nothing. Just let it error with a message. Actually, maybe wrap the whole HTTP call in a helper `httpRequest` that catches errors and reports. Let me think about what the shell does: `curl -s` — silent, fails silently (exit code non-zero but script continues with empty response; then jq on empty → CRAWL_ID empty → error path). Hmm: if curl fails (network error), CRAWL_RESPONSE is empty, jq -r '.id // empty' on empty input → empty (jq errors on empty input actually: "jq: error (at <stdin>:0): ... no input"? Actually `echo "" | jq -
