# abstraction-provenance: {"artifact_sha256": "4bdc849993ba77ee884ab128b458f64b844f68dca676293b6861f4dd23b631cb", "source_sha256": "1433f85165c3230d9c26c4d804ec46bc6274dbf4f75fc33038828bde4139a1e0", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b.ps1 — portiert nach tcl
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b.ps1
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

,raw.slice(33));
  return JSON.parse(dec.decode(pt));
}
```
Balanced.

```
function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}
```
Function +1, object `({'&':...}[c])` +1/-1, close -1. Balanced.

```
function renderEditor(){
```
+1.

```
  document.getElementById("editor").classList.remove("hide");
  document.getElementById("out").classList.remove("hide");
  const P=VAULT.providers||{}; const root=document.getElementById("provs"); root.innerHTML="";
```
`{}` +1/-1.

```
  Object.keys(P).forEach(name=>{
```
+1 (arrow body).

```
    const d=document.createElement("div"); d.className="prov";
    let rows="";
    Object.keys(P[name]).forEach(k=>{ rows+=`<div class="kv"><span class="k">${esc(k)}</span><input data-p="${esc(name)}" data-k="${esc(k)}" value="${esc(P[name][k])}"><button class="btn sm" data-del="${esc(name)}|${esc(k)}">${tr("del")}</button></div>`; });
```
`k=>{` +1; template literal: `${esc(k)}` +1/-1, `${esc(name)}` +1/-1, `${esc(k)}` +1/-1, `${esc(P[name][k])}` +1/-1, `${esc(name)}|${esc(k)}` +1/-1 +1/-1, `${tr("del")}` +1/-1; then `}` closes arrow body -1, `)` closes forEach. Balanced.

```
    d.innerHTML=`<h3>${esc(name)} <button class="btn sm" data-delp="${esc(name)}">${tr("del")}</button></h3>${rows}
      <div class="row" style="margin-top:6px"><input class="nf" data-np="${esc(name)}" placeholder="${tr("newField")}" style="max-width:180px"><input class="nv" data-np="${esc(name)}" placeholder="${tr("newValue")}" style="max-width:260px"><button class="btn sm" data-addf="${esc(name)}">${tr("addField")}</button></div>`;
```
`${esc(name)}` +1/-1, `${esc(name)}` +1/-1, `${tr("del")}` +1/-1, `${rows}` +1/-1, `${esc(name)}` +1/-1, `${tr("newField")}` +1/-1, `${esc(name)}` +1/-1, `${tr("newValue")}` +1/-1, `${esc(name)}` +1/-1, `${tr("addField")}` +1/-1. Balanced.

```
    root.appendChild(d);
  });
```
-1 closes `name=>{` body, `)` closes forEach.

```
  root.querySelectorAll("input[data-k]").forEach(i=>i.onchange=()=>{ VAULT.providers[i.dataset.p][i.dataset.k]=i.value; });
```
`=>{` +1, `}` -1. Balanced.

```
  root.querySelectorAll("button[data-del]").forEach(b=>b.onclick=()=>{ const [p,k]=b.dataset.del.split("|"); delete VAULT.providers[p][k]; renderEditor(); });
```
+1/-1.

```
  root.querySelectorAll("button[data-delp]").forEach(b=>b.onclick=()=>{ delete VAULT.providers[b.dataset.delp]; renderEditor(); });
```
+1/-1.

```
  root.querySelectorAll("button[data-addf]").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np="${CSS.escape(p)}"]`).value.trim(); const nv=root.querySelector(`.nv[data-np="${CSS.escape(p)}"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });
```
`=>{` +1, `${CSS.escape(p)}` +1/-1 twice, `if(nf){` +1, `}` -1, `}` -1 closes arrow body. Balanced.

```
}
```
-1 closes renderEditor.

```
document.getElementById("file").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };
```
`=>{` +1, `=>{` +1, `}` -
