// abstraction-provenance: {"artifact_sha256": "0919bb3b281ba1a2b562b909a489dca9073ca46b171bfe6ccff96cd64ed0b671", "source_sha256": "03648cc54f46178a6b3f19a80de75a8a1962162d8424882ba9df6c4a447779d7", "target_language": "c"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68_fd7cb3.tcl — portiert nach c
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_01e56d_d03c68_fd7cb3.tcl
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int append_bytes(char **buffer, size_t *length, size_t *capacity,
                        const char *data, size_t count)
{
    if (count > (size_t)-1 - *length - 1)
        return 0;

    size_t needed = *length + count + 1;
    if (needed > *capacity) {
        size_t new_capacity = *capacity ? *capacity : 4096;
        while (new_capacity < needed) {
            if (new_capacity > (size_t)-1 / 2) {
                new_capacity = needed;
                break;
            }
            new_capacity *= 2;
        }
        char *new_buffer = realloc(*buffer, new_capacity);
        if (!new_buffer)
            return 0;
        *buffer = new_buffer;
        *capacity = new_capacity;
    }

    memcpy(*buffer + *length, data, count);
    *length += count;
    (*buffer)[*length] = '\0';
    return 1;
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        const char *program = strrchr(argv[0], '/');
#ifdef _WIN32
        const char *backslash = strrchr(argv[0], '\\');
        if (!program || (backslash && backslash > program))
            program = backslash;
#endif
        fprintf(stderr, "Aufruf: %s <Ausgabedatei>\n",
                program ? program + 1 : argv[0]);
        return 1;
    }

    FILE *script_file = fopen(argv[0], "rb");
    if (!script_file) {
        perror(argv[0]);
        return 1;
    }

    char *html_content = NULL;
    size_t html_length = 0;
    size_t html_capacity = 0;
    char *line = NULL;
    size_t line_capacity = 0;
    ssize_t line_length;
    int in_html = 0;
    int failed = 0;

    while ((line_length = getline(&line, &line_capacity, script_file)) >= 0) {
        size_t content_length = (size_t)line_length;
        if (content_length && line[content_length - 1] == '\n')
            --content_length;
        if (content_length && line[content_length - 1] == '\r')
            --content_length;

        if (content_length == strlen("#HTML-BEGIN") &&
            memcmp(line, "#HTML-BEGIN", content_length) == 0) {
            in_html = 1;
            continue;
        }
        if (content_length == strlen("#HTML-END") &&
            memcmp(line, "#HTML-END", content_length) == 0) {
            in_html = 0;
            break;
        }
        if (in_html && content_length >= 6 &&
            memcmp(line, "#HTML#", 6) == 0) {
            if (!append_bytes(&html_content, &html_length, &html_capacity,
                              line + 6, content_length - 6) ||
                !append_bytes(&html_content, &html_length, &html_capacity,
                              "\n", 1)) {
                failed = 1;
                break;
            }
        }
    }

    if (ferror(script_file))
        failed = 1;
    free(line);
    fclose(script_file);

    if (failed) {
        free(html_content);
        fprintf(stderr, "Fehler beim Lesen der Quelldatei\n");
        return 1;
    }

    FILE *output_file = fopen(argv[1], "wb");
    if (!output_file ||
        (html_length && fwrite(html_content, 1, html_length, output_file) != html_length) ||
        (output_file && fclose(output_file) != 0)) {
        if (output_file)
            fclose(output_file);
        fprintf(stderr, "Fehler beim Schreiben der Datei %s\n", argv[1]);
        free(html_content);
        return 1;
    }

    free(html_content);
    return 0;
}

/*
#HTML-BEGIN
#HTML#<!DOCTYPE html>
#HTML#<script type="application/json" id="cowork-artifact-meta">
#HTML#{
#HTML#  "name": "Secret Vault Public",
#HTML#  "schemaVersion": 1,
#HTML#  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",
#HTML#  "mcpTools": [],
#HTML#  "mcpServerNames": []
#HTML#}
#HTML#</script>
#HTML#<html lang="de">
#HTML#<head>
#HTML#<meta charset="utf-8">
#HTML#<meta name="viewport" content="width=device-width, initial-scale=1">
#HTML#<title>Secret-Vault Public</title>
#HTML#<style>
#HTML#:root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}
#HTML#*{box-sizing:border-box;}
#HTML#body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}
#HTML#.wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}
#HTML#.brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}
#HTML#.mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}
#HTML#.mark:after{content:"";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}
#HTML#h1{font-size:21px;margin:0 0 0;font-weight:700;}
#HTML#.sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}
#HTML#.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}
#HTML#.card h2{font-size:14px;margin:0 0 10px;}
#HTML#label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}
#HTML#input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}
#HTML#textarea{min-height:90px;white-space:pre;overflow:auto;}
#HTML#.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}
#HTML#.btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}
#HTML#.btn:hover{transform:translateY(-1px);}
#HTML#.btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}
#HTML#.btn.sm{padding:5px 9px;font-size:12px;}
#HTML#.msg{font-size:12px;margin-left:6px;}
#HTML#.msg.ok{color:var(--ok);} .msg.err{color:var(--err);}
#HTML#.prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}
#HTML#.prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}
#HTML#.kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}
#HTML#.kv input{font-size:12px;padding:5px 7px;}
#HTML#.kv .k{color:var(--muted);font-weight:600;}
#HTML#.muted{color:var(--faint);font-size:13px;}
#HTML#.hide{display:none;}
#HTML#.foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}
#HTML#a{color:var(--accent);}
#HTML#</style>
#HTML#</head>
#HTML#<body>
#HTML#<div class="wrap">
#HTML#  <div class="brand"><div class="mark"></div><h1 id="title">Secret-Vault Public</h1></div>
#HTML#  <div class="sub" id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>
#HTML#
#HTML#  <div class="card">
#HTML#    <h2 id="h-open">Öffnen oder neu</h2>
#HTML#    <label class="lab" id="l-pass">Passphrase</label>
#HTML#    <input id="pass" type="password" placeholder="Passphrase…">
#HTML#    <label class="lab" id="l-file">Vault laden (Datei oder Base64 einfügen)</label>
#HTML#    <input id="file" type="file" accept=".svpb,.txt,.vault,.b64">
#HTML#    <textarea id="blob" placeholder="…oder Base64 hier einfügen"></textarea>
#HTML#    <div class="row" style="margin-top:10px">
#HTML#      <button class="btn primary" id="openBtn">Öffnen / Entschlüsseln</button>
#HTML#      <button class="btn" id="newBtn">Neuer leerer Vault</button>
#HTML#      <span class="msg" id="openMsg"></span>
#HTML#    </div>
#HTML#  </div>
#HTML#
#HTML#  <div class="card hide" id="editor">
#HTML#    <h2 id="h-edit">Inhalt</h2>
#HTML#    <div id="provs"></div>
#HTML#    <div class="row" style="margin-top:8px">
#HTML#      <input id="newProv" placeholder="Neuer Anbieter (Name)" style="max-width:280px">
#HTML#      <button class="btn sm" id="addProvBtn">+ Anbieter</button>
#HTML#    </div>
#HTML#  </div>
#HTML#
#HTML#  <div class="card hide" id="out">
#HTML#    <h2 id="h-save">Speichern / Export</h2>
#HTML#    <div class="row">
#HTML#      <button class="btn primary" id="encBtn">Verschlüsseln</button>
#HTML#      <button class="btn" id="dlBtn">Als .svpb herunterladen</button>
#HTML#      <button class="btn" id="expBtn">Klartext-JSON exportieren</button>
#HTML#      <span class="msg" id="saveMsg"></span>
#HTML#    </div>
#HTML#    <label class="lab" id="l-result">Ergebnis (zum Kopieren/Speichern)</label>
#HTML#    <textarea id="result" readonly></textarea>
#HTML#  </div>
#HTML#
#HTML#  <div class="foot" id="foot"></div>
#HTML#</div>
#HTML#
#HTML#<script>
#HTML#const L = ((navigator.language||"en").toLowerCase().startsWith("de"))?"de":"en";
#HTML#const T = {
#HTML# title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},
#HTML# sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
#HTML# hOpen:{de:"Öffnen oder neu",en:"Open or new"},
#HTML# pass:{de:"Passphrase",en:"Passphrase"},
#HTML# file:{de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},
#HTML# blob:{de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},
#HTML# open:{de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},
#HTML# neu:{de:"Neuer leerer Vault",en:"New empty vault"},
#HTML# hEdit:{de:"Inhalt",en:"Content"},
#HTML# newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},
#HTML# addProv:{de:"+ Anbieter",en:"+ Provider"},
#HTML# hSave:{de:"Speichern / Export",en:"Save / Export"},
#HTML# enc:{de:"Verschlüsseln",en:"Encrypt"},
#HTML# dl:{de:"Als .svpb herunterladen",en:"Download as .svpb"},
#HTML# exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
#HTML# result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
#HTML# foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
#HTML# needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},
#HTML# noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
#HTML# bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
#HTML# opened:{de:"Geöffnet.",en:"Opened."},
#HTML# created:{de:"Neuer Vault angelegt.",en:"New vault created."},
#HTML# encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
#HTML# needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},
#HTML# field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},
#HTML# addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},
#HTML# newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}
#HTML#};
#HTML#const tr=k=>T[k][L];
#HTML#// apply static i18n
#HTML#title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");
#HTML#document.getElementById("h-open").textContent=tr("hOpen");
#HTML#document.getElementById("l-pass").textContent=tr("pass");
#HTML#document.getElementById("l-file").textContent=tr("file");
#HTML#blob.placeholder=tr("blob");
#HTML#openBtn.textContent=tr("open"); newBtn.textContent=tr("neu");
#HTML#document.getElementById("h-edit").textContent=tr("hEdit");
#HTML#newProv.placeholder=tr("newProv"); addProvBtn.textContent=tr("addProv");
#HTML#document.getElementById("h-save").textContent=tr("hSave");
#HTML#encBtn.textContent=tr("enc"); dlBtn.textContent=tr("dl"); expBtn.textContent=tr("exp");
#HTML#document.getElementById("l-result").textContent=tr("result");
#HTML#foot.textContent=tr("foot");
#HTML#
#HTML#let VAULT=null; // {meta, providers:{}}
#HTML#
#HTML#const enc=new TextEncoder(), dec=new TextDecoder();
#HTML#function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }
#HTML#function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }
#HTML#async function deriveKey(pw,salt){
#HTML#  const km=await crypto.subtle.importKey("raw",enc.encode(pw),"PBKDF2",false,["deriveKey"]);
#HTML#  return crypto.subtle.deriveKey({name:"PBKDF2",salt: new Uint8Array(salt),iterations:210000,hash:"SHA-256"},km,{name:"AES-GCM",length:256},false,["encrypt","decrypt"]);
#HTML#}
#HTML#async function encryptObj(obj,pw){
#HTML#  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));
#HTML#  const key=await deriveKey(pw,salt);
#HTML#  const ct=new Uint8Array(await crypto.subtle.encrypt({name:"AES-GCM",iv},key,enc.encode(JSON.stringify(obj,null,2))));
#HTML#  const magic=enc.encode("SVPB1"); const out=new Uint8Array(5+16+12+ct.length);
#HTML#  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out);
#HTML#}
#HTML#async function decryptB64(b64,pw){
#HTML#  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!=="SVPB1") throw new Error("magic");
#HTML#  const key=await deriveKey(pw,raw.slice(5,21));
#HTML#  const pt=await crypto.subtle.decrypt({name:"AES-GCM",iv:raw.slice(21,33)},key,raw.slice(33));
#HTML#  return JSON.parse(dec.decode(pt));
#HTML#}
#HTML#function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}
#HTML#
#HTML#function renderEditor(){
#HTML#  document.getElementById("editor").classList.remove("hide");
#HTML#  document.getElementById("out").classList.remove("hide");
#HTML#  const P=VAULT.providers||{}; const root=document.getElementById("provs"); root.innerHTML="";
#HTML#  Object.keys(P).forEach(name=>{
#HTML#    const d=document.createElement("div"); d.className="prov";
#HTML#    let rows="";
#HTML#    Object.keys(P[name]).forEach(k=>{ rows+=`<div class="kv"><span class="k">${esc(k)}</span><input data-p="${esc(name)}" data-k="${esc(k)}" value="${esc(P[name][k])}"><button class="btn sm" data-del="${esc(name)}|${esc(k)}">${tr("del")}</button></div>`; });
#HTML#    d.innerHTML=`<h3>${esc(name)} <button class="btn sm" data-delp="${esc(name)}">${tr("del")}</button></h3>${rows}
#HTML#      <div class="row" style="margin-top:6px"><input class="nf" data-np="${esc(name)}" placeholder="${tr("newField")}" style="max-width:180px"><input class="nv" data-np="${esc(name)}" placeholder="${tr("newValue")}" style="max-width:260px"><button class="btn sm" data-addf="${esc(name)}">${tr("addField")}</button></div>`;
#HTML#    root.appendChild(d);
#HTML#  });
#HTML#  root.querySelectorAll("input[data-k]").forEach(i=>i.onchange=()=>{ VAULT.providers[i.dataset.p][i.dataset.k]=i.value; });
#HTML#  root.querySelectorAll("button[data-del]").forEach(b=>b.onclick=()=>{ const [p,k]=b.dataset.del.split("|"); delete VAULT.providers[p][k]; renderEditor(); });
#HTML#  root.querySelectorAll("button[data-delp]").forEach(b=>b.onclick=()=>{ delete VAULT.providers[b.dataset.delp]; renderEditor(); });
#HTML#  root.querySelectorAll("button[data-addf]").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np="${CSS.escape(p)}"]`).value.trim(); const nv=root.querySelector(`.nv[data-np="${CSS.escape(p)}"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });
#HTML#}
#HTML#
#HTML#document.getElementById("file").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };
#HTML#openBtn.onclick=async()=>{
#HTML#  const m=document.getElementById("openMsg"); m.className="msg"; m.textContent="";
#HTML#  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
#HTML#  if(!blob.value.trim()){ m.className="msg err"; m.textContent=tr("noInput"); return; }
#HTML#  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className="msg ok"; m.textContent=tr("opened"); }
#HTML#  catch(err){ m.className="msg err"; m.textContent=tr("bad"); }
#HTML#};
#HTML#newBtn.onclick=()=>{
#HTML#  const m=document.getElementById("openMsg");
#HTML#  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
#HTML#  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();
#HTML#  m.className="msg ok"; m.textContent=tr("created");
#HTML#};
#HTML#addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };
#HTML#encBtn.onclick=async()=>{
#HTML#  const m=document.getElementById("saveMsg"); m.className="msg";
#HTML#  if(!VAULT){ m.className="msg err"; m.textContent=tr("needOpen"); return; }
#HTML#  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
#HTML#  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");
#HTML#};
#HTML#dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:"text/plain"}); const u=URL.createObjectURL(b); const a=document.createElement("a"); a.href=u; a.download="vault.svpb"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };
#HTML#expBtn.onclick=()=>{ if(!VAULT)return; result.value=JSON.stringify(VAULT,null,2); };
#HTML#</script>
#HTML#</body>
#HTML#</html>
#HTML-END
*/
