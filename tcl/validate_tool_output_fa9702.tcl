# abstraction-provenance: {"artifact_sha256": "cf1182c5bbae755cb8dd834da4077adc299e3b5b9bf8665b736d7a4d26d56e5a", "source_sha256": "fa9702cab516ee001c6aed000a02fb03a668ab1c12ea14c1aa138a197804ee10", "target_language": "tcl"}
# validate_tool_output.py — portiert nach tcl
# Quelle: python, OpenClaw@gateway1:skills/json-utils/scripts/validate_tool_output.py
# auch in: OpenClaw@gateway2:skills/json-utils/scripts/validate_tool_output.py
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# handle surrogate pairs
                    if {$cp >= 0xD800 && $cp <= 0xDBFF} {
                        # high surrogate; expect low surrogate next
                        if {[string range $s [expr {$pos+5}] [expr {$pos+5}]] eq "\\" &&
                            [string range $s [expr {$pos+6}] [expr {$pos+6}]] eq "u"} {
                            set hex2 [string range $s [expr {$pos+7}] [expr {$pos+10}]]
                            if {[string is xdigit -strict $hex2] && [string length $hex2] == 4} {
                                set cp2 [scan $hex2 %x]
                                if {$cp2 >= 0xDC00 && $cp2 <= 0xDFFF} {
                                    set cp [expr {0x10000 + (($cp - 0xD800) << 10) + ($cp2 - 0xDC00)}]
                                    incr pos 6
                                }
                            }
                        }
                    }
                    append out [format "%c" $cp]
                    incr pos 4
                }
                default {
                    fail "Invalid escape character '\\$esc' at position $pos"
                }
            }
            incr pos
        } else {
            append out $ch
            incr pos
        }
    }
    fail "Unterminated string"
}
```

Hmm wait, careful with the \u escape position arithmetic. Let me redo: when we see `\`, pos points at `\`. We incr pos → pos points at escape char (e.g., "u"). For "u": hex digits are at pos+1..pos+4. After processing, we should set pos to pos+4 (last hex digit), then the final `incr pos` moves past. Let me trace: pos at "u". hex = range s pos+1 .. pos+4. Then `incr pos 4` → pos now at last hex digit. Then after switch, `incr pos` → pos past last hex digit. Good.

For surrogate pairs: after first \uXXXX (pos at last hex digit of first escape), the next chars should be `\` at pos+1, `u` at pos+2, hex2 at pos+3..pos+6. Then set pos to pos+6 (last hex of second escape), then final incr. Let me adjust: 

At the point of handling "u": pos points at "u". First hex at pos+1..pos+4. If high surrogate: check `\` at pos+5, `u` at pos+6, hex2 at pos+7..pos+10. Then `incr pos 10` → pos at last hex digit of second escape; final `incr pos` → past. So:

```tcl
"u" {
    if {$pos + 4 >= $len} { fail ... }
    set hex [string range $s [expr {$pos+1}] [expr {$pos+4}]]
    ...
    set cp [scan $hex %x]
    if {$cp >= 0xD800 && $cp <= 0xDBFF && $pos + 10 < $len} {
        if {[string index $s [expr {$pos+5}]] eq "\\" && [string index $s [expr {$pos+6}]] eq "u"} {
            set hex2 [string range $s [expr {$pos+7}] [expr {$pos+10}]]
            if {[string is xdigit -strict $hex2] && [string length $hex2] == 4} {
                set cp2 [scan $hex2 %x]
                if {$cp2 >= 0xDC00 && $cp2 <= 0xDFFF} {
                    set cp [expr {0x10000 + (($cp - 0xD800) * 0x400) + ($cp2 - 0xDC00)}]
                    incr pos 10
                }
            }
        }
    }
    append out [format %c $cp]
    incr pos 4
}
```

Wait, but if surrogate pair handled, we incr pos 10 then incr pos 4 → total 14 from "u" position: "u" + 4 hex + "\" + "u" + 4 hex = 1+4+1+1+4 = 11 chars; from pos at "u", we need to end at pos+10 (last hex of second) then final incr → pos+11. incr pos 10 then incr pos 4 = pos+14. That's wrong! Let me recompute.

pos points at "u" (index of 'u'). Characters: s[pos]='u', s[pos+1..pos+4]=hex1
