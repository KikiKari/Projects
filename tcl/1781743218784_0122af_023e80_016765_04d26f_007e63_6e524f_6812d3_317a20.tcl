# abstraction-provenance: {"artifact_sha256": "14b82cf21bbdcf52b2c73607d37f7ee75e4ee9c6f0465d6632087b51423e3ef2", "source_sha256": "317a20880c17f2bf3c6e339762f09eacf7e8f2c8a086b80ef2d84f9b2bf155fb", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_6812d3.rb — portiert nach tcl
# Quelle: ruby, Projects@abstractions:ruby/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_6812d3.rb
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

open:{de:"Erst öffnen/anlegen.",en:"Open/create first."},`
` field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},` — two pairs, balanced.
` addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},` balanced.
` newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}` balanced.
`};` close (depth 0).

`const tr=k=>T[k][L];` none.
`// apply static i18n` none.
`title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");` none.
`document.getElementById("h-open").textContent=tr("hOpen");` none.
`document.getElementById("l-pass").textContent=tr("pass");`
`document.getElementById("l-file").textContent=tr("file");`
`blob.placeholder=tr("blob");`
`openBtn.textContent=tr("open"); newBtn.textContent=tr("neu");`
`document.getElementById("h-edit").textContent=tr("hEdit");`
`newProv.placeholder=tr("newProv"); addProvBtn.textContent=tr("addProv");`
`document.getElementById("h-save").textContent=tr("hSave");`
`encBtn.textContent=tr("enc"); dlBtn.textContent=tr("dl"); expBtn.textContent=tr("exp");`
`document.getElementById("l-result").textContent=tr("result");`
`foot.textContent=tr("foot");`

`let VAULT=null; // {meta, providers:{}}` — comment contains `{meta, providers:{}}` — braces balanced: `{` ... `{` `}` `}` → 2 opens 2 closes. Balanced. 

`const enc=new TextEncoder(), dec=new TextDecoder();` none.
`function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }` balanced.
`function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }` balanced.
`async function deriveKey(pw,salt){` open.
`  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);` none.
`  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"},km,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);` — two `{...}` balanced.
`}` close.
`async function encryptObj(obj,pw){` open.
`  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));` none.
`  const key=await deriveKey(pw,salt);` none.
`  const ct=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv},key,enc.encode(JSON.stringify(obj,null,2))));` balanced.
`  const magic=enc.encode("SVPB1"); const out=new Uint8Array(5+16+12+ct.length);` none.
`  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out); }` — the `}` closes the function. Balanced.
`async function decryptB64(b64,pw){` open.
`  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!=="SVPB1") throw new Error("magic");` none.
`  const key=await deriveKey(pw,raw.slice(5,21));` none.
`  const pt=await crypto.subtle.decrypt({name:"AES-GCM",iv:raw.slice(21,33)},key,raw.slice(33));` balanced.
`  return JSON.parse(dec.decode(pt));` none.
`}` close.
`function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}` — `{` ... `({` ... `}` ... `}` : open function, then `({'&':...}[c])` — inside there
