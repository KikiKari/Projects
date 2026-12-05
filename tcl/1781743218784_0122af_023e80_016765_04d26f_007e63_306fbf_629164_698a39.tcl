# abstraction-provenance: {"artifact_sha256": "7db04b5b7fab6636ad60f75f4b55cb84a473bc77336a986ea5dd192b85a493d9", "source_sha256": "7b361c792ba768cc7db7fb7242a73549bfca97d1e7a73fcfdba3eea060e4d4f3", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164_698a39.py — portiert nach tcl
# Quelle: python, Projects@abstractions:python/1781743218784_0122af_023e80_016765_04d26f_007e63_306fbf_629164_698a39.py
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

input[data-k]<
```
 — square brackets, fine —
```
.forEach(i=>i.onchange=()=>{ VAULT.providers[i.dataset.p][i.dataset.k]=i.value; });
```
`i=>i.onchange=()=>{...}` — `{` →2, `}` →1. Balanced.
```
  root.querySelectorAll("button[data-del]").forEach(b=>b.onclick=()=>{ const [p,k]=b.dataset.del.split("|"); delete VAULT.providers[p][k]; renderEditor(); });
```
`{` →2 `}` →1.
```
  root.querySelectorAll("button[data-delp]").forEach(b=>b.onclick=()=>{ delete VAULT.providers[b.dataset.delp]; renderEditor(); });
```
same.
```
  root.querySelectorAll("button[data-addf]").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np="${CSS.escape(p)}"]`).value.trim(); const nv=root.querySelector(`.nv[data-np="${CSS.escape(p)}"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });
```
`{` →2 ... `if(nf){` →3 `}` →2, `}` →1 — wait: `=>{` opens body →2; `if(nf){` →3; `}` →2; then `});` — `}` →1. Balanced. The `${CSS.escape(p)}` inside template: +1−1 each. Balanced.
```
}                                                   [→0] end renderEditor

document.getElementById("file").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };
```
`e=>{` →1 `()=>{` →2 `}` →1 `}` →0. Balanced.
```
openBtn.onclick=async()=>{
  const m=document.getElementById("openMsg"); m.className="msg"; m.textContent="";
  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }   {→2}→1
  if(!blob.value.trim()){ ... return; }   same
  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className="msg ok"; m.textContent=tr("opened"); }   {→...}: `VAULT.providers={}` →2→1; then `}` →1
  catch(err){ m.className="msg err"; m.textContent=tr("bad"); }   {→2}→1
};   →0
```
Balanced.
```
newBtn.onclick=()=>{
  const m=document.getElementById("openMsg");
  if(!pass.value){ ... return; }  
  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();
```
`{meta:{...},providers:{}}` → 2,3,2 ... `providers:{}` → 3→2, `}` →1. Balanced.
```
  m.className="msg ok"; m.textContent=tr("created");
};
addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };
```
Balanced.
```
encBtn.onclick=async()=>{
  const m=document.getElementById("saveMsg"); m.className="msg";
  if(!VAULT){ ... return; }
  if(!pass.value){ ... return; }
  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");
};
dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:"text/plain"}); const u=URL.createObjectURL(b); const a=document.createElement("a"); a.href=u; a.download="vault.svpb"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };
```
`=>{` →1; `try{` →2; `{type:"text/plain"}` →3→2; `catch(e){}` →2→1? wait: after try body `}` →... Let me recount: `=>{` body depth 1. `try{` →2. Inside: `{type:"text/plain"}` →3→2. `}` (end try) →2? No — end of try block: `...1500);}` →
