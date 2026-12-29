// abstraction-provenance: {"artifact_sha256": "9b0ca00ff0fb5a55163b327cd41de05465e42a66d7815af6dfb5c02e349b140c", "source_sha256": "2a82782dc0bc8e7bc041efbc542fd6f2c6d8be90ca245422d2b709c3e5030641", "target_language": "c"}
// 1781743218784.html — portiert nach c
// Quelle: html, Projects@secret-vault-public:secret-vault-public/versions/1781743218784.html
// Erzeugt: 2026-12-29 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void write_head(FILE *out) {
    fprintf(out, "<!DOCTYPE html>\n");
    fprintf(out, "<script type=\"application/json\" id=\"cowork-artifact-meta\">\n");
    fprintf(out, "{\n");
    fprintf(out, "  \"name\": \"Secret Vault Public\",\n");
    fprintf(out, "  \"schemaVersion\": 1,\n");
    fprintf(out, "  \"description\": \"Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.\",\n");
    fprintf(out, "  \"mcpTools\": [],\n");
    fprintf(out, "  \"mcpServerNames\": []\n");
    fprintf(out, "}\n");
    fprintf(out, "</script>\n");
    fprintf(out, "<html lang=\"de\">\n<head>\n");
    fprintf(out, "<meta charset=\"utf-8\">\n");
    fprintf(out, "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n");
    fprintf(out, "<title>Secret-Vault Public</title>\n");
    fprintf(out, "<style>\n");
    fprintf(out, ":root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}\n");
    fprintf(out, "*{box-sizing:border-box;}\n");
    fprintf(out, "body{margin:0;font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100%% -10%%,#e8ecff 0%%,rgba(232,236,255,0) 55%%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%%);background-attachment:fixed;}\n");
    fprintf(out, ".wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}\n");
    fprintf(out, ".brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}\n");
    fprintf(out, ".mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}\n");
    fprintf(out, ".mark:after{content:\"\";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}\n");
    fprintf(out, "h1{font-size:21px;margin:0;font-weight:700;}\n");
    fprintf(out, ".sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}\n");
    fprintf(out, ".card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}\n");
    fprintf(out, ".card h2{font-size:14px;margin:0 0 10px;}\n");
    fprintf(out, "label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}\n");
    fprintf(out, "input,textarea{width:100%%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}\n");
    fprintf(out, "textarea{min-height:90px;white-space:pre;overflow:auto;}\n");
    fprintf(out, ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}\n");
    fprintf(out, ".btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}\n");
    fprintf(out, ".btn:hover{transform:translateY(-1px);}\n");
    fprintf(out, ".btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}\n");
    fprintf(out, ".btn.sm{padding:5px 9px;font-size:12px;}\n");
    fprintf(out, ".msg{font-size:12px;margin-left:6px;}\n");
    fprintf(out, ".msg.ok{color:var(--ok);} .msg.err{color:var(--err);}\n");
    fprintf(out, ".prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}\n");
    fprintf(out, ".prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}\n");
    fprintf(out, ".kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}\n");
    fprintf(out, ".kv input{font-size:12px;padding:5px 7px;}\n");
    fprintf(out, ".kv .k{color:var(--muted);font-weight:600;}\n");
    fprintf(out, ".muted{color:var(--faint);font-size:13px;}\n");
    fprintf(out, ".hide{display:none;}\n");
    fprintf(out, ".foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}\n");
    fprintf(out, "a{color:var(--accent);}\n");
    fprintf(out, "</style>\n");
    fprintf(out, "</head>\n<body>\n");
}

static void write_body_structure(FILE *out) {
    fprintf(out, "<div class=\"wrap\">\n");
    fprintf(out, "  <div class=\"brand\"><div class=\"mark\"></div><h1 id=\"title\">Secret-Vault Public</h1></div>\n");
    fprintf(out, "  <div class=\"sub\" id=\"sub\">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>\n\n");

    fprintf(out, "  <div class=\"card\">\n");
    fprintf(out, "    <h2 id=\"h-open\">Öffnen oder neu</h2>\n");
    fprintf(out, "    <label class=\"lab\" id=\"l-pass\">Passphrase</label>\n");
    fprintf(out, "    <input id=\"pass\" type=\"password\" placeholder=\"Passphrase…\">\n");
    fprintf(out, "    <label class=\"lab\" id=\"l-file\">Vault laden (Datei oder Base64 einfügen)</label>\n");
    fprintf(out, "    <input id=\"file\" type=\"file\" accept=\".svpb,.txt,.vault,.b64\">\n");
    fprintf(out, "    <textarea id=\"blob\" placeholder=\"…oder Base64 hier einfügen\"></textarea>\n");
    fprintf(out, "    <div class=\"row\" style=\"margin-top:10px\">\n");
    fprintf(out, "      <button class=\"btn primary\" id=\"openBtn\">Öffnen / Entschlüsseln</button>\n");
    fprintf(out, "      <button class=\"btn\" id=\"newBtn\">Neuer leerer Vault</button>\n");
    fprintf(out, "      <span class=\"msg\" id=\"openMsg\"></span>\n");
    fprintf(out, "    </div>\n");
    fprintf(out, "  </div>\n\n");

    fprintf(out, "  <div class=\"card hide\" id=\"editor\">\n");
    fprintf(out, "    <h2 id=\"h-edit\">Inhalt</h2>\n");
    fprintf(out, "    <div id=\"provs\"></div>\n");
    fprintf(out, "    <div class=\"row\" style=\"margin-top:8px\">\n");
    fprintf(out, "      <input id=\"newProv\" placeholder=\"Neuer Anbieter (Name)\" style=\"max-width:280px\">\n");
    fprintf(out, "      <button class=\"btn sm\" id=\"addProvBtn\">+ Anbieter</button>\n");
    fprintf(out, "    </div>\n");
    fprintf(out, "  </div>\n\n");

    fprintf(out, "  <div class=\"card hide\" id=\"out\">\n");
    fprintf(out, "    <h2 id=\"h-save\">Speichern / Export</h2>\n");
    fprintf(out, "    <div class=\"row\">\n");
    fprintf(out, "      <button class=\"btn primary\" id=\"encBtn\">Verschlüsseln</button>\n");
    fprintf(out, "      <button class=\"btn\" id=\"dlBtn\">Als .svpb herunterladen</button>\n");
    fprintf(out, "      <button class=\"btn\" id=\"expBtn\">Klartext-JSON exportieren</button>\n");
    fprintf(out, "      <span class=\"msg\" id=\"saveMsg\"></span>\n");
    fprintf(out, "    </div>\n");
    fprintf(out, "    <label class=\"lab\" id=\"l-result\">Ergebnis (zum Kopieren/Speichern)</label>\n");
    fprintf(out, "    <textarea id=\"result\" readonly></textarea>\n");
    fprintf(out, "  </div>\n\n");

    fprintf(out, "  <div class=\"foot\" id=\"foot\"></div>\n");
    fprintf(out, "</div>\n");
}

static void write_script(FILE *out) {
    fprintf(out, "<script>\n");
    fprintf(out, "const L = ((navigator.language||\"en\").toLowerCase().startsWith(\"de\"))?\"de\":\"en\";\n");
    fprintf(out, "const T = {\n");
    fprintf(out, " title:{de:\"Secret-Vault Public\",en:\"Secret-Vault Public\"},\n");
    fprintf(out, " sub:{de:\"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.\",en:\"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server.\"},\n");
    fprintf(out, " hOpen:{de:\"Öffnen oder neu\",en:\"Open or new\"},\n");
    fprintf(out, " pass:{de:\"Passphrase\",en:\"Passphrase\"},\n");
    fprintf(out, " file:{de:\"Vault laden (Datei oder Base64 einfügen)\",en:\"Load vault (file or paste Base64)\"},\n");
    fprintf(out, " blob:{de:\"…oder Base64 hier einfügen\",en:\"…or paste Base64 here\"},\n");
    fprintf(out, " open:{de:\"Öffnen / Entschlüsseln\",en:\"Open / Decrypt\"},\n");
    fprintf(out, " neu:{de:\"Neuer leerer Vault\",en:\"New empty vault\"},\n");
    fprintf(out, " hEdit:{de:\"Inhalt\",en:\"Content\"},\n");
    fprintf(out, " newProv:{de:\"Neuer Anbieter (Name)\",en:\"New provider (name)\"},\n");
    fprintf(out, " addProv:{de:\"+ Anbieter\",en:\"+ Provider\"},\n");
    fprintf(out, " hSave:{de:\"Speichern / Export\",en:\"Save / Export\"},\n");
    fprintf(out, " enc:{de:\"Verschlüsseln\",en:\"Encrypt\"},\n");
    fprintf(out, " dl:{de:\"Als .svpb herunterladen\",en:\"Download as .svpb\"},\n");
    fprintf(out, " exp:{de:\"Klartext-JSON exportieren\",en:\"Export plaintext JSON\"},\n");
    fprintf(out, " result:{de:\"Ergebnis (zum Kopieren/Speichern)\",en:\"Result (to copy/save)\"},\n");
    fprintf(out, " foot:{de:\"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.\",en:\"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it.\"},\n");
    fprintf(out, " needPass:{de:\"Passphrase eingeben.\",en:\"Enter a passphrase.\"},\n");
    fprintf(out, " noInput:{de:\"Datei laden oder Base64 einfügen.\",en:\"Load a file or paste Base64.\"},\n");
    fprintf(out, " bad:{de:\"Falsche Passphrase oder ungültiger Vault.\",en:\"Wrong passphrase or invalid vault.\"},\n");
    fprintf(out, " opened:{de:\"Geöffnet.\",en:\"Opened.\"},\n");
    fprintf(out, " created:{de:\"Neuer Vault angelegt.\",en:\"New vault created.\"},\n");
    fprintf(out, " encrypted:{de:\"Verschlüsselt — unten kopieren oder herunterladen.\",en:\"Encrypted — copy below or download.\"},\n");
    fprintf(out, " needOpen:{de:\"Erst öffnen/anlegen.\",en:\"Open/create first.\"},\n");
    fprintf(out, " field:{de:\"Feld\",en:\"field\"}, value:{de:\"Wert\",en:\"value\"},\n");
    fprintf(out, " addField:{de:\"+ Feld\",en:\"+ field\"}, del:{de:\"✕\",en:\"✕\"},\n");
    fprintf(out, " newField:{de:\"neues Feld\",en:\"new field\"}, newValue:{de:\"Wert\",en:\"value\"}\n");
    fprintf(out, "};\n");
    fprintf(out, "const tr=k=>T[k][L];\n");
    fprintf(out, "// apply static i18n\n");
    fprintf(out, "title.textContent=tr(\"title\"); sub.textContent=tr(\"sub\"); document.title=tr(\"title\");\n");
    fprintf(out, "document.getElementById(\"h-open\").textContent=tr(\"hOpen\");\n");
    fprintf(out, "document.getElementById(\"l-pass\").textContent=tr(\"pass\");\n");
    fprintf(out, "document.getElementById(\"l-file\").textContent=tr(\"file\");\n");
    fprintf(out, "blob.placeholder=tr(\"blob\");\n");
    fprintf(out, "openBtn.textContent=tr(\"open\"); newBtn.textContent=tr(\"neu\");\n");
    fprintf(out, "document.getElementById(\"h-edit\").textContent=tr(\"hEdit\");\n");
    fprintf(out, "newProv.placeholder=tr(\"newProv\"); addProvBtn.textContent=tr(\"addProv\");\n");
    fprintf(out, "document.getElementById(\"h-save\").textContent=tr(\"hSave\");\n");
    fprintf(out, "encBtn.textContent=tr(\"enc\"); dlBtn.textContent=tr(\"dl\"); expBtn.textContent=tr(\"exp\");\n");
    fprintf(out, "document.getElementById(\"l-result\").textContent=tr(\"result\");\n");
    fprintf(out, "foot.textContent=tr(\"foot\");\n\n");

    fprintf(out, "let VAULT=null; // {meta, providers:{}}\n\n");
    fprintf(out, "const enc=new TextEncoder(), dec=new TextDecoder();\n");
    fprintf(out, "function u8b64(u8){ let s=\"\"; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }\n");
    fprintf(out, "function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }\n");
    fprintf(out, "async function deriveKey(pw,salt){\n");
    fprintf(out, "  const km=await crypto.subtle.importKey(\"raw\",enc.encode(pw),\"PBKDF2\",false,[\"deriveKey\"]);\n");
    fprintf(out, "  return crypto.subtle.deriveKey({name:\"PBKDF2\",salt,iterations:210000,hash:\"SHA-256\"},km,{name:\"AES-GCM\",length:256},false,[\"encrypt\",\"decrypt\"]);\n");
    fprintf(out, "}\n");
    fprintf(out, "async function encryptObj(obj,pw){\n");
    fprintf(out, "  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));\n");
    fprintf(out, "  const key=await deriveKey(pw,salt);\n");
    fprintf(out, "  const ct=new Uint8Array(await crypto.subtle.encrypt({name:\"AES-GCM\",iv},key,enc.encode(JSON.stringify(obj,null,2))));\n");
    fprintf(out, "  const magic=enc.encode(\"SVPB1\"); const out=new Uint8Array(5+16+12+ct.length);\n");
    fprintf(out, "  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out);\n");
    fprintf(out, "}\n");
    fprintf(out, "async function decryptB64(b64,pw){\n");
    fprintf(out, "  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!==\"SVPB1\") throw new Error(\"magic\");\n");
    fprintf(out, "  const key=await deriveKey(pw,raw.slice(5,21));\n");
    fprintf(out, "  const pt=await crypto.subtle.decrypt({name:\"AES-GCM\",iv:raw.slice(21,33)},key,raw.slice(33));\n");
    fprintf(out, "  return JSON.parse(dec.decode(pt));\n");
    fprintf(out, "}\n");
    fprintf(out, "function esc(s){return (s==null?\"\":String(s)).replace(/[&<>\\\"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','\\\"':'&quot;'}[c]));}\n\n");

    fprintf(out, "function renderEditor(){\n");
    fprintf(out, "  document.getElementById(\"editor\").classList.remove(\"hide\");\n");
    fprintf(out, "  document.getElementById(\"out\").classList.remove(\"hide\");\n");
    fprintf(out, "  const P=VAULT.providers||{}; const root=document.getElementById(\"provs\"); root.innerHTML=\"\";\n");
    fprintf(out, "  Object.keys(P).forEach(name=>{\n");
    fprintf(out, "    const d=document.createElement(\"div\"); d.className=\"prov\";\n");
    fprintf(out, "    let rows=\"\";\n");
    fprintf(out, "    Object.keys(P[name]).forEach(k=>{ rows+=`<div class=\\\"kv\\\"><span class=\\\"k\\\">${esc(k)}</span><input data-p=\\\"${esc(name)}\\\" data-k=\\\"${esc(k)}\\\" value=\\\"${esc(P[name][k])}\\\"><button class=\\\"btn sm\\\" data-del=\\\"${esc(name)}|${esc(k)}\\\">${tr(\\\"del\\\")}</button></div>`; });\n");
    fprintf(out, "    d.innerHTML=`<h3>${esc(name)} <button class=\\\"btn sm\\\" data-delp=\\\"${esc(name)}\\\">${tr(\\\"del\\\")}</button></h3>${rows}\n");
    fprintf(out, "      <div class=\\\"row\\\" style=\\\"margin-top:6px\\\"><input class=\\\"nf\\\" data-np=\\\"${esc(name)}\\\" placeholder=\\\"${tr(\\\"newField\\\")}\\\" style=\\\"max-width:180px\\\"><input class=\\\"nv\\\" data-np=\\\"${esc(name)}\\\" placeholder=\\\"${tr(\\\"newValue\\\")}\\\" style=\\\"max-width:260px\\\"><button class=\\\"btn sm\\\" data-addf=\\\"${esc(name)}\\\">${tr(\\\"addField\\\")}</button></div>`;\n");
    fprintf(out, "    root.appendChild(d);\n");
    fprintf(out, "  });\n");
    fprintf(out, "  root.querySelectorAll(\"input[data-k]\").forEach(i=>i.onchange=()=>{ VAULT.providers[i.dataset.p][i.dataset.k]=i.value; });\n");
    fprintf(out, "  root.querySelectorAll(\"button[data-del]\").forEach(b=>b.onclick=()=>{ const [p,k]=b.dataset.del.split(\"|\"); delete VAULT.providers[p][k]; renderEditor(); });\n");
    fprintf(out, "  root.querySelectorAll(\"button[data-delp]\").forEach(b=>b.onclick=()=>{ delete VAULT.providers[b.dataset.delp]; renderEditor(); });\n");
    fprintf(out, "  root.querySelectorAll(\"button[data-addf]\").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np=\\\"${CSS.escape(p)}\\\"]`).value.trim(); const nv=root.querySelector(`.nv[data-np=\\\"${CSS.escape(p)}\\\"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });\n");
    fprintf(out, "}\n\n");

    fprintf(out, "document.getElementById(\"file\").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };\n");
    fprintf(out, "openBtn.onclick=async()=>{\n");
    fprintf(out, "  const m=document.getElementById(\"openMsg\"); m.className=\"msg\"; m.textContent=\"\";\n");
    fprintf(out, "  if(!pass.value){ m.className=\"msg err\"; m.textContent=tr(\"needPass\"); return; }\n");
    fprintf(out, "  if(!blob.value.trim()){ m.className=\"msg err\"; m.textContent=tr(\"noInput\"); return; }\n");
    fprintf(out, "  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className=\"msg ok\"; m.textContent=tr(\"opened\"); }\n");
    fprintf(out, "  catch(err){ m.className=\"msg err\"; m.textContent=tr(\"bad\"); }\n");
    fprintf(out, "};\n");
    fprintf(out, "newBtn.onclick=()=>{\n");
    fprintf(out, "  const m=document.getElementById(\"openMsg\");\n");
    fprintf(out, "  if(!pass.value){ m.className=\"msg err\"; m.textContent=tr(\"needPass\"); return; }\n");
    fprintf(out, "  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:\"SVPB1\"},providers:{}}; renderEditor();\n");
    fprintf(out, "  m.className=\"msg ok\"; m.textContent=tr(\"created\");\n");
    fprintf(out, "};\n");
    fprintf(out, "addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=\"\"; renderEditor(); } };\n");
    fprintf(out, "encBtn.onclick=async()=>{\n");
    fprintf(out, "  const m=document.getElementById(\"saveMsg\"); m.className=\"msg\";\n");
    fprintf(out, "  if(!VAULT){ m.className=\"msg err\"; m.textContent=tr(\"needOpen\"); return; }\n");
    fprintf(out, "  if(!pass.value){ m.className=\"msg err\"; m.textContent=tr(\"needPass\"); return; }\n");
    fprintf(out, "  result.value=await encryptObj(VAULT,pass.value); m.className=\"msg ok\"; m.textContent=tr(\"encrypted\");\n");
    fprintf(out, "};\n");
    fprintf(out, "dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:\"text/plain\"}); const u=URL.createObjectURL(b); const a=document.createElement(\"a\"); a.href=u; a.download=\"vault.svpb\"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };\n");
    fprintf(out, "expBtn.onclick=()=>{ if(!VAULT)return; result.value=JSON.stringify(VAULT,null,2); };\n");
    fprintf(out, "</script>\n");
    fprintf(out, "</body>\n</html>\n");
}

int main(int argc, char *argv[]) {
    const char *out_path = (argc > 1) ? argv[1] : "-";
    FILE *out = (strcmp(out_path, "-") == 0) ? stdout : fopen(out_path, "w");
    if (!out) {
        fprintf(stderr, "Fehler: Kann '%s' nicht öffnen\n", out_path);
        return 1;
    }

    write_head(out);
    write_body_structure(out);
    write_script(out);

    if (out != stdout) {
        fclose(out);
    }
    return 0;
}
