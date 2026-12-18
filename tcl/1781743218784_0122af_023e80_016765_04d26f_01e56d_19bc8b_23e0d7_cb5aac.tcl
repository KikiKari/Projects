# abstraction-provenance: {"artifact_sha256": "99c800fc4b28dfadfb3aa3f18973133aa90db8f35876b4eac6311b29db83a9be", "source_sha256": "5371fcc8cab3b413aa65a7184008837cef1b4659e7e7ce1008234ff93b27a7b8", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_23e0d7_cb5aac.sh — portiert nach tcl
# Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_23e0d7_cb5aac.sh
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

wait, the shell script:

```bash
if ! cat > "$outputPath" <<'HTML'
...
HTML
then
    printf 'Fehler beim Schreiben der Datei %s\n' "$outputPath" >&2
    exit 1
fi
```

So if `cat` fails (e.g., can't open file for writing), print error to stderr and exit 1. In Tcl:

```tcl
if {[catch {
    set chan [open $outputPath w]
    puts -nonewline $chan $html
    close $chan
} err opts] != 0} {
    puts stderr "Fehler beim Schreiben der Datei $outputPath"
    exit 1
}
```

Hmm, but if `open` succeeds and `close` fails... edge cases. Also if open fails, we should close nothing. The catch handles it. But if an error occurs mid-write, the channel stays open — process exits anyway, so OS closes it. Fine.

Also `set -euo pipefail` — in Tcl, errors propagate naturally; unhandled error → nonzero exit. Fine.

Now the usage message: `printf 'Aufruf: %s <Ausgabedatei>\n' "$(basename "$0")"` — basename of script. In Tcl: `[file tail [info script]]` — but when run via tclsh with a path, `[info script]` gives the script path. Alternatively `$argv0` gives the script name as invoked. `file tail $argv0` is the standard way. Let me use `file tail $argv0`.

Actually, `info script` returns the path of the script being evaluated, which equals `$argv0` when run as main script. `file tail $argv0` is fine. But if someone runs `echo '...' | tclsh`? Not our concern.

Hmm, one subtlety: `basename "$0"` in shell gives the script name. `file tail $argv0` gives the same. Good.

Now the comments: The shell script has provenance comments. Rule 5 says comments should be carried over in the language of the original (German here, mixed). I'll keep them, adapting mentions: "portiert nach Tcl 8.6" etc. Actually the comments describe the porting history. I should keep them sensibly. The original comments:

```
# abstraction-provenance: {...}
# 178174...ps1 — portiert nach shell
# Quelle: powershell, Projects@abstractions:powershell/...ps1
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py
```

and

```
# 178174...pl — portiert nach bash
# Quelle: perl5, ...
# Erzeugt: 2026-11-16 durch ABSTRACTIONS_MANAGER.py
```

I'll keep these comments as-is (they're provenance metadata), maybe adjust "portiert nach shell/bash" lines to reflect... Hmm, rule 5: "Kommentare uebernimmst du sinngemaess in der Sprache des Originals" — carry over comments appropriately. I'll keep them verbatim since they're metadata. Maybe I should keep them exactly. I'll keep them.

Now, the big question: how to embed the HTML content in Tcl safely. Options:

1. Brace-quoted string: works if braces balanced and no weird stuff. Verified balanced above. But I should double-check brace balance very carefully, because a single unbalanced brace breaks the script.

2. Use `puts` with many lines? No, one big brace block is fine.

Let me re-scan the content for `{` and `}` occurrences meticulously, line by line.

Content lines:

1. `<!DOCTYPE html>` — no braces.
2. `<script type="application/json" id="cowork-artifact-meta">` — no.
3. `{` — +1 (depth 1)
4. `  "name": "Secret Vault Public",` — no.
5. `  "schemaVersion": 1,` — no.
6. `  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",` — no braces.
7. `  "mcpTools": [],` — no braces
