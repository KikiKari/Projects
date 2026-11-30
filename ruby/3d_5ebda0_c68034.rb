#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "a2b8f408ade3bd4d9c28961ff7595bd5a1b410d5bf1ac0627b524d052d86cb42", "source_sha256": "c68034c85ce14f18292f1162828a6ecd1766818c4fcd0a7a0db8737a45528f27", "target_language": "ruby"}
# 3d_5ebda0.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_5ebda0.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

class CSSGenerator
  def initialize
    @variables = {
      'bg' => '#fbfaf7',
      'panel' => '#fff',
      'line' => '#e6e3dc',
      'text' => '#16191d',
      'muted' => '#5f6773',
      'ac' => '#6d5bd0',
      'buehne' => '#0e1420',
      'buehne-line' => '#1d2739'
    }
    
    @dark_variables = {
      'bg' => '#0f1115',
      'panel' => '#171a21',
      'line' => '#262b36',
      'text' => '#f2f4f8',
      'muted' => '#9aa3b2'
    }
  end
  
  def generate_css
    css = []
    
    # Comments
    css << "/* abstraction-provenance: {\"artifact_sha256\": \"b3690f4550f653ea3353aa8abe80e84390f2317f17e4c79709bb6f130450ae5f\", \"source_sha256\": \"5ebda0c91861b9d8d2ae99f5398be5d1575d3455820afa453f98b6f6cb14312f\", \"target_language\": \"css\"} */"
    css << "/* 3d.html — portiert nach css */"
    css << "/* Quelle: html, Projects@Program-Derivation:public/3d.html */"
    css << "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */"
    css << ""
    
    # Root variables
    css << ":root{"
    @variables.each do |name, value|
      css << "  --#{name}:#{value};"
    end
    css << "  color-scheme: light;"
    css << "}"
    
    # Dark mode media query
    css << "@media (prefers-color-scheme: dark){"
    css << "  :root{"
    @dark_variables.each do |name, value|
      css << "    --#{name}:#{value};"
    end
    css << "    color-scheme: dark;"
    css << "  }"
    css << "}"
    
    # Universal selector
    css << "*{box-sizing:border-box}"
    
    # Body styles
    css << "body{margin:0;background:var(--bg);color:var(--text);"
    css << "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}"
    
    # Wrap styles
    css << ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}"
    
    # Technik styles
    css << ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;"
    css << "         color:var(--ac);margin:0 0 10px}"
    
    # Heading styles
    css << "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}"
    
    # Lede styles
    css << ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}"
    
    # Raster styles
    css << ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}"
    
    # Raster media query
    css << "@media (max-width:880px){ .raster{grid-template-columns:1fr} }"
    
    # Buehne styles
    css << ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;"
    css << "        min-height:520px;aspect-ratio:16/11}"
    
    # Canvas styles
    css << ".buehne canvas{display:block;width:100%;height:100%}"
    
    # Knoepfe styles
    css << ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}"
    
    # Button styles
    css << "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;"
    css << "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}"
    css << "button:hover{border-color:var(--ac)}"
    css << "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}"
    
    # Karte styles
    css << ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}"
    css << ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;"
    css << "          color:var(--muted);margin:0 0 12px}"
    css << ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}"
    css << ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}"
    
    # Feld styles
    css << ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}"
    css << ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;"
    css << "         color:var(--muted);margin:0 0 3px}"
    css << ".feld dd{margin:0;font-weight:650}"
    
    # Blaettern styles
    css << ".blaettern{display:flex;gap:8px;margin-top:16px}"
    css << ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}"
    
    # Legende styles
    css << ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}"
    css << ".legende span{display:inline-flex;align-items:center;gap:9px}"
    css << ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}"
    
    # Fuss styles
    css << ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}"
    
    # Fehler styles
    css << ".fehler{padding:40px;text-align:center;color:var(--muted)}"
    
    # Link styles
    css << "a{color:var(--ac)}"
    
    css.join("\n")
  end
  
  def write_to_file(filename)
    File.open(filename, 'w') do |file|
      file.write(generate_css)
    end
  end
end

# Main execution
if __FILE__ == $0
  if ARGV.length != 1
    puts "Usage: #{$0} <output_filename>"
    exit 1
  end
  
  generator = CSSGenerator.new
  generator.write_to_file(ARGV[0])
end
