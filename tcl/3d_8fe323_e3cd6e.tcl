#!/usr/bin/env tcl
# abstraction-provenance: {"artifact_sha256": "f0c5913d39cfc3808931bbb7475fc200ff8b2dcaf90d72c19a34162ce9778d75", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "tcl"}
# 3d_8fe323.css — portiert nach tcl
# Quelle: css, Projects@abstractions:css/3d_8fe323.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# Erzeugt die CSS-Datei 3d_8fe323.css
# Portierung von CSS zu Tcl 8.6

proc write_css_file {filename} {
    set fp [open $filename w]
    
    puts $fp "/* abstraction-provenance: {\"artifact_sha256\": \"e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee\", \"source_sha256\": \"8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097\", \"target_language\": \"css\"} */"
    puts $fp "/* 3d.html — portiert nach css */"
    puts $fp "/* Quelle: html, Projects@abstractions:public/3d.html */"
    puts $fp "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */"
    puts $fp ""
    puts $fp ":root{"
    puts $fp "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;"
    puts $fp "  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;"
    puts $fp "  color-scheme: light;"
    puts $fp "}"
    puts $fp "@media (prefers-color-scheme: dark){"
    puts $fp "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;"
    puts $fp "         color-scheme: dark; }"
    puts $fp "}"
    puts $fp "*{box-sizing:border-box}"
    puts $fp "body{margin:0;background:var(--bg);color:var(--text);"
    puts $fp "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}"
    puts $fp ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}"
    puts $fp ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;"
    puts $fp "         color:var(--ac);margin:0 0 10px}"
    puts $fp "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}"
    puts $fp ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}"
    puts $fp ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}"
    puts $fp "@media (max-width:880px){ .raster{grid-template-columns:1fr} }"
    puts $fp ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;"
    puts $fp "        min-height:520px;aspect-ratio:16/11}"
    puts $fp ".buehne canvas{display:block;width:100%;height:100%}"
    puts $fp ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}"
    puts $fp "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;"
    puts $fp "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}"
    puts $fp "button:hover{border-color:var(--ac)}"
    puts $fp "button\[aria-pressed=\"true\"\]{background:var(--ac);border-color:var(--ac);color:#fff}"
    puts $fp ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}"
    puts $fp ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;"
    puts $fp "          color:var(--muted);margin:0 0 12px}"
    puts $fp ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}"
    puts $fp ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}"
    puts $fp ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}"
    puts $fp ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;"
    puts $fp "         color:var(--muted);margin:0 0 3px}"
    puts $fp ".feld dd{margin:0;font-weight:650}"
    puts $fp ".blaettern{display:flex;gap:8px;margin-top:16px}"
    puts $fp ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}"
    puts $fp ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}"
    puts $fp ".legende span{display:inline-flex;align-items:center;gap:9px}"
    puts $fp ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}"
    puts $fp ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}"
    puts $fp ".fehler{padding:40px;text-align:center;color:var(--muted)}"
    puts $fp "a{color:var(--ac)}"
    
    close $fp
}

# Hauptprogramm
if {$argc != 1} {
    puts stderr "Aufruf: [info script] <ausgabedatei>"
    exit 1
}

set output_file [lindex $argv 0]
write_css_file $output_file
