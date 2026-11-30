#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "1e1811485ac05cc687c585aa8c1f57910d7722d0d7569df159ed898d9377bbf3", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "ruby"}
# 3d_b9a6d1.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a", "source_sha256": "b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3", "target_language": "ruby"}
# 3d.html — portiert nach css
# Quelle: html, Projects@clawhub:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

class CSSGenerator
  def initialize
    @variables = {
      'bg' => '#fbfaf7',
      'panel' => '#fff',
      'line' => '#e6e3dc',
      'text' => '#16191d',
      'muted' => '#5f6773',
      'ac' => '#f5654a',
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
    
    # Root variables
    css << ":root{"
    @variables.each do |key, value|
      css << "  --#{key}:#{value};"
    end
    css << "  color-scheme: light;"
    css << "}"
    css << ""
    
    # Dark mode media query
    css << "@media (prefers-color-scheme: dark){"
    css << "  :root{"
    @dark_variables.each do |key, value|
      css << "         --#{key}:#{value};"
    end
    css << "         color-scheme: dark; }"
    css << "}"
    css << ""
    
    # Universal selector
    css << "*{box-sizing:border-box}"
    css << ""
    
    # Body styles
    css << "body{margin:0;background:var(--bg);color:var(--text);"
    css << "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}"
    css << ""
    
    # Wrap container
    css << ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}"
    css << ""
    
    # Technik heading
    css << ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;"
    css << "         color:var(--ac);margin:0 0 10px}"
    css << ""
    
    # Main heading
    css << "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}"
    css << ""
    
    # Lede text
    css << ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}"
    css << ""
    
    # Raster grid
    css << ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}"
    css << ""
    
    # Media query for raster
    css << "@media (max-width:880px){" 
    css << "  .raster{grid-template-columns:1fr}" 
    css << "}"
    css << ""
    
    # Stage area
    css << ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;"
    css << "        min-height:520px;aspect-ratio:16/11}"
    css << ""
    
    # Canvas in stage
    css << ".buehne canvas{display:block;width:100%;height:100%}"
    css << ""
    
    # Buttons container
    css << ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}"
    css << ""
    
    # Button styles
    css << "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;"
    css << "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}"
    css << ""
    
    # Button hover state
    css << "button:hover{border-color:var(--ac)}"
    css << ""
    
    # Active button state
    css << "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}"
    css << ""
    
    # Card styles
    css << ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}"
    css << ""
    
    # Card headings
    css << ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;"
    css << "          color:var(--muted);margin:0 0 12px}"
    css << ""
    
    css << ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}"
    css << ""
    
    css << ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}"
    css << ""
    
    # Field styles
    css << ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}"
    css << ""
    
    css << ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;"
    css << "         color:var(--muted);margin:0 0 3px}"
    css << ""
    
    css << ".feld dd{margin:0;font-weight:650}"
    css << ""
    
    # Pagination buttons
    css << ".blaettern{display:flex;gap:8px;margin-top:16px}"
    css << ""
    
    css << ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}"
    css << ""
    
    # Legend styles
    css << ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}"
    css << ""
    
    css << ".legende span{display:inline-flex;align-items:center;gap:9px}"
    css << ""
    
    # Line element
    css << ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}"
    css << ""
    
    # Footer
    css << ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}"
    css << ""
    
    # Error message
    css << ".fehler{padding:40px;text-align:center;color:var(--muted)}"
    css << ""
    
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
