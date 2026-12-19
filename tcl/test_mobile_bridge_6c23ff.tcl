# abstraction-provenance: {"artifact_sha256": "45e078a8c27dc8403d7b43d2a3d5b7f574fc7f99160345bcde084afd397c581e", "source_sha256": "6c23ff00768ce1330418c830e49267b41cc1b3cf0c85a0af4b35a0130c6bcc4f", "target_language": "tcl"}
# test_mobile_bridge.cjs — portiert nach tcl
# Quelle: javascript, Projects@TikTok-Live-Companion-iOS:plugin-source/scripts/test_mobile_bridge.cjs
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

$c
                set last $c
                set token ""
                incr i
                continue
            }
            ")" - "]" {
                set open [string map {")" "(" "]" "\["} $c]
                if {[llength $stack] == 0 || [lindex $stack end] ne $open} {
                    error "Syntax check failed: unbalanced '$c' in $filename"
                }
                set stack [lrange $stack 0 end-1]
                set last $c
                set token ""
                incr i
                continue
            }
            "}" {
                if {[llength $stack] > 0 && [lindex $stack end] eq "\$"} {
                    set stack [lrange $stack 0 end-1]
                    set mode template
                    incr i
                    continue
                }
                if {[llength $stack] == 0 || [lindex $stack end] ne "\{"} {
                    error "Syntax check failed: unbalanced '}' in $filename"
                }
                set stack [lrange $stack 0 end-1]
                set last "}"
                set token ""
                incr i
                continue
            }
            default {
                if {[jsIsIdentChar $c]} {
                    append token $c
                    set last $c
                } else {
                    set token ""
                    set last $c
                }
                incr i
                continue
            }
        }
```

Hmm wait, there's a subtlety: `}` closing a template substitution: after popping `\$` marker, mode becomes template. But `last`/`token` handling: in template mode we don't track last. Fine.

Also whitespace: `last` gets set to whitespace char — that's fine for the heuristic (we check `last` char class; whitespace is not ident char etc.). Actually in `jsRegexStart` we look at `last` and `token`. Let me define:

```tcl
proc jsIsIdentChar {c} {
    return [expr {[string is alnum -strict $c] || $c eq "_" || $c eq "\$"}]
}
```

Careful: `string is alnum -strict $c` with `$c` a single char; if `$c` is empty (index out of range), `-strict` returns 0. Good. But `$` in identifiers: `$` is valid in JS identifiers. But `$` also starts template substitution — only inside template mode. In normal mode, `$` is just an ident char. OK.

`jsRegexStart`: given last significant char and current token (identifier being built... wait, token accumulates ident chars; when we hit `/`, the token holds the identifier ending right before `/` if the previous chars were ident chars; but I reset token on every non-ident char. So at `/`, token = identifier immediately preceding (if any), else empty).

Hmm, but whitespace between identifier and `/`: `return /re/` → chars: r,e,t,u,r,n → token="return", then space → default branch: not ident → token="" ... oops, I reset token on whitespace. Then at `/`, token is empty and last is " ". That loses the keyword info. Fix: don't reset token on whitespace; only reset on non-whitespace non-ident chars. Let me restructure default branch:

```tcl
            default {
                if {[jsIsIdentChar $c]} {
                    append token $c
                } elseif {!{$c eq " " || $c eq "\t" || $c eq "\n" || $c eq "\r"}} {
                    set token ""
                }
                set last $c
                incr i
                continue
            }
```

Hmm, but `last` should be "last significant char" — including whitespace? For regex heuristic, we want the last non-whitespace char. Let me keep `last` as last non-whitespace char:

Actually simpler: keep `last` = previous character that is not whitespace (and not inside comments/strings). And `token` = identifier chars accumulated, only reset when a non-whitespace, non-ident char occurs.

Let me define jsRegexStart:

```tcl
# Heuristik: leitet ein '/' einen regulären Ausdruck ein (statt einer
# Division)? Das ist der Fall am Dateianfang, nach Operatoren und
# Klammern sowie nach Schlüsselwörtern wie "return".
proc jsRegexStart {last token} {
    if {[string length $token] > 0} {
        # Bezeichner/Schlüsselwort vor dem '/': nur nach bestimmten
        # Schlüsselwörtern beginnt ein regulärer Ausdruck.
        set keywords {return typeof instanceof of in new delete void
