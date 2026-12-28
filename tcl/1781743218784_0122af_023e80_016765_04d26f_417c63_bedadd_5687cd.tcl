# abstraction-provenance: {"artifact_sha256": "174d611ea215ddd24b5e1b0c141e78903c5c5febcdcf7943a2d10bc6c1b1fda6", "source_sha256": "5687cd282f9ddef21fd15e3316cf8366d5bfca2212690dd64c90b20ea8ed5994", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.java — portiert nach tcl
# Quelle: java, Projects@abstractions:java/1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.java
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

<button class="btn primary" id="encBtn">Verschlüsseln</button>` — 0
`      <button class="btn" id="dlBtn">Als .svpb herunterladen</button>` — 0
`      <button class="btn" id="expBtn">Klartext-JSON exportieren</button>` — 0
`      <span class="msg" id="saveMsg"></span>` — 0
`    </div>` — 0
`    <label class="lab" id="l-result">Ergebnis (zum Kopieren/Speichern)</label>` — 0
`    <textarea id="result" readonly></textarea>` — 0
`  </div>` — 0
`` — 0
`  <div class="foot" id="foot"></div>` — 0
`</div>` — 0
`` — 0
`<script>` — 0

JS lines:
`const L = ((navigator.language||"en").toLowerCase().startsWith("de"))?"de":"en";` — 0
`const T = {` — +1
` title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},` — 0
` sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},` — 0
` hOpen:{de:"Öffnen oder neu",en:"Open or new"},` — 0
` pass:{de:"Passphrase",en:"Passphrase"},` — 0
` file:{de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},` — 0
` blob:{de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},` — 0
` open:{de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},` — 0
` neu:{de:"Neuer leerer Vault",en:"New empty vault"},` — 0
` hEdit:{de:"Inhalt",en:"Content"},` — 0
` newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},` — 0
` addProv:{de:"+ Anbieter",en:"+ Provider"},` — 0
` hSave:{de:"Speichern / Export",en:"Save / Export"},` — 0
` enc:{de:"Verschlüsseln",en:"Encrypt"},` — 0
` dl:{de:"Als .svpb herunterladen",en:"Download as .svpb"},` — 0
` exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},` — 0
` result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},` — 0
` foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},` — 0
` needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},` — 0
` noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},` — 0
` bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},` — 0
` opened:{de:"Geöffnet.",en:"Opened."},` — 0
` created:{de:"Neuer Vault angelegt.",en:"New vault created."},` — 0
` encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},` — 0
` needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},` — 0
` field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},` — 0
` addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},` — 0
` newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}` — 0
`};` — -1 (0)
`const tr=k=>T[k][L];` — 0
`// apply static i18n` — 0
`title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");` — 0
`document.getElementById("h-open").textContent=tr("hOpen");` — 0
`document.getElementById("l-pass").textContent=tr("pass");` — 0
`document.getElementById("l-file").textContent=tr("file");` — 0
`blob.placeholder=tr("blob");` — 0
`openBtn.textContent=tr("open"); newBtn.textContent=tr("neu");` — 0
`document.getElementById("h-edit").textContent=tr("hEdit");` — 0
`newProv.placeholder=tr("newProv"); addProvBtn.textContent=tr("addProv");` — 0
`document.getElementById("h-save").textContent=tr("hSave");` — 0
`encBtn.textContent=tr("enc"); dlBtn.textContent=tr("dl"); expBtn.textContent=tr("exp");` — 0
`document.getElementById("l-result").textContent=tr("result");` — 0
`foot.textContent=tr("foot");` — 0
`` — 0
`let VAULT=null; // {meta, providers:{}}` — 0 (balanced in comment)
`` — 0
`const enc=new TextEncoder(), dec=new TextDecoder();` — 0
`function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }` — +1 -1 = 0 ✓
`function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }` — 0 ✓
`async function deriveKey(pw,salt){` — +1
`  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);` — 0
`  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"},km,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);` — 0 (two balanced pairs)
`}` — -1 → 0 ✓
`async function encryptObj(obj,pw){` — +1
`  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));` — 0
`  const key=await deriveKey(pw,salt);` — 0
`  const ct=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv},key,enc.encode(JSON.stringify(obj,null,2))));` — 0
`  const magic=enc.encode("SVPB1"); const out=new Uint8Array(5+16+12+ct.length);` — 0
`  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out);` — 0
`}` — -1 → 0 ✓
`async function decryptB64(b64,pw){` — +1
`  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!=="SVPB1") throw new Error("magic");` — 0
`  const key=await deriveKey(pw,raw.slice(5,21));` — 0
`  const pt=await crypto.subtle.decrypt({name:"AES-GCM",iv:raw.slice(21,33)},key,raw.slice(33));` — 0
`  return JSON.parse(dec.decode(pt));` — 0
`}` — -1 → 0 ✓
`function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}` — +1 (after esc(s)) ... `{'&':...}` balanced ... `}` at end -1 → 0 ✓
`` — 0
`
