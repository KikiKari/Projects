# abstraction-provenance: {"artifact_sha256": "29f817278e52619d301cc884b1fa03f675c30ce427ee9dfdd5cd0bf19b358953", "source_sha256": "d0bce934d8f3685ea45174214fed5b5417f64e37e5259d45c1c668a55f06203d", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_90e73b.php — portiert nach tcl
# Quelle: php, Projects@abstractions:php/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_90e73b.php
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

`ok` `hSave:{...}` `enc:{...}` `dl:{...}` `exp:{...}` `result:{...}` `foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"..."}` `needPass:{...}` `noInput:{...}` `bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."}` `opened:{...}` `created:{...}` `encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."}` `needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."}` `field:{de:"Feld",en:"field"}` `value:{de:"Wert",en:"value"}` `addField:{de:"+ Feld",en:"+ field"}` `del:{de:"✕",en:"✕"}` `newField:{de:"neues Feld",en:"new field"}` `newValue:{de:"Wert",en:"value"}`

Wait, there's `addProv:{de:"+ Anbieter",en:"+ Provider"},` — no braces in strings. `del:{de:"✕",en:"✕"}` ok.

```
const tr=k=>T[k][L];
```
No braces.

```
title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");
```
No braces.

```
document.getElementById("h-open").textContent=tr("hOpen");
...
```
No braces.

```
let VAULT=null; // {meta, providers:{}}
```
Comment contains `{meta, providers:{}}` — balanced: `{` ... `{` `}` `}` → `{meta, providers:{}}` has `{`, `{`, `}`, `}` — balanced. 

Wait: `// {meta, providers:{}}` — chars: `{`, `meta, providers:`, `{`, `}`, `}`. That's open, open, close, close — balanced. Good.

```
const enc=new TextEncoder(), dec=new TextDecoder();
function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }
```
One pair. Balanced.

```
function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }
```
Balanced.

```
async function deriveKey(pw,salt){
  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);
  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"},km,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);
}
```
Braces: function pair; inside: `{name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"}` balanced; `{name:"AES-GCM",length:256}` balanced. Total: 3 open, 3 close. Balanced.

```
async function encryptObj(obj,pw){
  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));
  const key=await deriveKey(pw,salt);
  const ct=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv},key,enc.encode(JSON.stringify(obj,null,2))));
  const magic=enc.encode("SVPB1"); const out=new Uint8Array(5+16+12+ct.length);
  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out);
}
```
Function pair + `{name:"AES-GCM",iv}` pair. Balanced.

```
async function decryptB64(b64,pw){
  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!=="SVPB1") throw new Error("magic");
  const key=await deriveKey(pw,raw.slice(5,21));
  const pt=await crypto.subtle.decrypt({name:"AES-GCM",iv:raw.slice(21,33)},key,raw.slice(
