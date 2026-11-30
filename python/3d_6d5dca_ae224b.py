#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "df87be489cc1f9ec4a0bab7e8b9c1ec03ff89087922b1c5dc371cd772d9c3b75", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "python"}
# 3d_6d5dca.css — portiert nach python
# Quelle: css, Projects@abstractions:css/3d_6d5dca.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import sys
from pathlib import Path

def generate_css():
    """Generates the CSS content as a string."""
    css_lines = []

    # Root variables
    css_lines.append(":root{")
    css_lines.append("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;")
    css_lines.append("  --ac:#fe2c55; --buehne:#0e1420; --buehne-line:#1d2739;")
    css_lines.append("  color-scheme: light;")
    css_lines.append("}")

    # Dark mode media query
    css_lines.append("@media (prefers-color-scheme: dark){")
    css_lines.append("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;")
    css_lines.append("         color-scheme: dark; }")
    css_lines.append("}")

    # Universal selector
    css_lines.append("*{box-sizing:border-box}")

    # Body styles
    css_lines.append("body{margin:0;background:var(--bg);color:var(--text);")
    css_lines.append("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}")

    # Wrap container
    css_lines.append(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}")

    # Technik section
    css_lines.append(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;")
    css_lines.append("         color:var(--ac);margin:0 0 10px}")

    # Headings
    css_lines.append("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}")
    css_lines.append(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}")

    # Grid layout
    css_lines.append(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}")
    css_lines.append("@media (max-width:880px){ .raster{grid-template-columns:1fr} }")

    # Stage area
    css_lines.append(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;")
    css_lines.append("        min-height:520px;aspect-ratio:16/11}")
    css_lines.append(".buehne canvas{display:block;width:100%;height:100%}")

    # Buttons
    css_lines.append(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}")
    css_lines.append("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;")
    css_lines.append("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}")
    css_lines.append("button:hover{border-color:var(--ac)}")
    css_lines.append("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}")

    # Card styling
    css_lines.append(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}")
    css_lines.append(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;")
    css_lines.append("          color:var(--muted);margin:0 0 12px}")
    css_lines.append(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}")
    css_lines.append(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}")

    # Field definitions
    css_lines.append(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}")
    css_lines.append(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;")
    css_lines.append("         color:var(--muted);margin:0 0 3px}")
    css_lines.append(".feld dd{margin:0;font-weight:650}")

    # Pagination controls
    css_lines.append(".blaettern{display:flex;gap:8px;margin-top:16px}")
    css_lines.append(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}")

    # Legend
    css_lines.append(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}")
    css_lines.append(".legende span{display:inline-flex;align-items:center;gap:9px}")
    css_lines.append(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}")

    # Footer
    css_lines.append(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}")
    css_lines.append(".fehler{padding:40px;text-align:center;color:var(--muted)}")

    # Links
    css_lines.append("a{color:var(--ac)}")

    return "\n".join(css_lines)

def write_css_to_file(filename):
    """Writes the generated CSS to a file."""
    css_content = generate_css()
    with open(filename, 'w', encoding='utf-8') as f:
        f.write(css_content)

def main():
    if len(sys.argv) != 2:
        print("Usage: python 3d_6d5dca.py <output_filename>")
        sys.exit(1)
    
    output_filename = sys.argv[1]
    write_css_to_file(output_filename)
    print(f"CSS written to {output_filename}")

if __name__ == "__main__":
    main()
