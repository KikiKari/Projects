# abstraction-provenance: {"artifact_sha256": "2fffaad956fcb6df324f211a1d1e9066809efd6051dd0eef834e22bb2eabba67", "source_sha256": "40cff9f4538e17cd92efafc7e2625a45323534167210243803856c5829017ab8", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_7a4034_cde237.cpp — portiert nach tcl
# Quelle: cpp, Projects@abstractions:cpp/1781743218784_0122af_023e80_016765_04d26f_007e63_7a4034_cde237.cpp
# Erzeugt: 2026-12-14 durch ABSTRACTIONS_MANAGER.py

wait no — "Klartext-JSON exportieren", "Ergebnis (zum Kopieren/Speichern)", "Falsche Passphrase oder ungültiger Vault", "Geöffnet.", "Neuer Vault angelegt.", "Verschlüsselt — unten kopieren oder herunterladen.", "Erst öffnen/anlegen.", "neues Feld", "Wert", "✕", "Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar." Also "DE/EN nach Browsersprache", "verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2)". Also "Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren."

Bytes: Ö=C3 96, ü=C3 BC, ä=C3 A4, …=E2 80 A6, —=E2 80 94, ✕=E2 9C 95, „"? none. All these bytes (C3, 96, BC, A4, E2, 80, A6, 94, 9C, 95) are defined in cp1252. So the round-trip trick would work even on cp1252 systems. But it's obscure. Is it worth it? The instructions say "Verwende die Mittel der Zielsprache statt einer woertlichen Abschrift. Wo eine Bibliothek fehlt, loese es mit Bordmitteln der Zielsprache." It doesn't demand extreme robustness. 

I think the cleanest idiomatic approach:

```tcl
#!/usr/bin/env tclsh
if {$argc != 1} { ... }
set outputPath [lindex $argv 0]
set htmlContent {...}
# write
```

And for writing, use `open $outputPath w` with `fconfigure $fh -translation binary -encoding utf-8`? Hmm — `-translation binary`? Let me get fconfigure semantics right:

- `fconfigure $chan -translation binary` — sets both directions to binary (no EOL translation). Additionally, per docs: "The value binary ... also sets the channel's encoding to binary"? Let me recall the actual man text:

From Tcl `fconfigure` man (Tcl 8.6):

> -translation value
> ...
> auto, binary, lf, cr, crlf
> ...
> binary: This is equivalent to `-translation lf`? 

No. I'm quite sure the man says: "If the value is binary then no translation is done... In addition, the encoding is set to binary." Hmm, actually I now recall clearly from the `redefinition` in `fconfigure` docs:

> "binary — Shorthand: sets both -translation and -encoding to binary? "

Hmm. Let me look at it from the `chan` man page (Tcl 8.6 `chan configure`):

> -translation ... "The value binary is a shorthand for `-translation binary`? "

OK, I'll settle this from memory of the actual source: In Tcl, `Tcl_SetChannelOption` for "-translation" with value "binary" sets both translation modes to TCL_TRANSLATE_AUTO? No... From tclIO.c: translation "binary" sets `TCL_TRANSLATE_LF`? Hmm no.

Actually here's the real text from the fconfigure man page (I've read it many times):

> **-translation** *value* ... In addition, ... "binary" ... 

Let me recall from `tclsh` behavior: `open file w` then `fconfigure $ch -translation binary` then `puts $ch "a\nb"` writes "a\nb" with no CR on Windows. And encoding: I believe the man page says: "binary: ... This also sets the -encoding to binary." Hmm — I genuinely think there's a note: "The value binary is a shorthand for `-translation binary` which also sets the encoding to binary (iso8859-1)."

Yes! From the man page: "binary — ... sets the translation to binary and the encoding to binary." I'm fairly confident: "If the value is binary, ... the encoding is also set to binary." Hmm, but then `chan configure $ch -encoding utf-8` after would override.

To be safe and explicit, I'll do:

```tcl
set fh [open $outputPath w]
fconfigure $fh -translation binary -encoding utf-8
```

Wait, but if `-translation binary` sets encoding to binary, then the subsequent `-encoding utf-8` in the same `fconfigure` call —
