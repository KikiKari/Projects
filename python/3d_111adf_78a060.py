#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "737ed280a2edbd48eaf0db56bc61b058e46b655ff1117df0ffbf81c74b250c21", "source_sha256": "78a0609ef754dbf7d5febd3f84528c99312484c2849efc2a8b8f79ee4a5792e3", "target_language": "python"}
# 3d_111adf.css — portiert nach python
# Quelle: css, Projects@abstractions:css/3d_111adf.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import sys

def generate_css():
    """Generates the CSS content as a string."""
    css = []
    
    # Root variables
    css.append(":root{")
    css.append("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;")
    css.append("  --ac:#2481cc; --buehne:#0e1420; --buehne-line:#1d2739;")
    css.append("  color-scheme: light;")
    css.append("}")
    
    # Dark mode media query
    css.append("@media (prefers-color-scheme: dark){")
    css.append("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;")
    css.append("         color-scheme: dark; }")
    css.append("}")
    
    # Universal selector
    css.append("*{box-sizing:border-box}")
    
    # Body styles
    css.append("body{margin:0;background:var(--bg);color:var(--text);")
    css.append("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}")
    
    # Wrap class
    css.append(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}")
    
    # Technik class
    css.append(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;")
    css.append("         color:var(--ac);margin:0 0 10px}")
    
    # Heading 1
    css.append("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}")
    
    # Lede class
    css.append(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}")
    
    # Raster grid
    css.append(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}")
    
    # Media query for raster
    css.append("@media (max-width:880px){ .raster{grid-template-columns:1fr} }")
    
    # Buehne class
    css.append(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;")
    css.append("        min-height:520px;aspect-ratio:16/11}")
    
    # Canvas in buehne
    css.append(".buehne canvas{display:block;width:100%;height:100%}")
    
    # Knoepfe class
    css.append(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}")
    
    # Button styles
    css.append("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;")
    css.append("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}")
    
    css.append("button:hover{border-color:var(--ac)}")
    
    css.append("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}")
    
    # Karte class
    css.append(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}")
    
    css.append(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;")
    css.append("          color:var(--muted);margin:0 0 12px}")
    
    css.append(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}")
    
    css.append(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}")
    
    # Feld class
    css.append(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}")
    
    css.append(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;")
    css.append("         color:var(--muted);margin:0 0 3px}")
    
    css.append(".feld dd{margin:0;font-weight:650}")
    
    # Blaettern class
    css.append(".blaettern{display:flex;gap:8px;margin-top:16px}")
    
    css.append(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}")
    
    # Legende class
    css.append(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}")
    
    css.append(".legende span{display:inline-flex;align-items:center;gap:9px}")
    
    # Strich class
    css.append(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}")
    
    # Fuss class
    css.append(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}")
    
    # Fehler class
    css.append(".fehler{padding:40px;text-align:center;color:var(--muted)}")
    
    # Anchor tag
    css.append("a{color:var(--ac)}")
    
    return "\n".join(css)

def main(output_file):
    """Main function to write CSS to output file."""
    css_content = generate_css()
    with open(output_file, 'w', encoding='utf-8') as f:
        f.write(css_content)

if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Usage: python 3d_111adf.py <output_file>")
        sys.exit(1)
    
    output_file = sys.argv[1]
    main(output_file)
