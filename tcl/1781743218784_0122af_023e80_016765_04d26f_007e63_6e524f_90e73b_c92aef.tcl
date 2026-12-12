#!/usr/bin/env tclsh
# abstraction-provenance: {"artifact_sha256": "5218903650e2029bf6008db626806135bf06addb2e89cca4944001b6e5bf30ba", "source_sha256": "c92aefb2177e994cf630c512eb02882ca8af8d7ac4a9c80e643ba0b156970775", "target_language": "tcl"}
# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_90e73b.fs — portiert nach tcl
# Quelle: fsharp, Projects@abstractions:fsharp/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_90e73b.fs
# Erzeugt: 2026-12-12 durch ABSTRACTIONS_MANAGER.py

# 1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f_90e73b.fs — portiert nach tcl
# Quelle: powershell, Projects@abstractions:powershell/1781743218784_0122af_023e80_016765_04d26f_007e63_6e524f.ps1
# Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

if {$argc != 1} {
    set ownName [file rootname [file tail $argv0]]
    puts stderr "Aufruf: $ownName <Ausgabedatei>"
    exit 1
}

set outputPath [lindex $argv 0]

# Roher HTML-Block bis zum Dateiende; Marker-Zeile "<HTML-BEGIN>" halten wir als Terminator mit festem Offset.
proc htmlContent {} {
    set fd [open $::argv0 r]
    fconfigure $fd -encoding utf-8 -translation binary
    set whole [read $fd]
    close $fd
    set marker "<HTML-BEGIN>\n"
    set idx [string first $marker $whole]
    if {$idx < 0} {
        error "HTML-Block nicht gefunden"
    }
    set start [expr {$idx + [string length $marker]}]
    set end [string length $whole]
    set tail [string range $whole $start $end]
    # Terminator-Zeile "<HTML-ENDE>" abschneiden
    set term "\n<HTML-ENDE>"
    set tIdx [string last $term $tail]
    if {$tIdx < 0} {
        error "HTML-Ende-Marke nicht gefunden"
    }
    return [string range $tail 0 [expr {$tIdx - 1}]]
}

if {[catch {htmlContent} html]} {
    puts stderr "Fehler beim Lesen des eingebetteten HTML-Blocks: $html"
    exit 1
}

if {[catch {open $outputPath w} fd]} {
    puts stderr "Fehler beim Schreiben der Datei $outputPath: $fd"
    exit 1
}
if {[catch {
    fconfigure $fd -encoding utf-8 -translation binary
    puts -nonewline $fd $html
} msg]} {
    catch {close $fd}
    puts stderr "Fehler beim Schreiben der Datei $outputPath: $msg"
    exit 1
}
if {[catch {close $fd} msg]} {
    puts stderr "Fehler beim Schreiben der Datei $outputPath: $msg"
    exit 1
}
exit 0
<HTML-BEGIN>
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
body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);min-height:100vh;background:radial-gradient(
