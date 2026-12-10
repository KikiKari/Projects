# abstraction-provenance: {"artifact_sha256": "50e90b1cd670ef3d06d5aa2a75ea45f03b32cda28b7ca68d845e354a6d48a026", "source_sha256": "e8b115fd57a912d5356ffaa4793162546e4f58dfb28c9eda7bcacc4c490d6250", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_5c6258_6cb8a9.java — portiert nach tcl
# Quelle: java, Projects@abstractions:java/1781743218784_0122af_023e80_016765_04d26f_007e63_5c6258_6cb8a9.java
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

document.title=tr("title");
document.getElementById("h-open").textContent=tr("hOpen");
document.getElementById("l-pass").textContent=tr("pass");
document.getElementById("l-file").textContent=tr("file");
blob.placeholder=tr("blob");
openBtn.textContent=tr("open"); newBtn.textContent=tr("neu");
document.getElementById("h-edit").textContent=tr("hEdit");
newProv.placeholder=tr("newProv"); addProvBtn.textContent=tr("addProv");
document.getElementById("h-save").textContent=tr("hSave");
encBtn.textContent=tr("enc"); dlBtn.textContent=tr("dl"); expBtn.textContent=tr("exp");
document.getElementById("l-result").textContent=tr("result");
foot.textContent=tr("foot");

let VAULT=null; // {meta, providers:{}}

const enc=new TextEncoder(), dec=new TextDecoder();
function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }
function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }
async function deriveKey(pw,salt){
  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);
  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"},km,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);
}
async function encryptObj(obj,pw){
  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));
  const key=await deriveKey(pw,salt);
  const ct=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv},key,enc.encode(JSON.stringify(obj,null,2))));
  const magic=enc.encode("SVPB1"); const out=new Uint8Array(5+16+12+ct.length);
  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out);
}
async function decryptB64(b64,pw){
  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!=="SVPB1") throw new Error("magic");
  const key=await deriveKey(pw,raw.slice(5,21));
  const pt=await crypto.subtle.decrypt({name:"AES-GCM",iv:raw.slice(21,33)},key,raw.slice(33));
  return JSON.parse(dec.decode(pt));
}
function esc(s){return (s==null?"":String(s)).replace(/[&<>""]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}

function renderEditor(){
  document.getElementById("editor").classList.remove("hide");
  document.getElementById("out").classList.remove("hide");
  const P=VAULT.providers||{}; const root=document.getElementById("provs"); root.innerHTML="";
  Object.keys(P).forEach(name=>{
    const d=document.createElement("div"); d.className="prov";
    let rows="";
    Object.keys(P[name]).forEach(k=>{ rows+=`<div class="kv"><span class="k">${esc(k)}</span><input data-p="${esc(name)}" data-k="${esc(k)}" value="${esc(P[name][k])}"><button class="btn sm" data-del="${esc(name)}|${esc(k)}">${tr("del")}</button></div>`; });
    d.innerHTML=`<h3>${esc(name)} <button class="btn sm" data-delp="${esc(name)}">${tr("del")}</button></h3>${rows}
      <div class="row" style="margin-top:6px"><input class="nf" data-np="${esc(name)}" placeholder="${tr("newField")}" style="max-width:180px"><input class="nv" data-np="${esc(name)}" placeholder="${tr("newValue")}" style="max-width:260px"><button class="btn sm" data-addf="${esc(name)}">${tr("addField")}</button></div>`;
    root.appendChild(d);
  });
  root.querySelectorAll("input[data-k]").forEach(i=>i.onchange=()=>{ VAULT.providers[i.dataset.p][i.dataset.k]=i.value; });
  root.querySelectorAll("button[data
