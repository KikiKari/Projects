# abstraction-provenance: {"artifact_sha256": "4ea61b2c34bb7eb8c079791274f0681b1b3c27825d2a4e4afb2a22b1a27bfb47", "source_sha256": "6af80ce3a46d37e9e41a2e4b98245d8fa4a7e9ccc511e48564239e1c0e201748", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_23e0d7_94d262.ps1 — portiert nach tcl
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_23e0d7_94d262.ps1
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

Wait, I need to double check: PowerShell `$htmlContent + "`n"` — content plus one trailing LF. `puts $f $htmlContent` writes content + newline. Equivalent. 

But also: the PowerShell normalizes CRLF→LF within the content. Since we author the Tcl file, the embedded content's line endings depend on how the file is saved. To faithfully port, keep the `string map` normalization. Good.

Argument handling:
```tcl
if {$argc != 1} {
    puts stderr "Aufruf: [file tail [info script]] <Ausgabedatei>"
    exit 1
}
```
Hmm — PowerShell `$MyInvocation.MyCommand.Name` is the script name (without path? Actually MyCommand.Name is just the name, e.g. "script.ps1"). In Tcl, `$argv0` is the path used to invoke the script. `[file tail $argv0]` gives the name. But when running via `tclsh script.tcl`, argv0 = "script.tcl" (as given). Using `$argv0` directly mirrors "as invoked". PowerShell's MyCommand.Name is the filename without directory. I'll use `[file tail $argv0]`. Hmm, but if run with `tclsh script.tcl`, argv0 = "script.tcl" already. If run as executable with shebang, argv0 = full path as resolved. `file tail` handles it. Either way is fine. I'll use `$argv0` — actually to best match "Name" semantics, `[file tail $argv0]` is closer. Let me just use `$argv0` — hmm. PowerShell's `$MyInvocation.MyCommand.Name` returns just the file name. I'll do `[file tail $argv0]`.

Wait, one more consideration: in Tcl, `$argv0` when running a script is the script path. Good.

Also `Set-StrictMode -Version Latest` and `$ErrorActionPreference = 'Stop'` — these make PowerShell fail on errors. In Tcl, we use `catch` for the file write; argument count check is explicit. There's no direct equivalent needed. Maybe I could note nothing.

Now the header comments: The original has provenance comments. Rule 5: "Kommentare uebernimmst du sinngemaess in der Sprache des Originals." — meaning transfer comments appropriately (keep them in the original language, German). So I should keep the comment block, updating the "portiert nach" lines sensibly: The original says "portiert nach powershell" from shell, and earlier from perl5 to PowerShell. For the Tcl port, I should adapt: add a line indicating this is the Tcl port of the PowerShell script. Let me write:

```tcl
#!/usr/bin/env tclsh
# abstraction-provenance: {...same json...}
# 1781743218784_...ps1 — portiert nach Tcl 8.6
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_....ps1
# Erzeugt: ... durch ABSTRACTIONS_MANAGER.py
```

Hmm, the original file has two provenance blocks (shell→powershell, perl5→powershell). The instruction says comments transfer "sinngemäß" (analogously). I think the cleanest: keep the abstraction-provenance line as-is (it's a machine-readable hash line — should I keep it? It references the powershell artifact sha. Since we're porting, the provenance of this new file would differ, but we can't compute new hashes. I'd keep the structure but it might be misleading. The rule says translate comments analogously. I'll keep the provenance chain comments, adding the new port line. Let me structure:

```tcl
#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "aae64f3f37430388ce46ed60d1c382c34dbaff739ac85db46ce414a52e7b6d3c", "source_sha256": "94d2621f0475e5852c0a8549576f790c19a80e493072582c6db42a572bc72693", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_23e0d7_94d262.ps1 — portiert nach Tcl 8.6
# Quelle: powershell, Projects@abstractions:powershell
