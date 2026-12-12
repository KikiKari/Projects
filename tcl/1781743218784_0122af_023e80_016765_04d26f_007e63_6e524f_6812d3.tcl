# abstraction-provenance: {"artifact_sha256": "09fadc52c05a6b87f732a2b9f0a9ad18d9963ddacbe35b87b868d23fcc5a7e45", "source_sha256": "437de534ea19b488dc9d98103b3714ee809e11a5f7435e961ce7bc1dd01767ce", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_6812d3.c — portiert nach tcl
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_6812d3.c
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();`
191. `  m.className="msg ok"; m.textContent=tr("created");`
192. `};`
193. `addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };`
194. `encBtn.onclick=async()=>{`
195. `  const m=document.getElementById("saveMsg"); m.className="msg";`
196. `  if(!VAULT){ m.className="msg err"; m.textContent=tr("needOpen"); return; }`
197. `  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }`
198. `  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");`
199. `};`
200. `dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:"text/plain"}); const u=URL.createObjectURL(b); const a=document.createElement("a"); a.href=u; a.download="vault.svpb"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };`
201. `expBtn.onclick=()=>{ if(!VAULT)return; result.value=JSON.stringify(VAULT,null,2); };`
202. `</script>`
203. `</body>`
204. `</html>`
with trailing newline.

OK. Now, embedding this into a Tcl braced string. Concerns:

1. Braces must balance. Let me carefully check tricky lines:
   - Line 2: `<script type="application/json" id="cowork-artifact-meta">` — no braces.
   - Lines 3-9: JSON `{`, `}` balanced.
   - CSS lines: each rule `{...}` balanced.
   - JS: Need to verify every `{` has a matching `}` in order. Since JS code is syntactically valid, braces balance overall. But Tcl doesn't care about string content semantics — just counting. Since JS is valid (balanced), it's fine.
   - Line 159: `({'&':'&amp;',...}[c])` — balanced.
   - Template literals `${...}` — each `${` closed by `}` — balanced.
   - Line 168-176: template literals contain `${esc(k)}` etc. — balanced.
   - Line 137 comment `// {meta, providers:{}}` — braces: `{`, `}`, `{`, `}` — balanced. Good.
   - Line 149: `{name:"AES-GCM",iv}` — balanced.
   - Line 154-157: fine.
   - Line 184: `VAULT.providers={};` — `{}` balanced. `try{...}catch(err){...}` — balanced.
   - Line 190: `={meta:{...},providers:{}};` — balanced.

Let me double check line 168: `Object.keys(P[name]).forEach(k=>{ rows+=`...`; });` — contains `=>{` opening brace, closed by `}` before `;`. And template literal `${esc(name)}` etc. Fine.

Line 169-170: template literal spanning two lines:
```
    d.innerHTML=`<h3>${esc(name)} <button class="btn sm" data-delp="${esc(name)}">${tr("del")}</button></h3>${rows}
      <div class="row" style="margin-top:6px">...
```
Contains `${...}` balanced. The backtick is fine in Tcl.

Line 176: `` `.nf[data-np="${CSS.escape(p)}"]` `` — template literal with `${CSS.escape(p)}` — balanced braces. Note `[` and `]` inside — fine in braced string.

2. Backslashes: I scanned; there are no `\` characters in the content. Let me double check... The C code uses `\"` escapes within literals, but the actual string content has just `"`. No `\n` inside content (only at line ends which become real newlines). No `\t`. No regex backslashes. OK good — no backslashes.

Wait — check line 92: `const L = ((navigator.language||"en").toLowerCase().startsWith("de"))?"de":"en";` — no backslash. Line 140: `String.fromCharCode.apply(null,u8.subarray(i,i+0x8000))` — no backslash.

3
