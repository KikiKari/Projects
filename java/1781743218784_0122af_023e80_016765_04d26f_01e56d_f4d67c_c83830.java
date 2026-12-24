// abstraction-provenance: {"artifact_sha256": "15d6a0b15553e6611466bb743fb86bd4b5c6f5f4f5a96fb6fe9043f65a7d0997", "source_sha256": "c83830e25d4a6030536bae7050794e83acee8325f0d4e208a6b4c839cb7953b6", "target_language": "java"}
// 1781743218784_0122af_023e80_016765_04d26f_01e56d_f4d67c.pl — portiert nach java
// Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_01e56d_f4d67c.pl
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;

public class Main {
    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Aufruf: Main <Ausgabedatei>");
            System.exit(1);
        }

        String outputPath = args[0];
        String htmlContent = """
                <!DOCTYPE html>
                <script type="application/json" id="cowork-artifact-meta">
                {
                  "name": "Secret Vault Public",
                  "schemaVersion": 1,
                  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",
                  "mcpTools": [],
                  "mcpServerNames": []
                }
                </script>
                <html lang="de">
                <head>
                <meta charset="utf-8">
                <meta name="viewport" content="width=device-width, initial-scale=1">
                <title>Secret-Vault Public</title>
                <style>
                :root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}
                *{box-sizing:border-box;}
                body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}
                .wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}
                .brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}
                .mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}
                .mark:after{content:"";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}
                h1{font-size:21px;margin:0 0 0;font-weight:700;}
                .sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}
                .card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}
                .card h2{font-size:14px;margin:0 0 10px;}
                label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}
                input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}
                textarea{min-height:90px;white-space:pre;overflow:auto;}
                .row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}
                .btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}
                .btn:hover{transform:translateY(-1px);}
                .btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}
                .btn.sm{padding:5px 9px;font-size:12px;}
                .msg{font-size:12px;margin-left:6px;}
                .msg.ok{color:var(--ok);} .msg.err{color:var(--err);}
                .prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}
                .prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}
                .kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}
                .kv input{font-size:12px;padding:5px 7px;}
                .kv .k{color:var(--muted);font-weight:600;}
                .muted{color:var(--faint);font-size:13px;}
                .hide{display:none;}
                .foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}
                a{color:var(--accent);}
                </style>
                </head>
                <body>
                <div class="wrap">
                  <div class="brand"><div class="mark"></div><h1 id="title">Secret-Vault Public</h1></div>
                  <div class="sub" id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>

                  <div class="card">
                    <h2 id="h-open">Öffnen oder neu</h2>
                    <label class="lab" id="l-pass">Passphrase</label>
                    <input id="pass" type="password" placeholder="Passphrase…">
                    <label class="lab" id="l-file">Vault laden (Datei oder Base64 einfügen)</label>
                    <input id="file" type="file" accept=".svpb,.txt,.vault,.b64">
                    <textarea id="blob" placeholder="…oder Base64 hier einfügen"></textarea>
                    <div class="row" style="margin-top:10px">
                      <button class="btn primary" id="openBtn">Öffnen / Entschlüsseln</button>
                      <button class="btn" id="newBtn">Neuer leerer Vault</button>
                      <span class="msg" id="openMsg"></span>
                    </div>
                  </div>

                  <div class="card hide" id="editor">
                    <h2 id="h-edit">Inhalt</h2>
                    <div id="provs"></div>
                    <div class="row" style="margin-top:8px">
                      <input id="newProv" placeholder="Neuer Anbieter (Name)" style="max-width:280px">
                      <button class="btn sm" id="addProvBtn">+ Anbieter</button>
                    </div>
                  </div>

                  <div class="card hide" id="out">
                    <h2 id="h-save">Speichern / Export</h2>
                    <div class="row">
                      <button class="btn primary" id="encBtn">Verschlüsseln</button>
                      <button class="btn" id="dlBtn">Als .svbp herunterladen</button>
                      <button class="btn" id="expBtn">Klartext-JSON exportieren</button>
                      <span class="msg" id="saveMsg"></span>
                    </div>
                    <label class="lab" id="l-result">Ergebnis (zum Kopieren/Speichern)</label>
                    <textarea id="result" readonly></textarea>
                  </div>

                  <div class="foot" id="foot"></div>
                </div>

                <script>
                const L = ((navigator.language||"en").toLowerCase().startsWith("de"))?"de":"en";
                const T = {
                 title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},
                 sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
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
                 dl:{de:"Als .svbp herunterladen",en:"Download as .svpb"},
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
                const tr=k=>T[k][L];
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
                function esc(s){return (s==null?"":String(s)).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}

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
                  root.querySelectorAll("button[data-del]").forEach(b=>b.onclick=()=>{ const [p,k]=b.dataset.del.split("|"); delete VAULT.providers[p][k]; renderEditor(); });
                  root.querySelectorAll("button[data-delp]").forEach(b=>b.onclick=()=>{ delete VAULT.providers[b.dataset.delp]; renderEditor(); });
                  root.querySelectorAll("button[data-addf]").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`input.nf[data-np="${CSS.escape(p)}"]`).value.trim(); const nv=root.querySelector(`input.nv[data-np="${CSS.escape(p)}"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });
                }

                document.getElementById("file").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };
                openBtn.onclick=async()=>{
                  const m=document.getElementById("openMsg"); m.className="msg"; m.textContent="";
                  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
                  if(!blob.value.trim()){ m.className="msg err"; m.textContent=tr("noInput"); return; }
                  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className="msg ok"; m.textContent=tr("opened"); }
                  catch(err){ m.className="msg err"; m.textContent=tr("bad"); }
                };
                newBtn.onclick=()=>{
                  const m=document.getElementById("openMsg");
                  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
                  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:"SVPB1"},providers:{}}; renderEditor();
                  m.className="msg ok"; m.textContent=tr("created");
                };
                addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=""; renderEditor(); } };
                encBtn.onclick=async()=>{
                  const m=document.getElementById("saveMsg"); m.className="msg";
                  if(!VAULT){ m.className="msg err"; m.textContent=tr("needOpen"); return; }
                  if(!pass.value){ m.className="msg err"; m.textContent=tr("needPass"); return; }
                  result.value=await encryptObj(VAULT,pass.value); m.className="msg ok"; m.textContent=tr("encrypted");
                };
                dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:"text/plain"}); const u=URL.createObjectURL(b); const a=document.createElement("a"); a.href=u; a.download="vault.svpb"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };
                expBtn.onclick=()=>{ if(!VAULT)return; result.value=JSON.stringify(VAULT,null,2); };
                </script>
                </body>
                </html>
                """;

        BufferedWriter writer;
        try {
            writer = Files.newBufferedWriter(
                    Path.of(outputPath),
                    StandardCharsets.UTF_8,
                    StandardOpenOption.CREATE,
                    StandardOpenOption.TRUNCATE_EXISTING,
                    StandardOpenOption.WRITE
            );
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der Datei " + outputPath + ": " + e.getMessage());
            System.exit(1);
            return;
        }

        try {
            writer.write(htmlContent);
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der Datei " + outputPath + ": " + e.getMessage());
            try {
                writer.close();
            } catch (IOException ignored) {
            }
            System.exit(1);
            return;
        }

        try {
            writer.close();
        } catch (IOException e) {
            System.err.println("Fehler beim Schließen der Datei " + outputPath + ": " + e.getMessage());
            System.exit(1);
        }
    }
}
