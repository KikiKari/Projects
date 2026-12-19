# abstraction-provenance: {"artifact_sha256": "e4274519653d4c277c994b79124b7668c94ea2ca7cb3695335568e075c20c2ed", "source_sha256": "c54186a524b521d6bed8f103b3af2a44dfc518c76834532362c61711ea492d8e", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7.raku — portiert nach tcl
# Quelle: perl6, Projects@abstractions:perl6/1781743218784_0122af_023e80_016765_04d26f_01e56d_19bc8b_873cc7.raku
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

.querySelectorAll("button[data-delp]").forEach(b=>b.onclick=()=>{ delete VAULT.providers[b.dataset.delp]; renderEditor(); });` 0.
62. `  root.querySelectorAll("button[data-addf]").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np="${CSS.escape(p)}"]`).value.trim(); const nv=root.querySelector(`.nv[data-np="${CSS.escape(p)}"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });` — braces: `=>{` +1; backtick template `.nf[data-np="${CSS.escape(p)}"]` — `${` +1 `}` -1; another template same; `if(nf){` +1; `}` -1; then `}` -1 closing arrow body... wait: `=>{` opens body +1. `if(nf){` +1, `}` -1. Then final `}` closes arrow body -1. Net 0. Good.
63. `}` -1 → 0 (closes renderEditor).
64. (blank) 0.
65. `document.getElementById("file").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };` — `=>{` +1, `=>{` +1, `}` -1, `}` -1. Net 0.
66. `openBtn.onclick=async()=>{` +1.
67. `  const m=document.getElementById("openMsg"); m.className="msg"; m.textContent="";` 0.
68. `  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }` 0.
69. `  if(!blob.value.trim()){ m.className="msg err"; m.textContent=tr("noInput"); return; }` 0.
70. `  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className="msg ok"; m.textContent=tr("opened"); }` — `try{` +1, `{}` +1-1, `}` -1. Net 0.
71. `  catch(err){ m.className="msg err"; m.textContent=tr("bad"); }` 0.
72. `};` -1 → 0.
73. `newBtn.onclick=()=>{` +1.
74. `  const m=document.getElementById("openMsg");` 0.
75. `  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }` 0.
76. `  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();` — `{meta:{...},providers:{}}` : +1 +1 -1 -1 = 0. Good.
77. `  m.className="msg ok"; m.textContent=tr("created");` 0.
78. `};` -1 → 0.
79. `addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };` — `=>{` +1, `{` +1 `}` -1 (if(!VAULT){ return; }), `if(n){` +1, `{}` +1-1, `}` -1, `}` -1. Net 0.
80. `encBtn.onclick=async()=>{` +1.
81. `  const m=document.getElementById("saveMsg"); m.className="msg";` 0.
82. `  if(!VAULT){ m.className="msg err"; m.textContent=tr("needOpen"); return; }` 0.
83. `  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }` 0.
84. `  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");` 0.
85. `};` -1 → 0.
86. `dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:"text/plain"}); const u=URL.createObjectURL(b); const a=document.createElement("a"); a.href=u; a.download="vault.svpb"; document.body.appendChild(a); a.click(); a.remove(); setTimeout
