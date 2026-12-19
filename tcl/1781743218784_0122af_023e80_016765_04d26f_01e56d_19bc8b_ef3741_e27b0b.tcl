# abstraction-provenance: {"artifact_sha256": "9a7810b3bbdb6e2a06de37797f0362c20e918ff791c478ea553e15bef8e9883a", "source_sha256": "e27b0b4efcdf2f61d5e498e829d95caf6913ca91741da8c333b04fc13612c29a", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.raku — portiert nach tcl
# Quelle: perl6, Projects@abstractions:perl6/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.raku
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

string will not include the newline of the last line." I'm confident enough. Also, even if it did include a trailing newline, the difference would be one byte at EOF — but let's match `spurt` semantics with the chomped version, which is the standard understanding.

Actually, let me settle this: Raku's `q:to` — from the official docs (doc.raku.org/language/syntax#Heredocs): "To compile a heredoc ... the terminating string must be on its own line ... The value ... does not include the final newline." Hmm, I recall the phrase "the final newline is removed" from S02? Let me think about `q:to` vs `qq:to`. Both behave the same regarding newlines: content lines joined with newlines, no trailing newline.

Example from Raku docs:

```raku
say q:to/END/;
    ab
    cd
    END
```
prints "ab\ncd". Yes, no trailing newline. Good.

So Tcl: `puts -nonewline $f $htmlContent`.

Now write the Tcl script:

```tcl
#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "564fe41fbf352f134369f2a45b0ba09bb0ac693ad4c19af3d2715a2fe5b431f6", "source_sha256": "0f9fb2135af36553a11ba69177b8308c7977e37f7435d7bbe28a2dd8d36b60cb", "target_language": "perl6"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.pl — portiert nach perl6
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.pl
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_ef3741.ps1 — portiert nach Raku
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b.ps1
# Erzeugt: 2026-11-15 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if {[llength $argv] != 1} {
    puts stderr "Aufruf: $argv0 <Ausgabedatei>"
    exit 1
}

set outputPath [lindex $argv 0]

# HTML-Inhalt
set htmlContent {...}
```

Wait — the comment lines contain `{"artifact_sha256": ...}` — braces in comments are fine (comments are ignored). But careful: comment lines with unmatched braces are fine since comments run to end of line and `#` starts a comment only where a command is expected... Actually in Tcl, `#` begins a comment only at the start of a command (or after `;` or newline in command position). At the start of a line, `#` begins a comment to end of line — braces inside comments are ignored. Good.

But wait — the provenance comment contains `{"artifact_sha256": "..."}` — balanced braces anyway, and it's in a comment, so irrelevant.

Now the big braced string. I must reproduce the HTML content exactly. Let me now carefully transcribe the content from the source, preserving every line.

The content (between `q:to/HTML_CONTENT/;` and `HTML_CONTENT` terminator):

```
<!DOCTYPE html>
<script type="application/json" id="cowork-artifact-meta">
{
  "name": "Secret Vault Public",
  "schemaVersion": 1,
  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/
