# abstraction-provenance: {"artifact_sha256": "6cb07707ecbb5ee42e7b7b36eaa7e2111a49773a1a622d90f08cb8c73c20e435", "source_sha256": "dea72591cf00197f6909044b996e373f7d35b510ac1c44edf22285ba967c1b4c", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.js
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

...` — balanced.

OK so a braced string works. But there's a risk I miscounted somewhere. Alternative safer approach: build the string via `set htmlContent {...}` — same thing. Or use here-doc style with quotes? Tcl doesn't have here-docs. Another approach: read from stdin? No.

Alternative: Use a braced string but verify balance. I did verify. Alternatively, I could split the content into multiple braced parts and concatenate, but that doesn't help with balance.

Another alternative: escape the content and use double quotes — but then I'd need to escape `$`, `[`, `\`, and `"` — many occurrences, error-prone.

Braces it is. But one concern: the `${...}` sequences — in braced strings, `$` is literal, `{` counted. `${esc(k)}` — `{` and `}` balanced. Fine.

Wait, actually there's one more potential gotcha: In a braced word, if the content contains an unmatched `{`... I've verified balance. But let me also double-check the JSON meta block and the `<script>` tag content once more, and the `T` object:

```
const T = {
 title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},
 sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
 hOpen:{de:"Öffnen oder neu",en:"Open or new"},
 pass:{de:"Passphrase",en:"Passphrase"},
 file:{de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},
 blob:{de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},
 open:{de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},
 neu:{de:"Neuer leerer Vault",en:"New empty vault"},
 hEdit:{de:"Inhalt",en:"Content"},
 newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},
 addProv:{de:"+ Anbieter",en:"+ Provider"},
 hSave:{de:"Speichern / Export",en:"Save / Export"},
 enc:{de:"Verschlüsseln",en:"Encrypt"},
 dl:{de:"Als .svpb herunterladen",en:"Download as .svpb"},
 exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
 result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
 foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
 needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},
 noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
 bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
 opened:{de:"Geöffnet.",en:"Opened."},
 created:{de:"Neuer Vault angelegt.",en:"New vault created."},
 encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
 needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},
 field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},
 addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},
 newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}
};
```

Each line has balanced `{...}` pairs, and the outer `{` ... `}`. Balanced. 

Now — the Tcl script structure:

```tcl
#!/usr/bin/env tclsh
# 1781743218784_...js — portiert nach Tcl
# Quelle: javascript, ...
# Erzeugt: ...

# Prüfe Aufrufparameter
if {$::argc != 1} {
    puts stderr "Aufruf: $::argv0 <Ausgabedatei>"
    exit 1
}

set outputPath [lindex $::argv 0]

# HTML-Inhalt
set htmlContent {...}

# Versuche, die HTML-Datei zu schreiben
if {[catch {
