#!/usr/bin/perl
# abstraction-provenance: {"artifact_sha256": "d63a0ef25cd764112c9100f616288f80d878e4c95220c6f5d4f850533ff4b51a", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "perl5"}
# 3d_8fe323.css — portiert nach perl5
# Quelle: css, Projects@abstractions:css/3d_8fe323.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

use strict;
use warnings;

# abstraction-provenance: {"artifact_sha256": "e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "perl"}
# 3d.html — portiert nach css
# Quelle: html, Projects@abstractions:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

sub generate_css {
    my $css = "";

    # Root variables
    $css .= ":root{\n";
    $css .= "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n";
    $css .= "  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;\n";
    $css .= "  color-scheme: light;\n";
    $css .= "}\n";

    # Dark mode media query
    $css .= "\@media (prefers-color-scheme: dark){\n";
    $css .= "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n";
    $css .= "         color-scheme: dark; }\n";
    $css .= "}\n";

    # Universal selector
    $css .= "*{box-sizing:border-box}\n";

    # Body styles
    $css .= "body{margin:0;background:var(--bg);color:var(--text);\n";
    $css .= "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n";

    # Wrap class
    $css .= ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n";

    # Technik class
    $css .= ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n";
    $css .= "         color:var(--ac);margin:0 0 10px}\n";

    # Heading 1
    $css .= "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n";

    # Lede class
    $css .= ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n";

    # Raster grid
    $css .= ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n";

    # Media query for smaller screens
    $css .= "\@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n";

    # Buehne class
    $css .= ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n";
    $css .= "        min-height:520px;aspect-ratio:16/11}\n";

    # Canvas in buehne
    $css .= ".buehne canvas{display:block;width:100%;height:100%}\n";

    # Knoepfe class
    $css .= ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n";

    # Button styles
    $css .= "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n";
    $css .= "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n";
    $css .= "button:hover{border-color:var(--ac)}\n";
    $css .= "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n";

    # Karte class
    $css .= ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n";

    # Karte headings
    $css .= ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n";
    $css .= "          color:var(--muted);margin:0 0 12px}\n";
    $css .= ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n";

    # Karte subheading
    $css .= ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n";

    # Feld class
    $css .= ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n";
    $css .= ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n";
    $css .= "         color:var(--muted);margin:0 0 3px}\n";
    $css .= ".feld dd{margin:0;font-weight:650}\n";

    # Blaettern class
    $css .= ".blaettern{display:flex;gap:8px;margin-top:16px}\n";
    $css .= ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n";

    # Legende class
    $css .= ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n";
    $css .= ".legende span{display:inline-flex;align-items:center;gap:9px}\n";

    # Strich class
    $css .= ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n";

    # Fuss class
    $css .= ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n";

    # Fehler class
    $css .= ".fehler{padding:40px;text-align:center;color:var(--muted)}\n";

    # Anchor tag
    $css .= "a{color:var(--ac)}\n";

    return $css;
}

# Main execution
my $output_file = $ARGV[0] || '3d_8fe323.css';
open(my $fh, '>', $output_file) or die "Could not open file '$output_file' $!";
print $fh generate_css();
close $fh;

print "CSS file generated: $output_file\n";
