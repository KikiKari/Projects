#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "b022138a72484ea540c44f3c0b51166ca50371698259e8d4e683be5ad7c5eac7", "source_sha256": "09c7b22baaa7df32867e19e8ec51f7cb6e5ae5c72c000b16d475996b9e979926", "target_language": "shell"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_5c6258_07269e.rb — portiert nach shell
# Quelle: ruby, Projects@abstractions:ruby/1781743218784_0122af_023e80_016765_04d26f_007e63_5c6258_07269e.rb
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "3c6f16cd025881d45e02780c468b6638925d3b229dc1f68a3637ec2b53ae1fd8", "source_sha256": "07269e235ccb44b888adfb287ae17f6a1ab4addb9f407afa889ce42f9671167d", "target_language": "ruby"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_5c6258.c — portiert nach ruby
# Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_007e63_5c6258.c
# Erzeugt: 2026-12-07 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "317f26d2130a38b03f8207e225c9d3ec9b2937c3c55c2586a2235422523b136b", "source_sha256": "5c625890f9c092f328df7a0ad66fccd93fbd16885e176af24332aa29d54c427a", "target_language": "c"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63.tcl — portiert nach c
# Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_007e63.tcl
# Erzeugt: 2026-11-27 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

if [[ $# -ne 1 ]]; then
  printf 'Aufruf: %s <Ausgabedatei>\n' "$0" >&2
  exit 1
fi

output_path=$1

# In Ruby verarbeitet das <<-Heredoc (doppelte Anführungszeichen) Escapes:
# \n wird zu einem echten Zeilenumbruch, \" zu einem doppelten Anführungszeichen.
# Der folgende sed-Reproduzierungsschritt stellt exakt dieses Verhalten her.
cat > "$output_path" <<'HTML_EOF_RAW'
"<!DOCTYPE html>\n"
"<script type=\"application/json\" id=\"cowork-artifact-meta\">\n"
"{\n"
"  \"name\": \"Secret Vault Public\",\n"
"  \"schemaVersion\": 1,\n"
"  \"description\": \"Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.\",\n"
"  \"mcpTools\": [],\n"
"  \"mcpServerNames\": []\n"
"}\n"
"</script>\n"
"<html lang=\"de\">\n"
"<head>\n"
"<meta charset=\"utf-8\">\n"
"<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
"<title>Secret-Vault Public</title>\n"
"<style>\n"
":root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}\n"
"*{box-sizing:border-box;}\n"
"body{margin
