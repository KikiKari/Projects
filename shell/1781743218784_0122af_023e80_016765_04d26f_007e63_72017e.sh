#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "07fd1dd3d24bac0c1ed0a8180ffff335b5805570116f65d8db01413dbba83a04", "source_sha256": "d625bc432f555f3af8f8a4d5e288c033ee6cbf01c1eec8086a06e4531b82bf21", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_72017e.tcl — portiert nach shell
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_72017e.tcl
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

 set -euo pipefail
 # 1781743218784_0122af_023e80_016765_04d26f_007e63_72017e.sh — portiert nach bash
 # Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63_72017e.tcl
 # Erzeugt: 2026-11-23 durch ABSTRACTIONS_MANAGER.py

 # Prüfe Aufrufparameter
 if [[ $# -ne 1 ]]; then
     printf 'Aufruf: %s <Ausgabedatei>\n' "$0" >&2
     exit 1
 fi

 output_path=$1

 # HTML-Inhalt (unquoted Heredoc: keine Expansion von $, Backticks o. ä.)
 IFS= read -r -d '' html_content <<'SVHTML_EOF' || true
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
 input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line
