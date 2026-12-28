# abstraction-provenance: {"artifact_sha256": "a427a3a128e70ba28e35b904d9e0946359878f931c5b3171683e7a5917413a37", "source_sha256": "b02ddee6caff7a0cd15f72d7eb10cf5d523b575eea83ccd8653a2d187d4cb25d", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_eb0cea.c — portiert nach tcl
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_417c63_eb0cea.c
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

=>{` open close, `};` close. Balanced.

`openBtn.onclick=async()=>{` open.
`  const m=document.getElementById("openMsg"); m.className="msg"; m.textContent="";`
`  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }` balanced.
`  if(!blob.value.trim()){ m.className="msg err"; m.textContent=tr("noInput"); return; }` balanced.
`  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className="msg ok"; m.textContent=tr("opened"); }` — `try{` open, `{}` balanced, `}` close. Balanced.
`  catch(err){ m.className="msg err"; m.textContent=tr("bad"); }` balanced.
`};` close.

`newBtn.onclick=()=>{` open.
`  const m=document.getElementById("openMsg");`
`  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }` balanced.
`  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();` — `{` open, `{` open, `}` close, `{}` balanced, `}` close. Balanced.
`  m.className="msg ok"; m.textContent=tr("created");`
`};` close.

`addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };` — `=>{` open, `{` open close, `if(n){` open, `{}` balanced, `}` close, `}` close. Balanced.

`encBtn.onclick=async()=>{` open.
`  const m=document.getElementById("saveMsg"); m.className="msg";`
`  if(!VAULT){ m.className="msg err"; m.textContent=tr("needOpen"); return; }` balanced.
`  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }` balanced.
`  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");`
`};` close.

`dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:"text/plain"}); const u=URL.createObjectURL(b); const a=document.createElement("a"); a.href=u; a.download="vault.svpb"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };` — `=>{` open; `try{` open; `{type:"text/plain"}` balanced; `}catch(e){}` balanced; `}` close. Balanced.

`expBtn.onclick=()=>{ if(!VAULT)return; result.value=JSON.stringify(VAULT,null,2); };` balanced.

`</script>` `</body>` `</html>`.

Great — all braces balanced. So a braced literal works.

But wait — one more Tcl subtlety: inside a braced word, does anything else matter? No substitutions; only brace balancing. The content includes `[` and `]` (e.g., `T[k][L]`, `[&<>"']`) — fine inside braces. `$` — fine inside braces.

However, there's a catch: the string contains `}` and `{` in sequences like `${esc(name)}` — balanced. And `=>{` etc. All balanced as verified.

One more: `data-del="${esc(name)}|${esc(k)}"` — balanced.

Also `root.querySelector(`.nf[data-np="${CSS.escape(p)}"]`)` — balanced braces inside template literal.

OK. Now, is there any line in the HTML that starts with something that could break Tcl parsing? The braced word ends at the matching closing brace at depth 0. Since all braces are balanced, the first `}` at depth 0 is the final one I write. Good.

Now write the Tcl script:

```tcl
#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "6cad7a659b5cde9ee4bd1ac44940090937a95c19315b45eae2043d607746878b", "source_sha256": "eb0cea7b0053692c26f4f47b076512e4a861ef3a3b4d38f16a4e4e04657b228e", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_eb0cea.c — portiert nach Tcl 8.6
# Quelle: c, 1781743218784_0122af_023e80_016765_04d26f_417c63_eb0cea.c
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

set html {<!DOCTYPE html>
<script type="application/json" id="cowork-artifact-meta">
...
</html>
}

if {$argc != 2} {
    puts stderr "Aufruf: $argv0 <Ausgabedatei>"
    exit 1
}

set output_path [lindex $argv 0]
if {[catch {open $output_path w} file]} {
    puts stderr "Fehler beim Schreiben der Datei $output_path"
    exit 1
}

if {[catch {
    puts -nonewline $file $html
    close $file
}]} {
    exit 1
}

exit 0
```

Wait: `argc` in tclsh: `$argc` is the number of arguments in `$argv`. Yes, tclsh sets `argc` and `argv` and `argv0`. So `if {$argc != 2}` mirrors `argc != 2` in C (program name + 1 arg). Good.

Note: In C, `argv[0]` is the program path. In Tcl, `$argv0` is the script path. Good.

The C error message: `"Aufruf: %s <Ausgabedatei>\n"` with newline. `puts stderr` adds newline. Good.

`"Fehler beim Schreiben der Datei %s\n"` — same.

Now, about the write: C uses fwrite of the whole string then fclose; if either fails → return 1. Tcl: `puts -nonewline $file $html` then `close $file`. If close fails (e.g., disk full), catch catches it → exit 1. Good.

Edge: if `puts` fails mid-way, catch catches → exit 1. Good.

Also should I use `fconfigure $file -translation binary`? The content is UTF-8 text. Tcl's default channel encoding for files is the system encoding (e.g., utf-8 on modern Linux, but could be iso8859-1 elsewhere). To preserve exact bytes, set `-encoding utf-8` and `-translation lf` (or binary). Since the HTML contains UTF-8 chars (Ö, —, …, ✕), writing with system encoding could mangle on non-UTF-8 systems. To preserve behavior (exact bytes), use:

```tcl
fconfigure $file -encoding utf-8 -translation lf
```

Hmm, but the C program writes raw bytes of the source file. The Tcl source file itself is UTF-8; Tcl interprets script files as... Tcl 8.6 reads source files as UTF-8? Actually Tcl determines script encoding via `encoding system` unless a `-*-` header... By default, tclsh reads the script using the system encoding, BUT if the script begins with a `# -*- ... -*-` or Tcl checks UTF-8 BOM? Hmm. In Tcl 8.5+, `Tcl_ReadFile` for source uses... Let me recall: `Tcl_Main` reads the script file and uses the system encoding for the first read, but there's a mechanism: if the file starts with a UTF-8 BOM, it's honored? Actually, Tcl 8.6 source command: "The script is read using the system encoding"? Hmm.

Actually, Tcl_FSEvalFileEx: reads the file, tries to detect encoding: it checks for a BOM? I recall Tcl checks for `# -*-` encoding hints? No, that's Emacs. Tcl's `source` command: "If the file begins with a UTF-8 BOM, it's skipped"? Hmm.

Let me think. In Tcl 8.x, `source fileName` reads the file using... The docs: "This command reads the file and evaluates it as a Tcl script... encoding: the file is read using the system encoding"? Actually `source` has an optional second argument `encoding` in 8.5+: `source ?-encoding enc? fileName`. Default: "the encoding of the script file is determined... if the file starts with a BOM"?
