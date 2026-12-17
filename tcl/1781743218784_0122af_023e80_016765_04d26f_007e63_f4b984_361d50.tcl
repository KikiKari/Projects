# abstraction-provenance: {"artifact_sha256": "f48f83546312b7972b05c5f78c655629d0e981db60cb99b3f3552d2059e30ef6", "source_sha256": "361d5038dea719d8839bc0c73cd720d36f385aab718ec6a01fa7dbc66e00ae60", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_f4b984.ps1 — portiert nach tcl
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_007e63_f4b984.ps1
# Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

Let me carefully verify brace balance across the entire HTML payload before finalizing the Tcl port.

Scanning the CSS: `:root{...}`, `*{...}`, `body{...}`, `.wrap{...}`, `.brand{...}`, `.mark{...}`, `.mark:after{...}`, `h1{...}`, `.sub{...}`, `.card{...}`, `.card h2{...}`, `label.lab{...}`, `input,textarea{...}`, `textarea{...}`, `.row{...}`, `.btn{...}`, `.btn:hover{...}`, `.btn.primary{...}`, `.btn.sm{...}`, `.msg{...}`, `.msg.ok{...} .msg.err{...}`, `.prov{...}`, `.prov h3{...}`, `.kv{...}`, `.kv input{...}`, `.kv .k{...}`, `.muted{...}`, `.hide{...}`, `.foot{...}`, `a{...}` — all balanced.

Scanning the JS: `const T = {...}` (balanced), `u8b64`, `b64u8`, `deriveKey`, `encryptObj`, `decryptB64`, `esc` (the `c=>({...}[c])` is balanced), `renderEditor` (including the `forEach(name=>{...})` and template literals — all `${...}` pairs balanced), the `onchange`/`onclick` arrow functions — all balanced. The JSON `<script type="application/json">` block — balanced.

No backslashes anywhere in the content, so a single braced Tcl string is safe. `$`, `[`, `"`, `;` are all literal inside braces.

For fidelity: `Set-Content` writes the value plus a trailing newline, so `puts $chan $html` (which appends `\n`) reproduces the file byte-for-byte. `Write-Error` maps to `puts stderr`, `$MyInvocation.MyCommand.Name` maps to `$argv0`, and the `try/catch` around writing maps to `catch` around `open`/`puts`/`close`.

```tcl
#!/usr/bin/env tclsh
# 1781743218784_0122af_023e80_016765_04d26f_007e63.py — portiert nach tcl
# Quelle: python, Projects@abstractions:python/1781743218784_0122af_023e80_016765_04d26f_007e63.py
# Erzeugt: 2026-11-20 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if {$argc != 1} {
    puts stderr "Aufruf: $argv0 <Ausgabedatei>"
    exit 1
}

set outputPath [lindex $argv 0]

# HTML-Inhalt
set htmlContent {<!DOCTYPE html>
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
body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:
