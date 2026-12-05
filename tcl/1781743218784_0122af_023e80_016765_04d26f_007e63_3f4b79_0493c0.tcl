# abstraction-provenance: {"artifact_sha256": "96d8849e4acbfacccf9cff8f00c52b13d8a3d7db60b9a58c9f9b7541dd3c6f4f", "source_sha256": "0493c0ae09e691fa05a0319314a729d31785bc32545318ec12fe5395884b65eb", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp — portiert nach tcl
# Quelle: cpp, Projects@abstractions:cpp/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.cpp
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}

function renderEditor(){
  document.getElementById("editor").classList.remove("hide");
  document.getElementById("out").classList.remove("hide");
  const P=VAULT.providers||{}; const root=document.getElementById("provs"); root.innerHTML="";
  Object.keys(P).forEach(name=>{
    const d=document.createElement("div"); d.className="prov";
    let rows="";
    Object.keys(P\[name\]).forEach(k=>{ rows+=\`<div class="kv"><span class="k">\${esc(k)}</span><input data-p="\${esc(name)}" data-k="\${esc(k)}" value="\${esc(P\[name\]\[k\])}"><button class="btn sm" data-del="\${esc(name)}|\${esc(k)}">\${tr("del")}</button></div>\`; });
    d.innerHTML=\`<h3>\${esc(name)} <button class="btn sm" data-delp="\${esc(name)}">\${tr("del")}</button></h3>\${rows}
      <div class="row" style="margin-top:6px"><input class="nf" data-np="\${esc(name)}" placeholder="\${tr("newField")}" style="max-width:180px"><input class="nv" data-np="\${esc(name)}" placeholder="\${tr("newValue")}" style="max-width:260px"><button class="btn sm" data-addf="\${esc(name)}">\${tr("addField")}</button></div>\`;
    root.appendChild(d);
  });
  root.querySelectorAll("input\[data-k\]").forEach(i=>i.onchange=()=>{ VAULT.providers\[i.dataset.p\]\[i.dataset.k\]=i.value; });
  root.querySelectorAll("button\[data-del\]").forEach(b=>b.onclick=()=>{ const \[p,k\]=b.dataset.del.split("|"); delete VAULT.providers\[p\]\[k\]; renderEditor(); });
  root.querySelectorAll("button\[data-delp\]").forEach(b=>b.onclick=()=>{ delete VAULT.providers\[b.dataset.delp\]; renderEditor(); });
  root.querySelectorAll("button\[data-addf\]").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(\`input.nf\[data-np="\${CSS.escape(p)}"\] \`).value.trim(); const nv=root.querySelector(\`input.nv\[data-np="\${CSS.escape(p)}"\] \`).value; if(nf){ VAULT.providers\[p\]\[nf\]=nv; renderEditor(); } });
}

document.getElementById("file").onchange=e=>{ const f=e.target.files\[0\]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };
openBtn.onclick=async()=>{
  const m=document.getElementById("openMsg"); m.className="msg"; m.textContent="";
  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
  if(!blob.value.trim()){ m.className="msg err"; m.textContent=tr("noInput"); return; }
  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className="msg ok"; m.textContent=tr("opened"); }
  catch(err){ m.className="msg err"; m.textContent=tr("bad"); }
};
newBtn.onclick=()=>{
  const m=document.getElementById("openMsg");
  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();
  m.className="msg ok"; m.textContent=tr("created");
};
addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers\[n\]=VAULT.providers\[n\]||{}; newProv.value=""; renderEditor(); } };
encBtn.onclick=async()=>{
  const m=document.getElementById("saveMsg"); m.className="msg";
  if(!VAULT){ m.className="msg err"; m.textContent=tr("needOpen"); return; }
  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");
