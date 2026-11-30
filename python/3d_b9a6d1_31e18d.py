#!/usr/bin/env python3
# abstraction-provenance: {"artifact_sha256": "dc7b95960a6af79ac765dd2ec54bdf7b1601a27cbbe61fa43f7b92d587110890", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "python"}
# 3d_b9a6d1.css — portiert nach python
# Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

import sys

def generate_css():
    """Generate the complete CSS content as a string."""
    css_parts = []
    
    # Root variables
    css_parts.append(":root{")
    css_parts.append("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;")
    css_parts.append("  --ac:#f5654a; --buehne:#0e1420; --buehne-line:#1d2739;")
    css_parts.append("  color-scheme: light;")
    css_parts.append("}")
    
    # Dark mode media query
    css_parts.append("")
    css_parts.append("@media (prefers-color-scheme: dark){")
    css_parts.append("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;")
    css_parts.append("         color-scheme: dark; }")
    css_parts.append("}")
    
    # Universal selector
    css_parts.append("")
    css_parts.append("*{box-sizing:border-box}")
    
    # Body styles
    css_parts.append("")
    css_parts.append("body{margin:0;background:var(--bg);color:var(--text);")
    css_parts.append("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}")
    
    # Wrap container
    css_parts.append("")
    css_parts.append(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}")
    
    # Technik section
    css_parts.append("")
    css_parts.append(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;")
    css_parts.append("         color:var(--ac);margin:0 0 10px}")
    
    # Headings
    css_parts.append("")
    css_parts.append("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}")
    
    # Lede paragraph
    css_parts.append("")
    css_parts.append(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}")
    
    # Raster grid layout
    css_parts.append("")
    css_parts.append(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}")
    
    # Responsive raster for smaller screens
    css_parts.append("")
    css_parts.append("@media (max-width:880px){ ")
    css_parts.append("  .raster{grid-template-columns:1fr} ")
    css_parts.append("}")
    
    # Buehne stage area
    css_parts.append("")
    css_parts.append(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;")
    css_parts.append("        min-height:520px;aspect-ratio:16/11}")
    
    # Canvas in buehne
    css_parts.append("")
    css_parts.append(".buehne canvas{display:block;width:100%;height:100%}")
    
    # Control buttons
    css_parts.append("")
    css_parts.append(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}")
    
    # Button styles
    css_parts.append("")
    css_parts.append("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;")
    css_parts.append("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}")
    
    # Hover state for buttons
    css_parts.append("")
    css_parts.append("button:hover{border-color:var(--ac)}")
    
    # Active state for buttons
    css_parts.append("")
    css_parts.append("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}")
    
    # Card component
    css_parts.append("")
    css_parts.append(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}")
    
    # Card headings
    css_parts.append("")
    css_parts.append(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;")
    css_parts.append("          color:var(--muted);margin:0 0 12px}")
    
    css_parts.append("")
    css_parts.append(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}")
    
    # Subheading in card
    css_parts.append("")
    css_parts.append(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}")
    
    # Data field styling
    css_parts.append("")
    css_parts.append(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}")
    
    css_parts.append("")
    css_parts.append(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;")
    css_parts.append("         color:var(--muted);margin:0 0 3px}")
    
    css_parts.append("")
    css_parts.append(".feld dd{margin:0;font-weight:650}")
    
    # Pagination controls
    css_parts.append("")
    css_parts.append(".blaettern{display:flex;gap:8px;margin-top:16px}")
    
    css_parts.append("")
    css_parts.append(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}")
    
    # Legend styling
    css_parts.append("")
    css_parts.append(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}")
    
    css_parts.append("")
    css_parts.append(".legende span{display:inline-flex;align-items:center;gap:9px}")
    
    # Line element in legend
    css_parts.append("")
    css_parts.append(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}")
    
    # Footer text
    css_parts.append("")
    css_parts.append(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}")
    
    # Error message
    css_parts.append("")
    css_parts.append(".fehler{padding:40px;text-align:center;color:var(--muted)}")
    
    # Link styling
    css_parts.append("")
    css_parts.append("a{color:var(--ac)}")
    
    return "\n".join(css_parts)

def write_css_to_file(filename):
    """Write the generated CSS to a file."""
    css_content = generate_css()
    with open(filename, 'w', encoding='utf-8') as f:
        f.write(css_content)

def main():
    """Main function to handle command line arguments and generate CSS file."""
    if len(sys.argv) != 2:
        print("Usage: python script.py <output_filename>", file=sys.stderr)
        sys.exit(1)
    
    output_filename = sys.argv[1]
    write_css_to_file(output_filename)

if __name__ == "__main__":
    main()
