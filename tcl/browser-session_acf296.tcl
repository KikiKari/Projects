# abstraction-provenance: {"artifact_sha256": "49d9f62374649ee00991bff421ac7851cbd5e96bd3bbf9330ea4dac0dfbbb8f0", "source_sha256": "acf29634657ddc4b0dd7488e70f24c496bf7bd82883eecf4ebbed3a1486457cd", "target_language": "tcl"}
# browser-session.mjs — portiert nach tcl
# Quelle: javascript, Onboarding@main:scripts/browser-session.mjs
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

(key + GUID) geprüft werden —
    #  wir prüfen nur den Status, das reicht für CDP.)
    return $sock
}
```

Byte-wise reading of the HTTP header is slow-ish but small. OK. Better: read with buffering... it's fine.

Sending frames (client must mask):

```tcl
proc ws::send {sock data} {
    # data: beliebige Bytes (ISO-8859-1-safe transportieren!)
}
```

Careful: Tcl strings hold bytes >127 via internal representation; with `-encoding iso8859-1` on the channel, writing a string with chars 0-255 writes those bytes. `read` likewise maps bytes to chars 0-255. So I transport binary as iso8859-1 strings. Good. `binary scan`/`format` operate on the string bytes directly too.

```tcl
proc ws::mask {payload} {
    set m {}
    for {set i 0} {$i < 4} {incr i} { append m [binary format c [expr {int(rand()*256)}]] }
    set mbytes [binary scan $m c* mv]  ;# list of signed ints
    set pbytes [binary scan $payload c* pv]
    set out {}
    ...
}
```

Hmm `binary scan $payload c* pv` gives signed ints; XOR works on them; then `binary format c* $out`. OK:

```tcl
proc ws::Mask {payload} {
    set mask {}
    for {set i 0} {$i < 4} {incr i} { append mask [format %c [expr {int(rand()*256)}]] }
    binary scan $mask cu4 mk
    binary scan $payload cu* pf
    set out {}
    set n [llength $pf]
    for {set i 0} {$i < $n} {incr i} {
        lappend out [expr {[lindex $pf $i] ^ [lindex $mk [expr {$i % 4}]]}]
    }
    return [binary format c* $out]
}
```

`cu4` unsigned? `binary scan` supports `cu` (unsigned char) in 8.6? The `u` flag for binary scan/format was added in Tcl 8.6? Let me recall: `binary scan` supports `cu` since 8.6? Actually `cu1` etc. — the `u` modifier exists for `c` and `s`/`S`/`t` in binary — added in Tcl 8.6. Hmm, I believe `u` was added in 8.6 (TIP). Yes: "The u flag ... was added in Tcl 8.6" for `c`, `s`, `S`, `t`. OK safe. But to be extra safe I could use `c4` and mask with & 0xFF — simpler: use `c*` and then `expr {($x ^ $y) & 0xFF}`. Let me use `c*` with & 0xFF to be version-safe? 8.6 supports it. I'll use `c*` anyway and mask — harmless.

Actually for large payloads (screenshot base64 ~ a few hundred KB to MB) the per-byte loop in Tcl might be slowish but acceptable. But `Mask` on receive is not needed (server frames unmasked). Client sends are small (commands). Good.

Frame write:

```tcl
proc ws::WriteFrame {sock opcode payload} {
    set len [string length $payload]
    set hdr ""
    append hdr [binary format c [expr {$opcode | 0x80}]]
    if {$len < 126} {
        append hdr [binary format c [expr {$len | 0x80}]]
    } elseif {$len < 65536} {
        append hdr [binary format cu2 [expr {0x80|126} 126]] ...
```

Hmm let me be careful:

```tcl
    if {$len < 126} {
        append hdr [binary format c* [list [expr {$len | 0x80}]]]
    } elseif {$len < 65536} {
        append hdr [binary format c Su [list 126 $len]]
    } else {
        append hdr [binary format c Wu [list 127 $len]]
    }
    set masked [ws::Mask $payload]
    puts -nonewline $sock $hdr$masked
    flush $sock
```

Wait `binary format c Su [list 126 $len]` — `S` is big-endian 16-bit,
