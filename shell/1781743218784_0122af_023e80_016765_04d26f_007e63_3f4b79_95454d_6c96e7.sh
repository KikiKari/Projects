#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "d51634a2e89c680e257dcade21ae0d0073efdff2af0e773c6a3c422862af30fc", "source_sha256": "6c96e7ad1a6ca874e4275960d91310fba6a26e0d0c81e9c52d12845975f76525", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_95454d.js — portiert nach shell
# Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79_95454d.js
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# abstraction-provenance: {"artifact_sha256": "7f4e804f55ce905346a8fc1c8cf41eefd3c8e69af0d68c3ef15db4ef0d8638d9", "source_sha256": "95454d718f547012d7f293ec46153d52e37544eb57ef21bfbe9d19949322ed5b", "target_language": "javascript"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.java — portiert nach javascript
# Quelle: java, Projects@abstractions:java/1781743218784_0122af_023e80_016765_04d26f_007e63_3f4b79.java
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "7674381817fc6ccef773e3eef778679158b1143f1de7f2ac96f7007e8f45ca2b", "source_sha256": "3f4b793f31d093c2f324df5c3187f80d81f4841843093b1154c1800b16855f12", "target_language": "java"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63.pl — portiert nach java
# Quelle: perl5, Projects@abstractions:perl5/1781743218784_0122af_023e80_016765_04d26f_007e63.pl
# Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py

IFS= read -r -d '' html_content <<'__HTML_EOF__' || true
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
.sub{
