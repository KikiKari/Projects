#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "e64bd79dccf4b67dd8871cb59cb17bcbc4f2b2d503c2b5f7f9a2eb50f8fa4588", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach powershell
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "809ff01a88a202f83e6c380906df03d328f255387d29130181cabf04280ff1ba", "source_sha256": "ee843af0cb63ca3975349e3f3cf5dd91c8b80b667359cabe5bd403ab258de927", "target_language": "powershell"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63.js — portiert nach PowerShell
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_417c63.js
# Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if ($args.Count -ne 1) {
    [Console]::Error.WriteLine("Aufruf: $($MyInvocation.MyCommand.Name) <Ausgabedatei>")
    exit 1
}

# Lies den eingebetteten HTML-Inhalt aus diesem Skript.
$scriptPath = $PSCommandPath
if ([string]::IsNullOrEmpty($scriptPath)) { $scriptPath = $MyInvocation.MyCommand.Path }
$scriptText = [System.IO.File]::ReadAllText($scriptPath, [System.Text.Encoding]::UTF8)

function Get-WithoutPrefix([string]$s) {
    if ($s.Length -lt 2) { return "" }
    return $s.Substring(2)
}

$htmlLines = [System.Collections.Generic.List[string]]::new()
$inHtml = $false
foreach ($rawLine in $scriptText.Split([char]10)) {
    $line = $rawLine.TrimEnd([char]13)
    if (-not $inHtml) {
        if ($line -ceq '#|<!DOCTYPE html>') {
            $inHtml = $true
            $htmlLines.Add((Get-WithoutPrefix $line))
        }
    } elseif ($line -ceq '#|</html>') {
        $htmlLines.Add((Get-WithoutPrefix $line))
        break
    } else {
        $htmlLines.Add((Get-WithoutPrefix $line))
    }
}
$htmlContent = $htmlLines -join "`n"

$outputPath = $args[0]
try {
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText($outputPath, $htmlContent, $utf8NoBom)
} catch {
    [Console]::Error.WriteLine("Fehler beim Schreiben der Datei $outputPath")
    exit 1
}

#|<!DOCTYPE html>
#|<script type="application/json" id="cowork-artifact-meta">
#|{
#|  "name": "Secret Vault Public",
#|  "schemaVersion": 1,
#|  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",
#|  "mcpTools": [],
#|  "mcpServerNames": []
#|}
#|</script>
#|<html lang="de">
#|<head>
#|<meta charset="utf-8">
#|<meta name="viewport" content="width=device-width, initial-scale=1">
#|<title>Secret-Vault Public</title>
#|<style>
#|:root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}
#|*{box-sizing:border-box;}
#|body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}
#|.wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}
#|.brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}
#|.mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}
#|.mark:after{content:"";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}
#|h1{font-size:21px;margin:0 0 0;font-weight:700;}
#|.sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}
#|.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}
#|.card h2{font-size:14px;margin:0 0 10px;}
#|label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}
#|input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}
#|textarea{min-height:90px;white-space:pre;overflow:auto;}
#|.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}
#|.btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}
#|.btn:hover{transform:translateY(-1px);}
#|.btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}
#|.btn.sm{padding:5px 9px;font-size:12px;}
#|.msg{font-size:12px;margin-left:6px;}
#|.msg.ok{color:var(--ok);} .msg.err{color:var(--err);}
#|.prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}
#|.prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}
#|.kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}
#|.kv input{font-size:12px;padding:5px 7px;}
#|.kv .k{color:var(--muted);font-weight:600;}
#|.muted{color:var(--faint);font-size:13px;}
#|.hide{display:none;}
#|.foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}
#|a{color:var(--accent);}
#|</style>
#|</head>
#|<body>
#|<div class="wrap">
#|  <div class="brand"><div class="mark"></div><h1 id="title">Secret-Vault Public</h1></div>
#|  <div class="sub" id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>
#|
#|  <div class="card">
#|    <h2 id="h-open">Öffnen oder neu</h2>
#|    <label class="lab" id="l-pass">Passphrase</label>
#|    <input id="pass" type="password" placeholder="Passphrase…">
#|    <label class="lab" id="l-file">Vault laden (Datei oder Base64 einfügen)</label>
#|    <input id="file" type="file" accept=".svpb,.txt,.vault,.b64">
#|    <textarea id="blob" placeholder="…oder Base64 hier einfügen"></textarea>
#|    <div class="row" style="margin-top:10px">
#|      <button class="btn primary" id="openBtn">Öffnen / Entschlüsseln</button>
#|      <button class="btn" id="newBtn">Neuer leerer Vault</button>
#|      <span class="msg" id="openMsg"></span>
#|    </div>
#|  </div>
#|
#|  <div class="card hide" id="editor">
#|    <h2 id="h-edit">Inhalt</h2>
#|    <div id="provs"></div>
#|    <div class="row" style="margin-top:8px">
#|      <input id="newProv" placeholder="Neuer Anbieter (Name)" style="max-width:280px">
#|      <button class="btn sm" id="addProvBtn">+ Anbieter</button>
#|    </div>
#|  </div>
#|
#|  <div class="card hide" id="out">
#|    <h2 id="h-save">Speichern / Export</h2>
#|    <div class="row">
#|      <button class="btn primary" id="encBtn">Verschlüsseln</button>
#|      <button class="btn" id="dlBtn">Als .svbp herunterladen</button>
#|      <button class="btn" id="expBtn">Klartext-JSON exportieren</button>
#|      <span class="msg" id="saveMsg"></span>
#|    </div>
#|    <label class="lab" id="l-result">Ergebnis (zum Kopieren/Speichern)</label>
#|    <textarea id="result" readonly></textarea>
#|  </div>
#|
#|  <div class="foot" id="foot"></div>
#|</div>
#|
#|<script>
#|const L = ((navigator.language||"en").toLowerCase().startsWith("de"))?"de":"en";
#|const T = {
#| title:{de:"Secret-Vault Public",en:"Secret-Vault Public"},
#| sub:{de:"Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.",en:"Encrypted secret vault (AES-256-GCM, PBKDF2) — fully in the browser, no server."},
#| hOpen:{de:"Öffnen oder neu",en:"Open or new"},
#| pass:{de:"Passphrase",en:"Passphrase"},
#| file:{de:"Vault laden (Datei oder Base64 einfügen)",en:"Load vault (file or paste Base64)"},
#| blob:{de:"…oder Base64 hier einfügen",en:"…or paste Base64 here"},
#| open:{de:"Öffnen / Entschlüsseln",en:"Open / Decrypt"},
#| neu:{de:"Neuer leerer Vault",en:"New empty vault"},
#| hEdit:{de:"Inhalt",en:"Content"},
#| newProv:{de:"Neuer Anbieter (Name)",en:"New provider (name)"},
#| addProv:{de:"+ Anbieter",en:"+ Provider"},
#| hSave:{de:"Speichern / Export",en:"Save / Export"},
#| enc:{de:"Verschlüsseln",en:"Encrypt"},
#| dl:{de:"Als .svbp herunterladen",en:"Download as .svpb"},
#| exp:{de:"Klartext-JSON exportieren",en:"Export plaintext JSON"},
#| result:{de:"Ergebnis (zum Kopieren/Speichern)",en:"Result (to copy/save)"},
#| foot:{de:"Eigenes Format (PBKDF2). Nicht kompatibel mit dem scrypt-Python-Tool. Sicherheit liegt in der Passphrase; Inhalt ohne sie nicht wiederherstellbar.",en:"Own format (PBKDF2). Not compatible with the scrypt Python tool. Security rests on the passphrase; content is unrecoverable without it."},
#| needPass:{de:"Passphrase eingeben.",en:"Enter a passphrase."},
#| noInput:{de:"Datei laden oder Base64 einfügen.",en:"Load a file or paste Base64."},
#| bad:{de:"Falsche Passphrase oder ungültiger Vault.",en:"Wrong passphrase or invalid vault."},
#| opened:{de:"Geöffnet.",en:"Opened."},
#| created:{de:"Neuer Vault angelegt.",en:"New vault created."},
#| encrypted:{de:"Verschlüsselt — unten kopieren oder herunterladen.",en:"Encrypted — copy below or download."},
#| needOpen:{de:"Erst öffnen/anlegen.",en:"Open/create first."},
#| field:{de:"Feld",en:"field"}, value:{de:"Wert",en:"value"},
#| addField:{de:"+ Feld",en:"+ field"}, del:{de:"✕",en:"✕"},
#| newField:{de:"neues Feld",en:"new field"}, newValue:{de:"Wert",en:"value"}
#|};
#|const tr=k=>T[k][L];
#|// apply static i18n
#|title.textContent=tr("title"); sub.textContent=tr("sub"); document.title=tr("title");
#|document.getElementById("h-open").textContent=tr("hOpen");
#|document.getElementById("l-pass").textContent=tr("pass");
#|document.getElementById("l-file").textContent=tr("file");
#|blob.placeholder=tr("blob");
#|openBtn.textContent=tr("open"); newBtn.textContent=tr("neu");
#|document.getElementById("h-edit").textContent=tr("hEdit");
#|newProv.placeholder=tr("newProv"); addProvBtn.textContent=tr("addProv");
#|document.getElementById("h-save").textContent=tr("hSave");
#|encBtn.textContent=tr("enc"); dlBtn.textContent=tr("dl"); expBtn.textContent=tr("exp");
#|document.getElementById("l-result").textContent=tr("result");
#|foot.textContent=tr("foot");
#|
#|let VAULT=null; // {meta, providers:{}}
#|
#|const enc=new TextEncoder(), dec=new TextDecoder();
#|function u8b64(u8){ let s=""; for(let i=0;i<u8.length;i+=0x8000) s+=String.fromCharCode.apply(null,u8.subarray(i,i+0x8000)); return btoa(s); }
#|function b64u8(b64){ const s=atob(b64.trim()); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++) u[i]=s.charCodeAt(i); return u; }
#|async function deriveKey(pw,salt){
