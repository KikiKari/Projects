#!/usr/bin/tclsh
# abstraction-provenance: {"artifact_sha256": "14b3ab9a572f27bc8090a7e5593aaa7a493e60500d6606b5e21366cb029fb4c5", "source_sha256": "79f2e25408f4c84cfea7e8d5600634b20725eb405d421ec27cfb76efe041a6b0", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_44f1f4.java — portiert nach tcl
# Quelle: java, Projects@abstractions:java/1781743218784_0122af_023e80_016765_04d26f_44f1f4.java
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "7aaf132a920eb7c48a4d23fcd8753bad44b03831b9f97ce7ef157e5c5136b1e3", "source_sha256": "44f1f4049b517be6e49422c38cf9f688b2bc2e269b74b16031b78d8670392a0c", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f.pl — portiert nach Tcl 8.6
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f.pl
# Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if {$argc != 1} {
    puts stderr "Aufruf: tclsh [file tail $argv0] <Ausgabedatei>"
    exit 1
}

set outputPath [lindex $argv 0]

# HTML-Inhalt aus dem Datenabschnitt dieses Skripts lesen
# (liegt hinter "exit", wird vom Interpreter nie ausgewertet)
set scriptPath [info script]
if {$scriptPath eq ""} {
    set scriptPath $argv0
}
if {[catch {
    set fh [open $scriptPath r]
    fconfigure $fh -encoding utf-8
    set src [read $fh]
    close $fh
} err]} {
    puts stderr "Fehler beim Lesen des Skripts: $err"
    exit 1
}

set marker "__DATA__"
set idx [string first "\n$marker\n" $src]
if {$idx < 0} {
    puts stderr "Fehler: Datenabschnitt nicht gefunden"
    exit 1
}
set htmlContent [string range $src [expr {$idx + [string length $marker] + 2}] end]
# abschließende Zeilenumbrüche entfernen (Inhalt endet mit "</html>")
set htmlContent [string trimright $htmlContent "\n"]

# Versuche, die HTML-Datei zu schreiben
if {[catch {
    set out [open $outputPath w]
    fconfigure $out -encoding utf-8 -translation lf
    puts -nonewline $out $htmlContent
    close $out
} err]} {
    puts stderr "Fehler beim Schreiben der Datei $outputPath"
    exit 1
}

exit 0
__DATA__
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
      <button class="btn primary" id="openBtn">Öffnen / Entschlüsseln
