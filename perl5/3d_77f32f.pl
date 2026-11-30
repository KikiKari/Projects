#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "d1a1313a6a4789b0ff2ed11ca5dd293972d165e44ffbe44869d5a28bcf19799b", "source_sha256": "77f32f8d00a7c0f8387135a3233e4f5f03342f3470c47ea503d8081f71b8c9fd", "target_language": "perl5"}
# 3d.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/3d.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# Erzeuge CSS-Inhalt programmatisch
sub generate_css {
    my $css = "";

    # Root-Variablen
    $css .= ":root{\n";
    $css .= "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n";
    $css .= "  --ac:#6d5bd0; --buehne:#0e1420; --buehne-line:#1d2739;\n";
    $css .= "  color-scheme: light;\n";
    $css .= "}\n";

    # Dark mode media query
    $css .= "\@media (prefers-color-scheme: dark){\n";
    $css .= "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n";
    $css .= "         color-scheme: dark; }\n";
    $css .= "}\n";

    # Globale Styles
    $css .= "*{box-sizing:border-box}\n";
    $css .= "body{margin:0;background:var(--bg);color:var(--text);\n";
    $css .= "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n";
    $css .= ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n";

    # Technik Style
    $css .= ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n";
    $css .= "         color:var(--ac);margin:0 0 10px}\n";

    # Überschriften
    $css .= "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n";
    $css .= ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n";

    # Raster Layout
    $css .= ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n";
    $css .= "\@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n";

    # Bühne
    $css .= ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n";
    $css .= "        min-height:520px;aspect-ratio:16/11}\n";
    $css .= ".buehne canvas{display:block;width:100%;height:100%}\n";

    # Knöpfe
    $css .= ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n";
    $css .= "button{font:inherit;font-size:14px;font-weight:600;padding:9px 14px;border-radius:9px;\n";
    $css .= "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n";
    $css .= "button:hover{border-color:var(--ac)}\n";
    $css .= "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n";

    # Karte
    $css .= ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n";
    $css .= ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n";
    $css .= "          color:var(--muted);margin:0 0 12px}\n";
    $css .= ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n";
    $css .= ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n";

    # Felder
    $css .= ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n";
    $css .= ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n";
    $css .= "         color:var(--muted);margin:0 0 3px}\n";
    $css .= ".feld dd{margin:0;font-weight:600}\n";

    # Blättern
    $css .= ".blaettern{display:flex;gap:8px;margin-top:16px}\n";
    $css .= ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n";

    # Legende
    $css .= ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n";
    $css .= ".legende span{display:inline-flex;align-items:center;gap:9px}\n";
    $css .= ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n";

    # Fuß & Fehler
    $css .= ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n";
    $css .= ".fehler{padding:40px;text-align:center;color:var(--muted)}\n";

    # Links
    $css .= "a{color:var(--ac)}\n";

    return $css;
}

# Hauptprogramm
sub main {
    my $filename = shift @ARGV || '3d.css';
    
    open(my $fh, '>', $filename) or die "Kann Datei '$filename' nicht öffnen: $!";
    print $fh generate_css();
    close $fh;
    
    print "CSS erfolgreich in '$filename' geschrieben.\n";
}

main();
