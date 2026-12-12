# abstraction-provenance: {"artifact_sha256": "6e628c705c63a80c665fc2cc35b7a7de32fac1da82d90adaf1ba38673b908247", "source_sha256": "a0b487196beb0d89f79ab99299e74d755cc442888c2526665f59996a1b54e7f2", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f.sh — portiert nach tcl
# Quelle: shell, Projects@abstractions:shell/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f.sh
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

- no backslash.
  - `encodeURIComponent`? not present.
  - `data-del="${esc(name)}|${esc(k)}"` — no.
  - `new Date().toISOString().slice(0,10)` — no.
  - `tr("needPass")` etc — no.
  - `.replace(/[&<>"]/g,c=>({...}[c]))` — regex has no backslash.
  - `String.fromCharCode` — fine.

Braces: The HTML body has attributes like `style="max-width:280px"` — no braces. The `<script>` JSON: `{ "name": ..., }` braces balanced. CSS braces balanced. JS braces — I'll count carefully line by line for balance.

Also important: `${...}` appears inside JS template literals: `${esc(k)}`, `${esc(name)}`, `${tr("del")}`, `${rows}`, `${tr("newField")}`, `${tr("newValue")}`, `${tr("addField")}`. In Tcl braced strings, `$` is literal — fine.

Brace balance check for the JS section (I'll go line by line):

Line: `const L = ((navigator.language||"en").toLowerCase().startsWith("de"))?"de":"en";` — 0 net braces: `((...))` parentheses not braces. Good: `{` count 0.

`const T = {` — +1 (depth 1). Then entries like ` title:{de:"...",en:"..."},` — each opens/closes: `{de:...}` +1 then -1 → net 0 per line, depth stays 1 at line end. Lines: `title...`, `sub...`, `hOpen...`, `pass...`, `file...`, `blob...`, `open...`, `neu...`, `hEdit...`, `newProv...`, `addProv...`, `hSave...`, `enc...`, `dl...`, `exp...`, `result...`, `foot...`, `needPass...`, `noInput...`, `bad...`, `opened...`, `created...`, `encrypted...`, `needOpen...`, `field...`, `value...`, `addField...`, `del...`, `newField...`, `newValue...` — all `{de:...,en:...}` balanced. Then `};` — -1 → depth 0.

`const tr=k=>T[k][L];` — 0.

`// apply static i18n` — 0. Then `title.textContent=tr("title"); ...` lines — 0 braces each. `document.getElementById("h-open").textContent=tr("hOpen");` — 0. Etc.

`let VAULT=null; // {meta, providers:{}}` — comment contains `{meta, providers:{}}` — balanced: `{` then `}` then `{` `}` → net 0, depth returns 0. Good.

`const enc=new TextEncoder(), dec=new TextDecoder();` — 0.
`function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }` — `{` open, `}` close: 1→0. Good.
`function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }` — balanced.
`async function deriveKey(pw,salt){` — depth 1.
`  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);` — 0.
`  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"},km,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);` — `{...}` `{...}` balanced.
`}` — 0.
`async function encryptObj(obj,pw){` — 1.
`  const salt=..., iv=...;` — 0.
`  const key=await deriveKey(pw,salt);` — 0.
`  const ct=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv},key,enc.encode(JSON.stringify(obj,null,2))));` — `{...}` balanced.
`  const magic=enc.encode("SVPB1"); const out=new Uint8Array(5+16+12+ct.length);` — 0.
`  out.set(magic,
