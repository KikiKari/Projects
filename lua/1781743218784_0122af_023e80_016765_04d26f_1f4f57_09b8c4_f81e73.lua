#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "d236ba5a5ac84659ddf0c458fd95cca30e4dc6035ea78768cdacb346b4bc46d3", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "lua"}
-- 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach lua
-- Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
-- Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

-- abstraction-provenance: {"artifact_sha256": "28b98883e1275d35775796672eb1dc95598c0a48398938be1bad0fb72ddbf0f3", "source_sha256": "09b8c4b36653bd9cbd54096e84a608727ce2f121637ebdbcb984b8c0744318ac", "target_language": "lua"}
-- 1781743218784_0122af_023e80_016765_04d26f_1f4f57.js — portiert nach Lua
-- Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_1f4f57.js
-- Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

-- Prüfe Aufrufparameter
local argCount = 0
if arg then
  local i = 1
  while arg[i] ~= nil do argCount = argCount + 1; i = i + 1 end
end
if argCount ~= 1 then
  io.stderr:write("Aufruf: ", (arg and arg[0]) or "?", " <Ausgabedatei>\n")
  os.exit(1)
end

local outputPath = arg[1]

-- Pfad des eigenen Skripts (entspricht [info script] in Tcl)
local scriptPath = arg and arg[0]
if not scriptPath or scriptPath == "" then
  local src = debug.getinfo(1, "S").source
  if src and src:sub(1, 1) == "@" then scriptPath = src:sub(2) end
end

-- HTML-Inhalt aus den eingebetteten Datenzeilen lesen
local sourceFile = assert(io.open(scriptPath, "rb"))
local sourceText = sourceFile:read("*a") or ""
sourceFile:close()

-- Zerlegt den Text zeilenweise (wie split in Tcl, inkl. leerer Zeilen)
local function splitLines(text)
  local lines, start = {}, 1
  while true do
    local nl = text:find("\n", start, true)
    if not nl then
      lines[#lines + 1] = text:sub(start)
      return lines
    end
    lines[#lines + 1] = text:sub(start, nl - 1)
    start = nl + 1
  end
end

local marker = "--|"          -- Präfix der eingebetteten Datenzeilen
local sentinel = "--|__END_HTML__"
local doctypePrefix = "--|<!DOCTYPE html>"

local htmlLines = {}
local inHtml = false
for _, line in ipairs(splitLines(sourceText)) do
  if line == sentinel then
    break
  elseif inHtml then
    htmlLines[#htmlLines + 1] = line:sub(#marker + 1)
  elseif line:sub(1, #doctypePrefix) == doctypePrefix then
    inHtml = true
    htmlLines[#htmlLines + 1] = line:sub(#marker + 1)
  end
end
local htmlContent = table.concat(htmlLines, "\n")

-- Versuche, die HTML-Datei zu schreiben
local outputFile
local ok = pcall(function()
  outputFile = assert(io.open(outputPath, "wb"))
  outputFile:write(htmlContent)
  outputFile:close()
  outputFile = nil
end)
if not ok then
  pcall(function() if outputFile then outputFile:close() end end)
  io.stderr:write("Fehler beim Schreiben der Datei ", outputPath, "\n")
  os.exit(1)
end

--|<!DOCTYPE html>
--|<script type="application/json" id="cowork-artifact-meta">
--|{
--|  "name": "Secret Vault Public",
--|  "schemaVersion": 1,
--|  "description": "Secret-Vault Public als interaktives Browser-Artefakt: verschlüsselter Secret-Container vollständig client-seitig (WebCrypto, AES-256-GCM + PBKDF2). Öffnen/Anlegen, Anbieter/Felder ergänzen und ersetzen (Rotation), verschlüsseln und als .svpb herunterladen oder Klartext-JSON exportieren. DE/EN nach Browsersprache. Eigenes Format (nicht kompatibel mit dem scrypt-Python-Tool). Keine Secrets eingebettet.",
--|  "mcpTools": [],
--|  "mcpServerNames": []
--|}
--|</script>
--|<html lang="de">
--|<head>
--|<meta charset="utf-8">
--|<meta name="viewport" content="width=device-width, initial-scale=1">
--|<title>Secret-Vault Public</title>
--|<style>
--|:root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d; --radius:16px; --shadow:0 1px 2px rgba(20,20,40,.04),0 6px 20px rgba(20,20,40,.06);}
--|*{box-sizing:border-box;}
--|body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(1100px 560px at 100% -10%,#e8ecff 0%,rgba(232,236,255,0) 55%),linear-gradient(180deg,#eef1f6,#f7f7f8 42%);background-attachment:fixed;}
--|.wrap{max-width:820px;margin:0 auto;padding:24px 18px 70px;}
--|.brand{display:flex;align-items:center;gap:12px;margin-bottom:4px;}
--|.mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--accent),var(--accent2));box-shadow:0 4px 12px rgba(91,91,214,.35);position:relative;flex:0 0 auto;}
--|.mark:after{content:"";position:absolute;inset:8px;border-radius:4px;border:2px solid rgba(255,255,255,.92);}
--|h1{font-size:21px;margin:0 0 0;font-weight:700;}
--|.sub{color:var(--muted);font-size:13px;margin:2px 0 16px;}
--|.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px;margin-bottom:14px;}
--|.card h2{font-size:14px;margin:0 0 10px;}
--|label.lab{display:block;font-size:12px;font-weight:600;color:var(--muted);margin:8px 0 3px;}
--|input,textarea{width:100%;font-size:13px;padding:8px 10px;border:1px solid var(--line);border-radius:9px;font-family:ui-monospace,Menlo,Consolas,monospace;background:#fff;}
--|textarea{min-height:90px;white-space:pre;overflow:auto;}
--|.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;}
--|.btn{font-size:13px;font-weight:600;padding:8px 14px;border:1px solid var(--line);border-radius:10px;background:#fff;cursor:pointer;box-shadow:var(--shadow);transition:transform .1s;}
--|.btn:hover{transform:translateY(-1px);}
--|.btn.primary{background:linear-gradient(135deg,var(--accent),var(--accent2));color:#fff;border-color:transparent;}
--|.btn.sm{padding:5px 9px;font-size:12px;}
--|.msg{font-size:12px;margin-left:6px;}
--|.msg.ok{color:var(--ok);} .msg.err{color:var(--err);}
--|.prov{border:1px solid var(--line);border-radius:12px;padding:10px 12px;margin-bottom:10px;}
--|.prov h3{margin:0 0 6px;font-size:13.5px;display:flex;align-items:center;gap:8px;}
--|.kv{display:grid;grid-template-columns:180px 1fr auto;gap:6px;margin:4px 0;align-items:center;}
--|.kv input{font-size:12px;padding:5px 7px;}
--|.kv .k{color:var
