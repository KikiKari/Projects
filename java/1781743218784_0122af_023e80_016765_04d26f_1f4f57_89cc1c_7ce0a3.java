// abstraction-provenance: {"artifact_sha256": "fdbb92f7e2fc61421d0baee4d0cd3b9c5b5e5ae91d800dea4ac31efb102a5c72", "source_sha256": "7ce0a375c27b03641dc109e1c46f0113e65ac96fe1aa11b496e3c2181cb0c3d0", "target_language": "java"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.lua — portiert nach java
// Quelle: lua, Projects@abstractions:lua/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.lua
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Arrays;
import java.util.Base64;
import java.util.List;
import java.util.stream.Collectors;

import javax.crypto.Cipher;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.PBEKeySpec;
import javax.crypto.spec.SecretKeySpec;

import java.security.SecureRandom;
import java.security.spec.KeySpec;

public class Main {

    private static final String MAGIC = "SVPB1";
    private static final int ITERATIONS = 210000;
    private static final int KEY_LENGTH = 256;
    private static final int SALT_LENGTH = 16;
    private static final int IV_LENGTH = 12;
    private static final int TAG_LENGTH = 128;

    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Aufruf: " + (args.length > 0 ? args[0] : "Main") + " <Ausgabedatei>");
            System.exit(1);
        }

        String outputPath = args[0];

        String htmlContent = "<!DOCTYPE html>\n" +
                "<script type=\"application/json\" id=\"cowork-artifact-meta\">\n" +
                "{\n" +
                "  \"name\": \"Secret Vault Public\",\n" +
                "  \"schemaVersion\": 1,\n" +
                "  \"description\": \"Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.\",\n" +
                "  \"mcpTools\": [],\n" +
                "  \"mcpServerNames\": []\n" +
                "}\n" +
                "</script>\n" +
                "<html lang=\"de\">\n" +
                "<head>\n" +
                "<meta charset=\"utf-8\">\n" +
                "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n" +
                "<title>Secret-Vault Public</title>\n" +
                "<style>\n" +
                ":root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}\n" +
                "*{box-sizing:border-box;}\n" +
                "body{margin:0;font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}\n" +
                ".wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}\n" +
                ".brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}\n" +
                ".mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}\n" +
                ".mark:after{content:\"\";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}\n" +
                "h1{font-size:21px;margin:0 0 0;font-weight:700;}\n" +
                ".sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}\n" +
                ".card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}\n" +
                ".card h2{font-size:14px;margin:0 0 10px;}\n" +
                "label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}\n" +
                "input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}\n" +
                "textarea{min-height:90px;white-space:pre;overflow:auto;}\n" +
                ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}\n" +
                ".btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}\n" +
                ".btn:hover{transform:translateY(-1px);}\n" +
                ".btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}\n" +
                ".btn.sm{padding:5px 9px;font-size:12px;}\n" +
                ".msg{font-size:12px;margin-left:6px;}\n" +
                ".msg.ok{color:var(--ok);} .msg.err{color:var(--err);}\n" +
                ".prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}\n" +
                ".prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}\n" +
                ".kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}\n" +
                ".kv input{font-size:12px;padding:5px 7px;}\n" +
                ".kv .k{color:var(--muted);font-weight:600;}\n" +
                ".muted{color:var(--faint);font-size:13px;}\n" +
                ".hide{display:none;}\n" +
                ".foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}\n" +
                "a{color:var(--accent);}\n" +
                "</style>\n" +
                "</head>\n" +
                "<body>\n" +
                "<div class=\"wrap\">\n" +
                "  <div class=\"brand\"><div class=\"mark\"></div><h1 id=\"title\">Secret-Vault Public</h1></div>\n" +
                "  <div class=\"sub\" id=\"sub\">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>\n" +
                "\n" +
                "  <div class=\"card\">\n" +
                "    <h2 id=\"h-open\">Öffnen oder neu</h2>\n" +
                "    <label class=\"lab\" id=\"l-pass\">Passphrase</label>\n" +
                "    <input id=\"pass\" type=\"password\" placeholder=\"Passphrase…\">\n" +
                "    <label class=\"lab\" id=\"l-file\">Vault laden (Datei oder Base64 einfügen)</label>\n" +
                "    <input id=\"file\" type=\"file\" accept=\".svpb,.txt,.vault,.b64\">\n" +
                "    <textarea id=\"blob\" placeholder=\"…oder Base64 hier einfügen\"></textarea>\n" +
                "    <div class=\"row\" style=\"margin-top:10px\">\n" +
                "      <button class=\"btn primary\" id=\"openBtn\">Öffnen / Entschlüsseln</button>\n" +
                "      <button class=\"btn\" id=\"newBtn\">Neuer leerer Vault</button>\n" +
                "      <span class=\"msg\" id=\"openMsg\"></span>\n" +
                "    </div>\n" +
                "  </div>\n" +
                "\n" +
                "  <div class=\"card hide\" id=\"editor\">\n" +
                "    <h2 id=\"h-edit\">Inhalt</h2>\n" +
                "    <div id=\"provs\"></div>\n" +
                "    <div class=\"row\" style=\"margin-top:8px\">\n" +
                "      <input id=\"newProv\" placeholder=\"Neuer Anbieter (Name)\" style=\"max-width:280px\">\n" +
                "      <button class=\"btn sm\" id=\"addProvBtn\">+ Anbieter</button>\n" +
                "    </div>\n" +
                "  </div>\n" +
                "\n" +
                "  <div class=\"card hide\" id=\"out\">\n" +
                "    <h2 id=\"h-save\">Speichern / Export</h2>\n" +
                "    <div class=\"row\">\n" +
                "      <button class=\"btn primary\" id=\"encBtn\">Verschlüsseln</button>\n" +
                "      <button class=\"btn\" id=\"dlBtn\">Als .svpb herunterladen</button>\n" +
                "      <button class=\"btn\" id=\"expBtn\">Klartext-JSON exportieren</button>\n" +
                "      <span class=\"msg\" id=\"saveMsg\"></span>\n" +
                "    </div>\n" +
                "    <label class=\"lab\" id=\"l-result\">Ergebnis (zum Kopieren/Speichern)</label>\n" +
                "    <textarea id=\"result\" readonly></textarea>\n" +
                "  </div>\n" +
                "\n" +
                "  <div class=\"foot\" id=\"foot\"></div>\n" +
                "</div>\n" +
                "\n" +
                "<script>\n" +
                "const L = ((navigator.language||\"en\").toLowerCase().startsWith(\"de\"))?\"de\":\"en\";\n" +
                "const T = {\n" +
                " title:{de:\"Secret-Vault Public\",en:\"Secret-Vault Public\"},\n" +
                " sub:{de:\"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.\",en:\"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server.\"},\n" +
                " hOpen:{de:\"Öffnen oder neu\",en:\"Open or new\"},\n" +
                " pass:{de:\"Passphrase\",en:\"Passphrase\"},\n" +
                " file:{de:\"Vault laden (Datei oder Base64 einfügen)\",en:\"Load vault (file or paste Base64)\"},\n" +
                " blob:{de:\"…oder Base64 hier einfügen\",en:\"…or paste Base64 here\"},\n" +
                " open:{de:\"Öffnen / Entschlüsseln\",en:\"Open / Decrypt\"},\n" +
                " neu:{de:\"Neuer leerer Vault\",en:\"New empty vault\"},\n" +
                " hEdit:{de:\"Inhalt\",en:\"Content\"},\n" +
                " newProv:{de:\"Neuer Anbieter (Name)\",en:\"New provider (name)\"},\n" +
                " addProv:{de:\"+ Anbieter\",en:\"+ Provider\"},\n" +
                " hSave:{de:\"Speichern / Export\",en:\"Save / Export\"},\n" +
                " enc:{de:\"Verschlüsseln\",en:\"Encrypt\"},\n" +
                " dl:{de:\"Als .svpb herunterladen\",en:\"Download as .svpb\"},\n" +
                " exp:{de:\"Klartext-JSON exportieren\",en:\"Export plaintext JSON\"},\n" +
                " result:{de:\"Ergebnis (zum Kopieren/Speichern)\",en:\"Result (to copy/save)\"},\n" +
                " foot:{de:\"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.\",en:\"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it.\"},\n" +
                " needPass:{de:\"Passphrase eingeben.\",en:\"Enter a passphrase.\"},\n" +
                " noInput:{de:\"Datei laden oder Base64 einfügen.\",en:\"Load a file or paste Base64.\"},\n" +
                " bad:{de:\"Falsche Passphrase oder ungültiger Vault.\",en:\"Wrong passphrase or invalid vault.\"},\n" +
                " opened:{de:\"Geöffnet.\",en:\"Opened.\"},\n" +
                " created:{de:\"Neuer Vault angelegt.\",en:\"New vault created.\"},\n" +
                " encrypted:{de:\"Verschlüsselt — unten kopieren oder herunterladen.\",en:\"Encrypted — copy below or download.\"},\n" +
                " needOpen:{de:\"Erst öffnen/anlegen.\",en:\"Open/create first.\"},\n" +
                " field:{de:\"Feld\",en:\"field\"}, value:{de:\"Wert\",en:\"value\"},\n" +
                " addField:{de:\"+ Feld\",en:\"+ field\"}, del:{de:\"✕\",en:\"✕\"},\n" +
                " newField:{de:\"neues Feld\",en:\"new field\"}, newValue:{de:\"Wert\",en:\"value\"}\n" +
                "};\n" +
                "const tr=k=>T[k][L];\n" +
                "// apply static i18n\n" +
                "title.textContent=tr(\"title\"); sub.textContent=tr(\"sub\"); document.title=tr(\"title\");\n" +
                "document.getElementById(\"h-open\").textContent=tr(\"hOpen\");\n" +
                "document.getElementById(\"l-pass\").textContent=tr(\"pass\");\n" +
                "document.getElementById(\"l-file\").textContent=tr(\"file\");\n" +
                "blob.placeholder=tr(\"blob\");\n" +
                "openBtn.textContent=tr(\"open\"); newBtn.textContent=tr(\"neu\");\n" +
                "document.getElementById(\"h-edit\").textContent=tr(\"hEdit\");\n" +
                "newProv.placeholder=tr(\"newProv\"); addProvBtn.textContent=tr(\"addProv\");\n" +
                "document.getElementById(\"h-save\").textContent=tr(\"hSave\");\n" +
                "encBtn.textContent=tr(\"enc\"); dlBtn.textContent=tr(\"dl\"); expBtn.textContent=tr(\"exp\");\n" +
                "document.getElementById(\"l-result\").textContent=tr(\"result\");\n" +
                "foot.textContent=tr(\"foot\");\n" +
                "\n" +
                "let VAULT=null; // {meta, providers:{}}\n" +
                "\n" +
                "const enc=new TextEncoder(), dec=new TextDecoder();\n" +
                "function u8b64(u8){ let s=\"\"; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }\n" +
                "function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }\n" +
                "async function deriveKey(pw,salt){\n" +
                "  const km=await crypto.subtle.importKey(\"raw\",enc.encode(pw),\"PBKDF2\",false,[\"deriveKey\"]);\n" +
                "  return crypto.subtle.deriveKey({name:\"PBKDF2\",salt: new Uint8Array(salt),iterations:210000,hash:\"SHA-256\"},km,{name:\"AES-GCM\",length:256},false,[\"encrypt\",\"decrypt\"]);\n" +
                "}\n" +
                "async function encryptObj(obj,pw){\n" +
                "  const salt=crypto.getRandomValues(new Uint8Array(16)), iv=crypto.getRandomValues(new Uint8Array(12));\n" +
                "  const key=await deriveKey(pw,salt);\n" +
                "  const ct=new Uint8Array(await crypto.subtle.encrypt({name:\"AES-GCM\",iv},key,enc.encode(JSON.stringify(obj,null,2))));\n" +
                "  const magic=enc.encode(\"SVPB1\"); const out=new Uint8Array(5+16+12+ct.length);\n" +
                "  out.set(magic,0); out.set(salt,5); out.set(iv,21); out.set(ct,33); return u8b64(out);\n" +
                "}\n" +
                "async function decryptB64(b64,pw){\n" +
                "  const raw=b64u8(b64); if(dec.decode(raw.slice(0,5))!==\"SVPB1\") throw new Error(\"magic\");\n" +
                "  const key=await deriveKey(pw,raw.slice(5,21));\n" +
                "  const pt=await crypto.subtle.decrypt({name:\"AES-GCM\",iv:raw.slice(21,33)},key,raw.slice(33));\n" +
                "  return JSON.parse(dec.decode(pt));\n" +
                "}\n" +
                "function esc(s){return (s==null?\"\":String(s)).replace(/[&<>\"\"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','\"':'&quot;'}[c]));}\n" +
                "\n" +
                "function renderEditor(){\n" +
                "  document.getElementById(\"editor\").classList.remove(\"hide\");\n" +
                "  document.getElementById(\"out\").classList.remove(\"hide\");\n" +
                "  const P=VAULT.providers||{}; const root=document.getElementById(\"provs\"); root.innerHTML=\"\";\n" +
                "  Object.keys(P).forEach(name=>{\n" +
                "    const d=document.createElement(\"div\"); d.className=\"prov\";\n" +
                "    let rows=\"\";\n" +
                "    Object.keys(P[name]).forEach(k=>{ rows+=`<div class=\"kv\"><span class=\"k\">${esc(k)}</span><input data-p=\"${esc(name)}\" data-k=\"${esc(k)}\" value=\"${esc(P[name][k])}\"><button class=\"btn sm\" data-del=\"${esc(name)}|${esc(k)}\">${tr(\"del\")}</button></div>`; });\n" +
                "    d.innerHTML=`<h3>${esc(name)} <button class=\"btn sm\" data-delp=\"${esc(name)}\">${tr(\"del\")}</button></h3>${rows}\n" +
                "      <div class=\"row\" style=\"margin-top:6px\"><input class=\"nf\" data-np=\"${esc(name)}\" placeholder=\"${tr(\"newField\")}\" style=\"max-width:180px\"><input class=\"nv\" data-np=\"${esc(name)}\" placeholder=\"${tr(\"newValue\")}\" style=\"max-width:260px\"><button class=\"btn sm\" data-addf=\"${esc(name)}\">${tr(\"addField\")}</button></div>`;\n" +
                "    root.appendChild(d);\n" +
                "  });\n" +
                "  root.querySelectorAll(\"input[data-k]\").forEach(i=>i.onchange=()=>{ VAULT.providers[i.dataset.p][i.dataset.k]=i.value; });\n" +
                "  root.querySelectorAll(\"button[data-del]\").forEach(b=>b.onclick=()=>{ const [p,k]=b.dataset.del.split(\"|\"); delete VAULT.providers[p][k]; renderEditor(); });\n" +
                "  root.querySelectorAll(\"button[data-delp]\").forEach(b=>b.onclick=()=>{ delete VAULT.providers[b.dataset.delp]; renderEditor(); });\n" +
                "  root.querySelectorAll(\"button[data-addf]\").forEach(b=>b.onclick=()=>{ const p=b.dataset.addf; const nf=root.querySelector(`.nf[data-np=\"${CSS.escape(p)}\"]`).value.trim(); const nv=root.querySelector(`.nv[data-np=\"${CSS.escape(p)}\"]`).value; if(nf){ VAULT.providers[p][nf]=nv; renderEditor(); } });\n" +
                "}\n" +
                "\n" +
                "document.getElementById(\"file\").onchange=e=>{ const f=e.target.files[0]; if(!f)return; const r=new FileReader(); r.onload=()=>{ blob.value=r.result.trim(); }; r.readAsText(f); };\n" +
                "openBtn.onclick=async()=>{\n" +
                "  const m=document.getElementById(\"openMsg\"); m.className=\"msg\"; m.textContent=\"\";\n" +
                "  if(!pass.value){ m.className=\"msg err\"; m.textContent=tr(\"needPass\"); return; }\n" +
                "  if(!blob.value.trim()){ m.className=\"msg err\"; m.textContent=tr(\"noInput\"); return; }\n" +
                "  try{ VAULT=await decryptB64(blob.value,pass.value); if(!VAULT.providers)VAULT.providers={}; renderEditor(); m.className=\"msg ok\"; m.textContent=tr(\"opened\"); }\n" +
                "  catch(err){ m.className=\"msg err\"; m.textContent=tr(\"bad\"); }\n" +
                "};\n" +
                "newBtn.onclick=()=>{\n" +
                "  const m=document.getElementById(\"openMsg\");\n" +
                "  if(!pass.value){ m.className=\"msg err\"; m.textContent=tr(\"needPass\"); return; }\n" +
                "  VAULT={meta:{created:new Date().toISOString().slice(0,10),format:\"SVPB1\"},providers:{}}; renderEditor();\n" +
                "  m.className=\"msg ok\"; m.textContent=tr(\"created\");\n" +
                "};\n" +
                "addProvBtn.onclick=()=>{ if(!VAULT){ return; } const n=newProv.value.trim(); if(n){ VAULT.providers[n]=VAULT.providers[n]||{}; newProv.value=\"\"; renderEditor(); } };\n" +
                "encBtn.onclick=async()=>{\n" +
                "  const m=document.getElementById(\"saveMsg\"); m.className=\"msg\";\n" +
                "  if(!VAULT){ m.className=\"msg err\"; m.textContent=tr(\"needOpen\"); return; }\n" +
                "  if(!pass.value){ m.className=\"msg err\"; m.textContent=tr(\"needPass\"); return; }\n" +
                "  result.value=await encryptObj(VAULT,pass.value); m.className=\"msg ok\"; m.textContent=tr(\"encrypted\");\n" +
                "};\n" +
                "dlBtn.onclick=()=>{ if(!result.value)return; try{ const b=new Blob([result.value],{type:\"text/plain\"}); const u=URL.createObjectURL(b); const a=document.createElement(\"a\"); a.href=u; a.download=\"vault.svpb\"; document.body.appendChild(a); a.click(); a.remove(); setTimeout(()=>URL.revokeObjectURL(u),1500);}catch(e){} };\n" +
                "expBtn.onclick=()=>{ if(!VAULT)return; result.value=JSON.stringify(VAULT,null,2); };\n" +
                "</script>\n" +
                "</body>\n" +
                "</html>";

        try (BufferedWriter writer = Files.newBufferedWriter(Paths.get(outputPath), StandardCharsets.UTF_8)) {
            writer.write(htmlContent);
        } catch (IOException e) {
            System.err.println("Fehler beim Schreiben der Datei " + outputPath + ": " + e.getMessage());
            System.exit(1);
        }
    }
}
