#!/usr/bin/env tclsh8.6
# abstraction-provenance: {"artifact_sha256": "09d23382e0e3ec9a8f0f49ca95ab3a1a781a568629e4649fbb200d38b6dc81a3", "source_sha256": "1dee9e4c7412928f33a6e19e650edb274f29aefa8189fad8151327e63ec78142", "target_language": "tcl"}
# tiktok-embed-viewer.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/tiktok-embed-viewer.css
# Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

# tiktok-embed-viewer.css generator
# Erzeugt die CSS-Datei durch strukturierte Generierung

proc generateCSS {} {
    set css {}

    # Root-Regel mit Dark-Mode-Variablen
    lappend css ":root{"
    lappend css "  --bg:#0f1115; --card:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;"
    lappend css "  --accent:#25f4ee; --accent2:#fe2c55; --ok:#22c55e; --off:#6b7280;"
    lappend css "  color-scheme: dark;"
    lappend css "}"

    # Light-Mode-Überschreibung
    lappend css "@media (prefers-color-scheme: light){"
    lappend css "  :root{ --bg:#f6f7f9; --card:#fff; --line:#e3e6ea; --text:#16191d; --muted:#6b7280; }"
    lappend css "}"

    # Globale Reset- und Basisregeln
    lappend css "*{box-sizing:border-box}"
    lappend css "body{margin:0;background:var(--bg);color:var(--text);"
    lappend css "     font:15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}"

    # Layout-Komponenten
    lappend css ".wrap{max-width:1120px;margin:0 auto;padding:16px}"
    lappend css "header{display:flex;gap:12px;align-items:center;flex-wrap:wrap;margin-bottom:14px}"
    lappend css "h1{font-size:17px;margin:0;font-weight:650}"

    # Badge-Stile
    lappend css ".badge{display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:700;"
    lappend css "       padding:3px 10px;border-radius:99px;background:#2a2f3a;color:var(--muted)}"
    lappend css ".badge.live{background:var(--accent2);color:#fff}"
    lappend css ".badge .dot{width:7px;height:7px;border-radius:50%;background:currentColor}"
    lappend css ".badge.live .dot{animation:pulse 1.6s infinite}"

    # Pulse-Animation
    lappend css "@keyframes pulse{0%,100%{opacity:1}50%{opacity:.25}}"

    # Formularelemente
    lappend css "input,select,button{font:inherit;border-radius:8px;border:1px solid var(--line);"
    lappend css "                    background:var(--card);color:var(--text);padding:8px 11px}"
    lappend css "button{cursor:pointer;font-weight:600}"
    lappend css "button.primary{background:var(--accent2);border-color:var(--accent2);color:#fff}"

    # Row und Grid-Layout
    lappend css ".row{display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:12px}"
    lappend css ".grid{display:grid;grid-template-columns:minmax(0,2fr) minmax(260px,1fr);gap:14px}"
    lappend css "@media (max-width:860px){ .grid{grid-template-columns:1fr} }"

    # Card-Stile
    lappend css ".card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px}"

    # Player-Container
    lappend css ".player{position:relative;width:100%;aspect-ratio:9/16;max-height:78vh;background:#000;"
    lappend css "        border-radius:12px;overflow:hidden;border:1px solid var(--line)}"
    lappend css ".player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}"

    # Placeholder für Player
    lappend css ".placeholder{position:absolute;inset:0;display:flex;flex-direction:column;gap:8px;"
    lappend css "             align-items:center;justify-content:center;color:var(--muted);text-align:center;padding:24px}"

    # Überschriften und Metadaten
    lappend css "h2{font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--muted);"
    lappend css "   margin:0 0 8px;font-weight:600}"
    lappend css ".meta{color:var(--muted);font-size:13px}"

    # Stream-Liste
    lappend css ".stream{display:flex;gap:10px;padding:7px 0;border-bottom:1px solid var(--line);font-size:13.5px}"
    lappend css ".stream:last-child{border-bottom:0}"
    lappend css ".stream .when{color:var(--muted);white-space:nowrap;font-variant-numeric:tabular-nums}"
    lappend css ".stream .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}"
    lappend css ".stream.now{color:var(--accent2);font-weight:600}"

    # Notizen
    lappend css ".note{font-size:12.5px;color:var(--muted);margin-top:10px;line-height:1.45}"

    # Links
    lappend css "a{color:var(--accent2)} a:hover{text-decoration:underline}"

    # Fehlermeldungen
    lappend css ".err{background:#3a1d22;border:1px solid #5c2a33;color:#ffb4c0;padding:9px 12px;"
    lappend css "     border-radius:8px;font-size:13px;margin-bottom:10px}"

    # Light-Mode-Fehlermeldungen
    lappend css "@media (prefers-color-scheme: light){ .err{background:#fdeceb;border-color:#f5c6c2;color:#b91c1c} }"

    return [join $css "\n"]
}

# Hauptprogramm
if {[llength $argv] != 1} {
    puts stderr "Usage: $argv0 <output-file>"
    exit 1
}

lassign $argv outputFile

# Generiere CSS
set cssContent [generateCSS]

# Schreibe in Datei
if {[catch {
    set f [open $outputFile w]
    puts -nonewline $f $cssContent
    close $f
} err]} {
    puts stderr "Fehler beim Schreiben nach $outputFile: $err"
    exit 1
}
