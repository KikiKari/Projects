#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "bfa4f7b6a5ca057b069ef732c6902df5e13067de4b4c28d6204765afa7e16c49", "source_sha256": "78a0609ef754dbf7d5febd3f84528c99312484c2849efc2a8b8f79ee4a5792e3", "target_language": "ruby"}
# 3d_111adf.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_111adf.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "2f3de4b836bb7acbce554cafb1872078b7cb29aafb1f6de9aa7764a02f9a2cdd", "source_sha256": "111adf6b9c65ce31302bda7f1c9a87ea50cbd03c92f40bbe5efb205927786223", "target_language": "ruby"}
# 3d.html — portiert nach css
# Quelle: html, Projects@Weather-Check:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

require 'optparse'

class CSSGenerator
  def initialize
    @rules = []
  end

  def add_rule(selector, properties)
    @rules << { selector: selector, properties: properties }
  end

  def generate_css
    css = []
    
    # Add comments at the beginning
    css << "/* abstraction-provenance: {\"artifact_sha256\": \"2f3de4b836bb7acbce554cafb1872078b7cb29aafb1f6de9aa7764a02f9a2cdd\", \"source_sha256\": \"111adf6b9c65ce31302bda7f1c9a87ea50cbd03c92f40bbe5efb205927786223\", \"target_language\": \"css\"} */"
    css << "/* 3d.html — portiert nach css */"
    css << "/* Quelle: html, Projects@Weather-Check:public/3d.html */"
    css << "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */"
    css << ""
    
    @rules.each do |rule|
      css << "#{rule[:selector]}{"
      rule[:properties].each do |prop, value|
        css << "  #{prop}:#{value};"
      end
      css << "}"
      css << ""
    end
    
    css.join("\n")
  end
end

def generate_3d_styles
  css = CSSGenerator.new
  
  # Root variables
  css.add_rule(":root", {
    "--bg" => "#fbfaf7",
    "--panel" => "#fff",
    "--line" => "#e6e3dc",
    "--text" => "#16191d",
    "--muted" => "#5f6773",
    "--ac" => "#2481cc",
    "--buehne" => "#0e1420",
    "--buehne-line" => "#1d2739",
    "color-scheme" => "light"
  })
  
  # Dark mode media query
  css.add_rule("@media (prefers-color-scheme: dark)", [
    {
      "selector" => ":root",
      "properties" => {
        "--bg" => "#0f1115",
        "--panel" => "#171a21",
        "--line" => "#262b36",
        "--text" => "#f2f4f8",
        "--muted" => "#9aa3b2",
        "color-scheme" => "dark"
      }
    }
  ])
  
  # Universal selector
  css.add_rule("*", {
    "box-sizing" => "border-box"
  })
  
  # Body styles
  css.add_rule("body", {
    "margin" => "0",
    "background" => "var(--bg)",
    "color" => "var(--text)",
    "font" => "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
  })
  
  # Wrap styles
  css.add_rule(".wrap", {
    "max-width" => "1240px",
    "margin" => "0 auto",
    "padding" => "34px 22px 60px"
  })
  
  # Technik styles
  css.add_rule(".technik", {
    "font-size" => "12px",
    "font-weight" => "700",
    "letter-spacing" => ".1em",
    "text-transform" => "uppercase",
    "color" => "var(--ac)",
    "margin" => "0 0 10px"
  })
  
  # Heading styles
  css.add_rule("h1", {
    "font-size" => "clamp(30px,5vw,52px)",
    "line-height" => "1.05",
    "margin" => "0 0 14px",
    "letter-spacing" => "-.03em"
  })
  
  # Lede styles
  css.add_rule(".lede", {
    "font-size" => "16.5px",
    "color" => "var(--muted)",
    "max-width" => "62ch",
    "margin" => "0 0 26px"
  })
  
  # Raster grid styles
  css.add_rule(".raster", {
    "display" => "grid",
    "grid-template-columns" => "minmax(0,1fr) 288px",
    "gap" => "18px",
    "align-items" => "start"
  })
  
  # Raster media query
  css.add_rule("@media (max-width:880px)", [
    {
      "selector" => ".raster",
      "properties" => {
        "grid-template-columns" => "1fr"
      }
    }
  ])
  
  # Buehne styles
  css.add_rule(".buehne", {
    "position" => "relative",
    "background" => "var(--buehne)",
    "border-radius" => "14px",
    "overflow" => "hidden",
    "min-height" => "520px",
    "aspect-ratio" => "16/11"
  })
  
  # Canvas styles
  css.add_rule(".buehne canvas", {
    "display" => "block",
    "width" => "100%",
    "height" => "100%"
  })
  
  # Knoepfe styles
  css.add_rule(".knoepfe", {
    "position" => "absolute",
    "top" => "14px",
    "right" => "14px",
    "display" => "flex",
    "gap" => "8px",
    "z-index" => "2"
  })
  
  # Button styles
  css.add_rule("button", {
    "font" => "inherit",
    "font-size" => "14px",
    "font-weight" => "650",
    "padding" => "9px 14px",
    "border-radius" => "9px",
    "border" => "1px solid var(--line)",
    "background" => "var(--panel)",
    "color" => "var(--text)",
    "cursor" => "pointer"
  })
  
  # Button hover styles
  css.add_rule("button:hover", {
    "border-color" => "var(--ac)"
  })
  
  # Active button styles
  css.add_rule("button[aria-pressed=\"true\"]", {
    "background" => "var(--ac)",
    "border-color" => "var(--ac)",
    "color" => "#fff"
  })
  
  # Karte styles
  css.add_rule(".karte", {
    "background" => "var(--panel)",
    "border" => "1px solid var(--line)",
    "border-radius" => "14px",
    "padding" => "20px"
  })
  
  # Karte heading styles
  css.add_rule(".karte h2", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".09em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 12px"
  })
  
  # Karte subheading styles
  css.add_rule(".karte h3", {
    "font-size" => "23px",
    "margin" => "0 0 4px",
    "letter-spacing" => "-.02em"
  })
  
  # Karte sub styles
  css.add_rule(".karte .sub", {
    "color" => "var(--muted)",
    "margin" => "0 0 18px",
    "font-size" => "14.5px"
  })
  
  # Feld styles
  css.add_rule(".feld", {
    "border-top" => "1px solid var(--line)",
    "padding" => "12px 0 0",
    "margin" => "0 0 12px"
  })
  
  # Feld term styles
  css.add_rule(".feld dt", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".08em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 3px"
  })
  
  # Feld description styles
  css.add_rule(".feld dd", {
    "margin" => "0",
    "font-weight" => "650"
  })
  
  # Blaettern styles
  css.add_rule(".blaettern", {
    "display" => "flex",
    "gap" => "8px",
    "margin-top" => "16px"
  })
  
  # Blaettern button styles
  css.add_rule(".blaettern button", {
    "flex" => "1",
    "text-align" => "center",
    "line-height" => "1.25",
    "padding" => "11px 8px"
  })
  
  # Legende styles
  css.add_rule(".legende", {
    "display" => "flex",
    "gap" => "22px",
    "flex-wrap" => "wrap",
    "margin" => "16px 0 0",
    "font-size" => "13.5px",
    "color" => "var(--muted)"
  })
  
  # Legende span styles
  css.add_rule(".legende span", {
    "display" => "inline-flex",
    "align-items" => "center",
    "gap" => "9px"
  })
  
  # Strich styles
  css.add_rule(".strich", {
    "width" => "30px",
    "height" => "0",
    "border-top-width" => "3px",
    "border-top-style" => "solid",
    "display" => "inline-block"
  })
  
  # Fuss styles
  css.add_rule(".fuss", {
    "margin" => "14px 0 0",
    "font-size" => "13px",
    "color" => "var(--muted)",
    "max-width" => "80ch"
  })
  
  # Fehler styles
  css.add_rule(".fehler", {
    "padding" => "40px",
    "text-align" => "center",
    "color" => "var(--muted)"
  })
  
  # Link styles
  css.add_rule("a", {
    "color" => "var(--ac)"
  })
  
  css.generate_css
end

def main
  options = {}
  parser = OptionParser.new do |opts|
    opts.banner = "Usage: #{$0} [options]"
    opts.on("-o", "--output FILE", "Output to FILE") do |file|
      options[:output] = file
    end
  end

  begin
    parser.parse!
    
    css_content = generate_3d_styles
    
    if options[:output]
      File.write(options[:output], css_content)
      puts "CSS written to #{options[:output]}"
    else
      puts css_content
    end
    
  rescue OptionParser::InvalidOption => e
    puts "Error: #{e.message}"
    puts parser.help
    exit 1
  end
end

if __FILE__ == $0
  main
end
