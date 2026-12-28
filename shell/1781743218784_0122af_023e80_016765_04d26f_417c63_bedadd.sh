#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "308d8db7a5c37e274a3c358aeb430aff360ff43694fba52a9ba885bf154585ff", "source_sha256": "bc7e0f30ac714c1f6793eb96672997e7a14c287776bdb37fe2b971a4e03ab515", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.c — portiert nach shell
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_417c63_bedadd.c
# Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

if [[ $# -ne 1 ]]; then
  printf 'Aufruf: %s <Ausgabedatei>\n' "$(basename "$0")" >&2
  exit 1
fi

source_path="${BASH_SOURCE[0]}"

if ! source_text=$(cat "$source_path" 2>/dev/null && printf x); then
  printf 'Fehler beim Schreiben der Datei %s\n' "$1" >&2
  exit 1
fi
source_text=${source_text%x}

begin_marker='/*HTML_PAYLOAD_BEGIN'$'\n'
end_marker=$'\n''HTML_PAYLOAD_END*/'

if [[ $source_text != *"$begin_marker"* ]]; then
  printf 'Fehler beim Schreiben der Datei %s\n' "$1" >&2
  exit 1
fi
after_begin=${source_text#*"$begin_marker"}

if [[ $after_begin != *"$end_marker"* ]]; then
  printf 'Fehler beim Schreiben der Datei %s\n' "$1" >&2
  exit 1
fi
payload=${after_begin%%"$end_marker"*}

if ! printf '%s' "$payload" > "$1" 2>/dev/null; then
  printf 'Fehler beim Schreiben der Datei %s\n' "$1" >&2
  exit 1
fi

exit 0

: <<'__PAYLOAD_EOF__'
/*HTML_PAYLOAD_BEGIN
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
input,textarea{
