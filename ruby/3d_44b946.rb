#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "5f1c11873cb62ee817e08a772a847e8fc5d36e7ae4a68a737b0d9a4b2a11afd8", "source_sha256": "6a75c99c60db4154a2a0f765da8126d4f34bba61eb74e6beb379994d505544fd", "target_language": "ruby"}
# 3d_44b946.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_44b946.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "1f978e8c21c98d37fe72bb3120cfa483a0ba69f101e4593c56df63ddf36cdebf", "source_sha256": "44b94693f002cdbf68dac4e3bb32cff2600b7ff9320fbd036ebc07aa0df7f30a", "target_language": "ruby"}
# 3d.html — portiert nach css
# Quelle: html, Projects@Vision-Check:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

class CSSGenerator
  def initialize
    @rules = []
  end

  def add_rule(selector, properties)
    @rules << { selector: selector, properties: properties }
  end

  def generate
    output = []
    
    # Root variables
    output << ":root{"
    output << "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;"
    output << "  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;"
    output << "  color-scheme: light;"
    output << "}"
    
    # Dark mode media query
    output << "@media (prefers-color-scheme: dark){"
    output << "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;"
    output << "         color-scheme: dark; }"
    output << "}"
    
    # Universal selector
    output << "*{box-sizing:border-box}"
    
    # Body styles
    output << "body{margin:0;background:var(--bg);color:var(--text);"
    output << "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}"
    
    # Wrap container
    output << ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}"
    
    # Technik heading
    output << ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;"
    output << "         color:var(--ac);margin:0 0 10px}"
    
    # Main heading
    output << "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}"
    
    # Lede text
    output << ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}"
    
    # Raster grid
    output << ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}"
    
    # Raster responsive
    output << "@media (max-width:880px){ .raster{grid-template-columns:1fr} }"
    
    # Buehne container
    output << ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;"
    output << "        min-height:520px;aspect-ratio:16/11}"
    
    # Canvas in buehne
    output << ".buehne canvas{display:block;width:100%;height:100%}"
    
    # Control buttons
    output << ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}"
    
    # Button styles
    output << "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;"
    output << "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}"
    
    # Button hover state
    output << "button:hover{border-color:var(--ac)}"
    
    # Active button state
    output << "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}"
    
    # Card container
    output << ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}"
    
    # Card headings
    output << ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;"
    output << "          color:var(--muted);margin:0 0 12px}"
    
    output << ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}"
    
    # Card subheading
    output << ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}"
    
    # Field definitions
    output << ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}"
    
    output << ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;"
    output << "         color:var(--muted);margin:0 0 3px}"
    
    output << ".feld dd{margin:0;font-weight:650}"
    
    # Pagination controls
    output << ".blaettern{display:flex;gap:8px;margin-top:16px}"
    
    output << ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}"
    
    # Legend styles
    output << ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}"
    
    output << ".legende span{display:inline-flex;align-items:center;gap:9px}"
    
    # Line element in legend
    output << ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}"
    
    # Footer text
    output << ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}"
    
    # Error message
    output << ".fehler{padding:40px;text-align:center;color:var(--muted)}"
    
    # Link styles
    output << "a{color:var(--ac)}"
    
    output.join("\n")
  end
end

# Main execution
if __FILE__ == $0
  generator = CSSGenerator.new
  css_content = generator.generate
  
  if ARGV.length > 0
    File.write(ARGV[0], css_content)
    puts "CSS written to #{ARGV[0]}"
  else
    puts css_content
  end
end
