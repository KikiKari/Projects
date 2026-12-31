#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "fedc4a8366e692458f1b14880da8da6e1d3de96547d135051e0a9ae4b2f6b667", "source_sha256": "dce2f0b7abf1d7ed37e976bd00f6842a9ca61279df4936461099c4dd1ab79630", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_7169b1_d972bb.ps1 — portiert nach tcl
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_7169b1_d972bb.ps1
# Erzeugt: 2026-12-31 durch ABSTRACTIONS_MANAGER.py

# 1781743218784_0122af_023e80_016765_04d26f_7169b1.tcl — portiert nach Tcl 8.6
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_7169b1_d972bb.ps1
# Erzeugt: 2026-11-14 durch ABSTRACTIONS_MANAGER.py

# Prüfe Aufrufparameter
if {$argc != 1} {
    puts stderr "Aufruf: [file tail $argv0] <Ausgabedatei>"
    exit 1
}

set outputPath [lindex $argv 0]

# Lese HTML-Inhalt aus dem Skript selbst (nach __HTML__ Marker)
set scriptFile [open $argv0 r]
set htmlContent ""
set inHtml 0
while {[gets $scriptFile line] >= 0} {
    if {$line eq "__HTML__"} {
        set inHtml 1
        continue
    }
    if {$inHtml} {
        append htmlContent $line "\n"
    }
}
close $scriptFile

# Schreibe HTML-Datei (UTF-8)
set outFile [open $outputPath w]
fconfigure $outFile -encoding utf-8
puts -nonewline $outFile $htmlContent
close $outFile

exit 0

__HTML__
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
:root{ color-scheme:light; --ink:#1b1c1f; --muted:#6c6e75; --faint:#9a9ca3; --card:#fff; --line:#e9eaee; --accent:#5b5bd6; --accent2:#7c5cff; --ok:#22a06b; --err:#e0533d;
