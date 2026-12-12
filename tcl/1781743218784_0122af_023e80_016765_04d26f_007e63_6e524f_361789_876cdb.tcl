# abstraction-provenance: {"artifact_sha256": "64d275f570957b2278f9e8da7627a78cb0af837e0ec80153140036921ccd7f84", "source_sha256": "876cdba9f1f60067dc794ecd9e9f39509b26bee752a3f4e410f1205dfd31607e", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_361789.py — portiert nach tcl
# Quelle: python, Projects@abstractions:python/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_361789.py
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

ABSTRACTIONS_MANAGER.py". Hmm, let me keep it simple and mirror the structure with the top-most hop replaced. Actually the cleanest faithful approach: retain all four chain comments, updating the first (python) line to note the port to Tcl. But those comments describe the python file itself ("portiert nach python"). In the Tcl file, they'd describe lineage. I think preserving the whole chain as-is plus new lines is the most "sinngemäß" — it documents provenance. Let me structure:

```
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_361789.py — portiert nach Tcl 8.6
# Quelle: python, Projects@abstractions:python/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_361789.py
# Erzeugt: durch ABSTRACTIONS_MANAGER.py
#
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f.js — portiert nach python
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f.js
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py
# ... (chain)
```

That's fine but verbose. I'll include the chain similar to the original since the original also carried the chain. OK.

Now the Tcl code. Careful about `puts stderr {Aufruf: $0 <Ausgabedatei>}` — braces keep `$0` literal. 

Also argument handling: Python `sys.argv` includes script name; `len(sys.argv) != 2` means not exactly one arg. Tcl: `llength $argv != 1`. Note: Tcl's argv is a list; if a user passes weird args with spaces it could mis-split, but standard behavior is fine.

Also: Python's `main()` returns int, `sys.exit(main())`. Tcl: `exit [main $::argv]`.

Structure:

```tcl
#!/usr/bin/env tclsh

# HTML-Inhalt
set HTML_CONTENT {<!DOCTYPE html>
... (full content) ...
</html>}

proc main {argv} {
    # Prüfe Aufrufparameter
    if {[llength $argv] != 1} {
        puts stderr {Aufruf: $0 <Ausgabedatei>}
        return 1
    }

    set output_path [lindex $argv 0]

    # Versuche, die HTML-Datei zu schreiben
    if {[catch {
        set handle [open $output_path w]
        fconfigure $handle -encoding utf-8 -translation lf
        puts -nonewline $handle $::HTML_CONTENT
        close $handle
    }]} {
        puts stderr "Fehler beim Schreiben der Datei $output_path"
        return 1
    }

    return 0
}

exit [main $::argv]
```

Wait — but Python writes with encoding utf-8 and default newline translation (os.linesep on that platform; on Linux "\n" unchanged). `-translation lf` matches Linux behavior. Good enough; arguably `-translation binary` with encoding? No, keep lf.

Should I guard `exit [main ...]` with `info script` check to mirror `__main__`? When run as script, execute. If someone sources it, sourcing would exit — differs from Python where import wouldn't run. But the task says preserve behavior of the script when executed. Simpler is better here; typical ports do direct call. However, to be a bit more faithful I can do:

```tcl
if {$::argv0 eq [info script]} {
    exit [main $::argv]
}
```

Hmm — but with `#!/usr/bin/env tclsh` and execution `./script.tcl out.html`, argv0 = full path used by kernel; info script = same path. If invoked `tclsh script.tcl out.html`, argv0="script.tcl", info script="script.tcl" — equal. If run via `env tclsh`, fine. But edge: `tclsh ./x.tcl` vs info script returns "./x.tcl"? argv0 also "./x.tcl". OK equal.

But if someone runs `tclsh < port
