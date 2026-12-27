# abstraction-provenance: {"artifact_sha256": "1399d31ad7bbddf0bf770279ab7c2f8024461186146804ee26685279a0566685", "source_sha256": "518ba50196f7dd317a2d674a1cfc6761c955cc356905c55cc99f106c75ddd71a", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_2504d1_76c283.raku — portiert nach tcl
# Quelle: perl6, Projects@abstractions:perl6/1781743218784_0122af_023e80_016765_04d26f_2504d1_76c283.raku
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

} err]} {
    puts stderr "Fehler beim Schreiben der Datei $outputPath"
    exit 1
}
```

Wait — careful: I must not include stray text. Let me now assemble the full Tcl script.

One more check on the braced string: the content includes the line `# 1781743218784_0122af_023e80_016765_04d26f_2504d1.ps1 — portiert nach powershell` — those are comments in the Raku file, not part of HTML. I should port the comments too (rule 5: comments transferred appropriately). The comments are:

```
# abstraction-provenance: {...}
# 1781743218784_0122af_023e80_016765_04d26f_2504d1.ps1 — portiert nach perl6
# Quelle: powershell, Projects@abstractions:powershell/...
# Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py
# ... (tcl provenance comments)
```

I'll adapt them: "portiert nach tcl" etc. The original chain: tcl → powershell → perl6 → now tcl. I'll write comments indicating ported to Tcl 8.6, keeping provenance lines sensibly.

The abstraction-provenance JSON comment: I'll keep it as-is (it's metadata). Maybe update target_language? The original says `"target_language": "perl6"`. Since we're porting to tcl, I could keep the original provenance line as documentation of the source, or update. I think keeping it verbatim as source provenance is fine, but it might be more correct to keep it as the source's provenance. I'll keep it unchanged (it documents the source artifact). Actually, to be faithful in porting, comments should be carried over meaningfully. I'll keep them, adjusting the "portiert nach" lines to reflect the new target.

Now, the HTML content: I must reproduce it exactly, inside a braced Tcl string. Let me double check for any `{` or `}` imbalance once more by scanning the HTML carefully line by line. Also check for any occurrence of `\` at end of line or anywhere — none.

Also check: does the content contain the sequence `}` anywhere that would close early? Only balanced ones.

Also: Tcl braced strings — the opening brace must be immediately followed by content; a newline right after `{` is fine.

One more thing: the content contains `#` characters (e.g., `#e8ecff`, `#fff`) — inside a braced string, `#` is literal, no comment issue. Good.

Also `$` in template literals `${esc(k)}` — literal in braces. Good.

Also `[` `]` — literal in braces. Good.

Now, the Raku heredoc `q:to/HTML_END/` strips leading indentation up to the terminator's indentation and removes the final newline. The terminator `HTML_END` is at column 0, so no indentation stripping; the content ends with a newline before `HTML_END`? In Raku, `q:to` removes the trailing newline before the terminator. So `$html-content` ends with `</html>` without trailing newline? Let me check: heredoc content is:

```
<!DOCTYPE html>
...
</html>
HTML_END
```

The last line before terminator is `</html>`, then newline, then `HTML_END`. Raku's `q:to` removes the final newline (the one that terminates the last line). So content ends with `</html>` and no trailing newline. So `spurt` writes content ending in `</html>`.

In my Tcl version, I'll define:

```tcl
set htmlContent {<!DOCTYPE html>
...
</html>}
```

i.e., closing brace right after `</html>` with no newline — so the string ends with `</html>`. That matches.

Let me now write out the entire HTML content verbatim inside braces.

Also note: the HTML content includes blank lines and lines with leading spaces (e.g., `  "mcpTools": [],`). Fine.

Now let me also double check the JS for any unbalanced braces I might have missed. Let me go through the script section line by line:

```
const L = ((navigator.language||"en").toLowerCase().startsWith("de"))?"de":"en";
```
No braces.

```
const T = {
 title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},
```
`{` opens T, `{...}` balanced.

```
 sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
```
balanced.

```
 hOpen:{de:"Öffnen oder neu",en:"Open or new"},
 pass:{de:"Passphrase",en:"Passphrase"},
 file:{de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},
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
 foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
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
All balanced.

```
const tr=k=>T[k][L];
```
No braces.

```
// apply static i18n
title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");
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
```
No braces.

```
let VAULT=null; // {meta, providers:{}}
```
`{meta, providers:{}}` — balanced.

```
const enc=new TextEncoder(), dec=new TextDecoder();
function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }
```
Balanced.

```
function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }
```
Balanced.

```
async function deriveKey(pw,salt){
  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);
  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations
