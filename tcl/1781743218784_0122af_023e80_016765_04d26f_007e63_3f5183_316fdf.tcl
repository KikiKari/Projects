# abstraction-provenance: {"artifact_sha256": "63c2482626c493ea672e8d8e4d3dacc400dd793597351e01fff454f2cb079a85", "source_sha256": "316fdf55141c8692eb8af3ff9645e889fa5b951e2ebb9219a0b2482ce24396e0", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f5183.rb — portiert nach tcl
# Quelle: ruby, Projects@abstractions:ruby/1781743218784_0122af_023e80_016765_04d26f_007e63_3f5183.rb
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

" wait careful — let me re-read from the original:

```
   newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},
```
balanced.

```
   addProv:{de:"+ Anbieter",en:"+ Provider"},
```
balanced.

```
   hSave:{de:"Speichern / Export",en:"Save / Export"},
```
balanced.

```
   enc:{de:"Verschlüsseln",en:"Encrypt"},
```
balanced.

```
   dl:{de:"Als .svpb herunterladen",en:"Download as .svpb"},
```
balanced.

```
   exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
```
balanced.

```
   result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
```
balanced.

```
   foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
```
balanced.

```
   needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},
```
balanced.

```
   noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
```
balanced.

```
   bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
```
balanced.

```
   opened:{de:"Geöffnet.",en:"Opened."},
```
balanced.

```
   created:{de:"Neuer Vault angelegt.",en:"New vault created."},
```
balanced.

```
   encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
```
balanced.

```
   needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},
```
balanced.

```
   field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},
```
two pairs, balanced.

```
   addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},
```
two pairs, balanced.

```
   newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}
```
two pairs, balanced.

```
  };
```
-1 → depth 0. Good.

```
const tr=k=>T[k][L];
```
0 braces (square brackets).

```
// apply static i18n
```
```
title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");
```
0.

```
document.getElementById("h-open").textContent=tr("hOpen");
```
0.

```
document.getElementById("l-pass").textContent=tr("pass");
```
0.

```
document.getElementById("l-file").textContent=tr("file");
```
0.

```
blob.placeholder=tr("blob");
```
0.

```
openBtn.textContent=tr("open"); newBtn.textContent=tr("neu");
```
0.

```
document.getElementById("h-edit").textContent=tr("hEdit");
```
0.

```
newProv.placeholder=tr("newProv"); addProvBtn.textContent=tr("addProv");
```
0.

```
document.getElementById("h-save").textContent=tr("hSave");
```
0.

```
encBtn.textContent=tr("enc"); dlBtn.textContent=tr("dl"); expBtn.textContent=tr("exp");
```
0.

```
document.getElementById("l-result").textContent=tr("result");
```
0.

```
foot.textContent=tr("foot");
```
0.

```
let VAULT=null; // {meta, providers:{}}
```
Wait — this comment contains braces: `// {meta, providers:{}}` — +1 for `{`, then `{}` pair, then `}` — Let me count: `{meta, providers:{}}` — chars: `{` +1 (depth 1), `{` +1 (depth 2), `}` -1 (depth 1), `}` -1 (depth 0). Balanced! Good. Phew.

```
const enc=new TextEncoder(), dec=new TextDecoder();
```
0.

```
function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x
