# abstraction-provenance: {"artifact_sha256": "80d1ffbb24026c2d02fa8cf1902df7cf8b0e2fb758924fe0361d912abec98233", "source_sha256": "50d046132327f35f7cbc4c4aeb783a90ef9d5dd01d966e99a210437d188b423e", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_574d33.js — portiert nach tcl
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_574d33.js
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np="${CSS.escape(p)}"]`).value.trim(); const nv=root.querySelector(`.nv[data-np="${CSS.escape(p)}"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });
```
Wait, in the source it's written as one line:
`root.querySelectorAll("button[data-addf]").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np="${CSS.escape(p)}"]`).value.trim(); const nv=root.querySelector(`.nv[data-np="${CSS.escape(p)}"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });`

Braces: `=>{` open, `${CSS.escape(p)}` balanced (twice), `if(nf){` open, `}` close, `}` close `});` — balanced.

Then `}` closes renderEditor. Balanced.

- `document.getElementById("file").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };` — braces: `e=>{` open, `()=>{` open, `}` close, `}` close. Balanced.

- `openBtn.onclick=async()=>{ ... try{ ... } catch(err){ ... } ... };` — let me check:

```
openBtn.onclick=async()=>{
  const m=document.getElementById("openMsg"); m.className="msg"; m.textContent="";
  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
  if(!blob.value.trim()){ m.className="msg err"; m.textContent=tr("noInput"); return; }
  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className="msg ok"; m.textContent=tr("opened"); }
  catch(err){ m.className="msg err"; m.textContent=tr("bad"); }
};
```

Braces: `async()=>{` open, `if(!pass.value){` open `}` close, `if(!blob.value.trim()){` open `}` close, `try{` open, `VAULT.providers={}` balanced, `}` close try, `catch(err){` open `}` close, `}` close function. Balanced.

- `newBtn.onclick=()=>{ ... };`:
```
newBtn.onclick=()=>{
  const m=document.getElementById("openMsg");
  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();
  m.className="msg ok"; m.textContent=tr("created");
};
```
Braces: `()=>{` open, `if{...}` balanced, `{meta:{...},providers:{}}` — `{` open, `{` open (meta value), `}` close meta, `{}` providers balanced, `}` close. Balanced. `}` close function. Balanced.

- `addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };` — braces: `()=>{` open, `if(!VAULT){` open `}` close, `if(n){` open, `{}` balanced, `}` close, `}` close. Balanced.

- `encBtn.onclick=async()=>{ ... };`:
```
encBtn.onclick=async()=>{
  const m=document.getElementById("saveMsg"); m.className="msg";
  if(!VAULT){ m.className="msg err"; m.textContent=tr("needOpen"); return; }
  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");
};
```
Balanced.

- `dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:"text/plain"}); const u=URL.createObjectURL(b); const a=document.createElement("a"); a.href=u; a.download="vault.svpb"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };` — braces: `()=>{` open, `try{` open, `{type:"text/plain"}` balanced, `
