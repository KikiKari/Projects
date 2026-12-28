#!/usr/bin/env node
// abstraction-provenance: {"artifact_sha256": "ef8c737e43f182fa48dec7188c57ab305b3a22861e1a90418e07437a679f75bb", "source_sha256": "6f66c07c1005324965801e3b3d48d0e6df30dbf75fd152d3f9f15bc945fd0c3a", "target_language": "javascript"}
// 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl — portiert nach javascript
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
// Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

// abstraction-provenance: {"artifact_sha256": "809ff01a88a202f83e6c380906df03d328f255387d29130181cabf04280ff1ba", "source_sha256": "ee843af0cb63ca3975349e3f3cf5dd91c8b80b667359cabe5bd403ab258de927", "target_language": "javascript"}
// 1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.js — portiert nach JavaScript (Node 20)
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_417c63_ee843a.tcl
// Erzeugt: 2026-12-27 durch ABSTRACTIONS_MANAGER.py

'use strict';
const fs = require('fs');

// Pruefe Aufrufparameter (argc == 1 => node + Skript + ein Argument)
if (process.argv.length !== 3) {
    process.stderr.write(`Aufruf: ${process.argv[1]} <Ausgabedatei>\n`);
    process.exit(1);
}

// Lies den eingebetteten HTML-Inhalt aus diesem Skript.
const scriptText = fs.readFileSync(__filename, 'utf8');

const htmlLines = [];
let inHtml = false;
for (const line of scriptText.split('\n')) {
    if (!inHtml) {
        if (line === '//|<!DOCTYPE html>') {
            inHtml = true;
            htmlLines.push(line.slice(3));
        }
    } else if (line === '//|</html>') {
        htmlLines.push(line.slice(3));
        break;
    } else {
        htmlLines.push(line.slice(3));
    }
}
const htmlContent = htmlLines.join('\n');

const outputPath = process.argv[2];
try {
    fs.writeFileSync(outputPath, htmlContent, { encoding: 'utf8' });
} catch (err) {
    process.stderr.write(`Fehler beim Schreiben der Datei ${outputPath}\n`);
    process.exit(1);
}

//|<!DOCTYPE html>
//|<script type="application/json" id="cowork-artifact-meta">
//|{
//|  "name": "Secret Vault Public",
//|  "schemaVersion": 1,
//|  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",
//|  "mcpTools": [],
//|  "mcpServerNames": []
//|}
//|</script>
//|<html lang="de">
//|<head>
//|<meta charset="utf-8">
//|<meta name="viewport" content="width=device-width, initial-scale=1">
//|<title>Secret-Vault Public</title>
//|<style>
//|:root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}
//|*{box-sizing:border-box;}
//|body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}
//|.wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}
//|.brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}
//|.mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}
//|.mark:after{content:"";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}
//|h1{font-size:21px;margin:0 0 0;font-weight:700;}
//|.sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}
//|.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}
//|.card h2{font-size:14px;margin:0 0 10px;}
//|label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}
//|input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}
//|textarea{min-height:90px;white-space:pre;overflow:auto;}
//|.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}
//|.btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}
//|.btn:hover{transform:translateY(-1px);}
//|.btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}
//|.btn.sm{padding:5px 9px;font-size:12px;}
//|.msg{font-size:12px;margin-left:6px;}
//|.msg.ok{color:var(--ok);} .msg.err{color:var(--err);}
//|.prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}
//|.prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}
//|.kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}
//|.kv input{font-size:12px;padding:5px 7px;}
//|.kv .k{color:var(--muted);font-weight:600;}
//|.muted{color:var(--faint);font-size:13px;}
//|.hide{display:none;}
//|.foot{color:var(--faint);font-size:11.5px;text-align:center;margin-top:18px;line-height:1.5;}
//|a{color:var(--accent);}
//|</style>
//|</head>
//|<body>
//|<div class="wrap">
//|  <div class="brand"><div class="mark"></div><h1 id="title">Secret-Vault Public</h1></div>
//|  <div class="sub" id="sub">Verschlüsselte Secret-Vault (AES-256-GCM, PBKDF2) — alles im Browser, kein Server.</div>
//|
//|  <div class="card">
//|    <h2 id="h-open">Öffnen oder neu</h2>
//|    <label class="lab" id="l-pass">Passphrase</label>
//|    <input id="pass" type="password" placeholder="Passphrase…">
//|    <label class="lab" id="l-file">Vault laden (Datei oder Base64 einfügen)</label>
//|    <input id="file" type="file" accept=".svpb,.txt,.vault,.b64">
//|    <textarea id="blob" placeholder="…oder Base64 hier einfügen"></textarea>
//|    <div class="row" style="margin
