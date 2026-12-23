#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "932d1d1bf6e69277d252037d0f06a7b26c3a6917b13a40ca66156a019e018dfe", "source_sha256": "88539e6fa26a723f1cbe451468e7f9ceaeb9d569419b4e4f99ee0e44cb1fc3c1", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_01e56d_a7ee1e_968eba.py — portiert nach tcl
# Quelle: python, Projects@abstractions:python/1781743218784_0122af_023e80_016765_04d26f_01e56d_a7ee1e_968eba.py
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "bf6fed7f32c2b8b772ee0fd5af5bed2295ac8629e34b776d9f715b2181cddee6", "source_sha256": "968eba8d75edb852276a15df3690689e6f683d3e711849290ebda6660bfc9f5e", "target_language": "tcl"}

if {$argc != 1} {
    puts stderr "Aufruf: $argv0 <Ausgabedatei>"
    exit 1
}

set output_path [lindex $argv 0]

# Lese HTML-Inhalt aus dem Data-Bereich dieses Skripts
set script_file [open $argv0 r]
set html_lines {}
set in_html 0
while {[gets $script_file line] >= 0} {
    if {$in_html} {
        if {[string equal -- $line "# === HTML CONTENT END ==="]} {
            break
        }
        lappend html_lines $line
    } elseif {[string equal -- $line "# === HTML CONTENT START ===']} {
        set in_html 1
    }
}
close $script_file

set html_content [join $html_lines \n]
append html_content \n

# Schreibe Ausgabedatei
set out_f [open $output_path w]
puts -nonewline $out_f $html_content
close $out_f

# === HTML CONTENT START ===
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
.mark{width:32px;height:32px;border-radius:9px;background:linear-gradient(135deg,var(--ac
