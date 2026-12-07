# abstraction-provenance: {"artifact_sha256": "6149d04de8091f9bab79dba6c68c677d30bef37d1527d959a6c1258da58f226f", "source_sha256": "350fd4ae3dae24f071b9a147412ff5c34fa022bed811c7d970e47a45598812d6", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f5183.pl — portiert nach tcl
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_007e63_3f5183.pl
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

loss. Then convertto would produce garbage. But that's unlikely in our target environment.

Alternatively — the absolutely robust approach: read the script's own bytes? We could read `$argv0`/`$::tcl_interactive`? Hmm: we could re-read the script file itself as binary and extract the literal? Way too complex.

Alternative robust approach used commonly: `fconfigure stdout -encoding utf-8` etc. Actually here's another thought: we can write the output file by writing the *bytes*: if we assume the in-memory string equals script-bytes-under-system-encoding, then `encoding convertto [encoding system] $html` yields the original script bytes, which are UTF-8 of the HTML. So we could just write those bytes directly with `-translation binary`:

```tcl
set fh [open $output_path wb]
fconfigure $fh -translation binary
puts -nonewline $fh [encoding convertto [encoding system] $html]
```

Wait but if system encoding is utf-8, `encoding convertto utf-8 $html` = UTF-8 bytes of correct string = correct. If system is iso8859-1, convertto iso8859-1 of bytes-as-latin1-chars = original UTF-8 bytes = correct. So simply always writing `encoding convertto [encoding system] $html` as binary reproduces the original script bytes exactly! That's elegant and robust for single-byte encodings AND utf-8. For multi-byte encodings (cp932 etc.) it could fail, but for those Tcl also would have mangled the script at read time anyway beyond repair.

Hmm wait, one flaw: if system encoding is utf-8, fine. If system encoding is iso8859-1, fine. If cp1252: chars for undefined bytes? Reading file with cp1252: bytes 0x81 etc. → substituted (probably 0x3F or error?). Tcl's encoding tables: for undefined chars in decoding, Tcl substitutes... I think it maps to '?' or 0x1A. Then convertto cp1252 would give those back as '?' or \x1a → corruption. Does our content contain UTF-8 bytes in the 0x81,0x8D,0x8F,0x90,0x9D range? Let's check the non-ASCII characters used and their UTF-8 encodings:

- Ö = C3 96
- ö = C3 B6
- ü = C3 BC
- ä = C3 A4 (does ä appear? "als"? no. Hmm "Passphrase" no ä. Let me scan the original Perl: "Öffnen oder neu", "Passphrase", "Vault laden (Datei oder Base64 einfügen)", "…oder Base64 hier einfügen", "Öffnen / Entschlüsseln", "Neuer leerer Vault", "Inhalt", "Neuer Anbieter (Name)", "+ Anbieter", "Speichern / Export", "Verschlüsseln", "Als .svpb herunterladen", "Klartext-JSON exportieren", "Ergebnis (zum Kopieren/Speichern)", foot: "Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.", "Passphrase eingeben.", "Datei laden oder Base64 einfügen.", "Falsche Passphrase oder ungültiger Vault.", "Geöffnet.", "Neuer Vault angelegt.", "Verschlüsselt — unten kopieren oder herunterladen.", "Erst öffnen/anlegen.", "Feld", "Wert", "neues Feld", "Wert". Also JS strings with German again. And "–"? The en-dashes: "AES-256-GCM" hyphen ASCII. "— alles im Browser" em dash = E2 80 94. "…" = E2 80 A6. "✕" = E2 9C 95. "Öffnen" Ö=C3 96. "ö" in "herunterladen"? no ö... "Öffnen" has Ö. Any other ö? "öffnen"? "Erst öffnen/anlegen." — yes "ö"! Also " Münzwert"? no.

So ä: do we have any? "Passphrase" no. Hmm "Verschlüsselte" no ä. I don't see ä. But to be safe: ä = C3 A4.

Bytes used as continuation/lead: C3, E2, 80, 94, A6, 96, B6, BC, 9C 95, A4 (if ä).
