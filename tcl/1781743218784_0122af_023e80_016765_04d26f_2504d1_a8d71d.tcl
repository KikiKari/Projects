# abstraction-provenance: {"artifact_sha256": "0be3145c6d53155275f054a0fabfc26a5dca01f27711abb84f0adf7ee9c42b52", "source_sha256": "a8d71df500963df6b5492ab0d610795ff4b3b6fec21979fa900909d763476f84", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_2504d1.sh — portiert nach tcl
# Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_2504d1.sh
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

Base64 einfügen)",en:"Load vault (file or paste Base64)"},
 blob:{de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},
 open:{de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},
 neu:{de:"Neuer leerer Vault",en:"New empty vault"},
 hEdit:{de:"Inhalt",en:"Content"},
 newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},
 addProv:{de:"+ Anbieter",en:"+ Provider"},
 hSave:{de:"Speichern / Export",en:"Save / Export"},
 enc:{de:"Verschlüsseln",en:"Encrypt"},
 dl:{de:"Als .svpb herunterladen",en:"Download as .svpb"},
 exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
 result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
 foot:{de:"...",en:"..."},
 needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},
 noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
 bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
 opened:{de:"Geöffnet.",en:"Opened."},
 created:{de:"Neuer Vault angelegt.",en:"New vault created."},
 encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
 needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},
 field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},
 addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},
 newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}
};
```
All balanced. Then `};` — -1 → depth 0.

`const tr=k=>T[k][L];` — 0.
`// apply static i18n` — 0.
`title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");` — 0.
`document.getElementById("h-open").textContent=tr("hOpen");` — 0.
`document.getElementById("l-pass").textContent=tr("pass");` — 0.
`document.getElementById("l-file").textContent=tr("file");` — 0.
`blob.placeholder=tr("blob");` — 0.
`openBtn.textContent=tr("open"); newBtn.textContent=tr("neu");` — 0.
`document.getElementById("h-edit").textContent=tr("hEdit");` — 0.
`newProv.placeholder=tr("newProv"); addProvBtn.textContent=tr("addProv");` — 0.
`document.getElementById("h-save").textContent=tr("hSave");` — 0.
`encBtn.textContent=tr("enc"); dlBtn.textContent=tr("dl"); expBtn.textContent=tr("exp");` — 0.
`document.getElementById("l-result").textContent=tr("result");` — 0.
`foot.textContent=tr("foot");` — 0.
(blank)
`let VAULT=null; // {meta, providers:{}}` — `{` +1, `{}` +1 -1, `}` -1 → net 0. Good.
(blank)
`const enc=new TextEncoder(), dec=new TextDecoder();` — 0.
`function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }` — +1 -1 → 0.
`function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }` — 0.
`async function deriveKey(pw,salt){` — +1 (depth 1).
`  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);` — 0.
`  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"},km,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);` — `{name:...}` +1 -1, `{name:...}` +1 -1 → 0.
`}` — -1 → 0.
`async function encryptObj(obj,pw){` — +1.
`  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));` — 0.
`  const key=await deriveKey(pw,salt);` — 0.
`  const ct=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv},key,enc.encode(JSON.stringify(obj,null,2))));` — `{...}` balanced → 0.
`  const magic=enc.encode("SVPB1"); const out=new Uint8Array(5+16+12+ct.length);` — 0.
`  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out); }` — `}` -1 → 0.
`async function decryptB64(b64,pw){` — +1.
`  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!=="SVPB1") throw new Error("magic");` — 0.
`  const key=await deriveKey(pw,raw.slice(5,21));` — 0.
`  const pt=await crypto.subtle.decrypt({name:"AES-GCM",iv:raw.slice(21,33)},key,raw.slice(33));` — `{...}` balanced → 0.
`  return JSON.parse(dec.decode(pt));` — 0.
`}` — -1 → 0.
`function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]);}` — `function esc(s){` +1; `{'&':...}` +1 -1; final `}` -1 → 0. Good.
(blank)
`function renderEditor(){` — +1 (depth 1).
`  document.getElementById("editor").classList.remove("hide");` — 0.
`  document.getElementById("out").classList.remove("hide");` — 0.
`  const P=VAULT.providers||{}; const root=document.getElementById("provs"); root.innerHTML="";` — `{}` → 0.
`  Object.keys(P).forEach(name=>{` — `=>{` +1 → depth 2.
`    const d=document.createElement("div"); d.className="prov";` — 0.
`    let rows="";` — 0.
`    Object.keys(P[name]).forEach(k=>{ rows+=`<div class="kv"><span class="k">${esc(k)}</span><input data-p="${esc(name)}" data-k="${esc(k)}" value="${esc(P[name][k])}"><button class="btn sm" data-del="${esc(name)}|${esc(k)}">${tr("del")}</button></div>`; });` — `k=>{` +1 → depth 3; template `${esc(k)}` +1-1, `${esc(name)}` +1-1, `${esc(k)}` +1-1, `${esc(P[name][k])}` +1-1, `${esc(name)}` +1-1, `${esc(k)}` +1-1, `${tr("del")}` +1-1; then `});` — `}` -1 → depth 2. Good.
`    d.innerHTML=`<h3>${esc(name)} <button class="btn sm" data-delp="${esc(name)}">${tr("del")}</button></h3>${rows}` — wait, the original line:

```
    d.innerHTML=`<h3>${esc(name)} <button class="btn sm" data-delp="${esc(name)}">${tr("del")}</button></h3>${rows}
      <div class="row" style="margin-top:6px"><input class="nf" data-np="${esc(name)}" placeholder="${tr("newField")}" style="max-width:180px"><input class="nv" data-np="${esc(name)}" placeholder="${tr("newValue")}" style="max-width:260px"><button class="btn sm" data-addf="${esc(name)}">${tr("addField")}</button></div>`;
```

Braces: `${esc(name)}` ×? Let me count: `${esc(name)}` (h3) +1-1; `${esc(name)}` (data-delp) +1-1; `${tr("del")}` +1-
