# abstraction-provenance: {"artifact_sha256": "f636fcfad887b5b611d6ac15f464ae28a627f8232f632820f2485757b12f2433", "source_sha256": "90472d7a1880d5ff880725edd86eec7d6d13e9fd71154f4aba0ceefd74501302", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_1adec8.ps1 — portiert nach tcl
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_01e56d_1adec8.ps1
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });` — outer 1 pair, `if(nf){ ... }` 1 pair, `${CSS.escape(p)}` ×2 balanced ✓.

`document.getElementById("file").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };` — 2 pairs ✓.

`openBtn.onclick=async()=>{ ... };` — 4 pairs as analyzed ✓.

`newBtn.onclick=()=>{ ... };` — outer 1, `if(!pass.value){ ... return; }` 1, `VAULT={meta:{...},providers:{}}` 3 — total 5 pairs ✓.

`addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };` — 4 pairs ✓.

`encBtn.onclick=async()=>{ ... };` — 3 pairs ✓.

`dlBtn.onclick=()=>{ if(!result.value)return; try{ ... }catch(e){} };` — 4 pairs ✓.

`expBtn.onclick=()=>{ if(!VAULT)return; result.value=JSON.stringify(VAULT,null,2); };` — 1 pair ✓.

`</script>` `</body>` `</html>` — none.

Great, braces are balanced throughout. So a brace-quoted Tcl string works.

Now the Tcl script structure:

```tcl
#!/usr/bin/env tclsh
# 1781743218784_... — portiert nach Tcl 8.6
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_....pl
# Erzeugt: 2026-11-18 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if {$argc != 1} {
    puts stderr "Aufruf: [file tail $argv0] <Ausgabedatei>"
    exit 1
}

set outputPath [lindex $argv 0]

# HTML-Inhalt
set htmlContent {...}

# Versuche, die HTML-Datei zu schreiben
if {[catch {
    set fh [open $outputPath w]
    fconfigure $fh -encoding utf-8
    puts -nonewline $fh $htmlContent
    close $fh
} err]} {
    puts stderr "Fehler beim Schreiben der Datei $outputPath"
    exit 1
}
```

Wait — the PowerShell uses `Write-Error "Aufruf: $($MyInvocation.MyCommand.Name) <Ausgabedatei>"`. `$MyInvocation.MyCommand.Name` is the script name. In Tcl, `$argv0` is the script path; `[file tail $argv0]` gives the name. Or just use `$argv0`. I'll use `[file tail $argv0]` — reasonable. Actually, to keep it simple and faithful, maybe just `$argv0`. Hmm, `$MyInvocation.MyCommand.Name` in pwsh when run as a script gives the script filename (e.g., `script.ps1`). `file tail $argv0` gives the filename. I'll use that.

Note: `Write-Error` writes to stderr. `puts stderr ...` equivalent. Exit code 1.

Also note: PowerShell's `exit 1` — Tcl `exit 1`.

One consideration: `puts -nonewline` vs `puts`. The PowerShell `WriteAllText` writes exactly the string content without adding a newline. The here-string `@'...'@` — the content starts right after `@'` newline and ends before the newline preceding `'@`. So the content is exactly the HTML text ending with `</html>` and no trailing newline. To match, use `puts -nonewline`. Actually, whether a trailing newline matters is minor, but faithful porting: `WriteAllText` writes the exact string. The string ends with `</html>` (the last line before `'@`). So no trailing newline. Use `puts -nonewline $fh $htmlContent`.

Hmm, but wait: in the here-string, the content includes the newline after `<!DOCTYPE html>`? The here-string starts with a newline right after `@'`, and that first newline is not part of the string (PowerShell here-strings: the newline immediately after the opening `@'` is not included; the string ends at the newline before the closing `'@`). So content = `<!DOCTYPE html>\n...\n
