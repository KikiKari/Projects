#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "869a15ac5fc84a68a839095d59f2b1650b5d4d5effb6ff815f508f4196b72686", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "ruby"}
# 3d_8fe323.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_8fe323.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee", "source_sha256": "8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097", "target_language": "ruby"}
# 3d.html — portiert nach css
# Quelle: html, Projects@abstractions:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

class CSSGenerator
  def initialize
    @rules = []
  end

  def add_rule(selector, properties)
    @rules << { selector: selector, properties: properties }
  end

  def add_media_query(condition, rules)
    @rules << { media: condition, rules: rules }
  end

  def generate
    output = ""
    @rules.each do |rule|
      if rule[:media]
        output += "@media #{rule[:media]} {\n"
        rule[:rules].each do |inner_rule|
          output += "  #{inner_rule[:selector]} {\n"
          inner_rule[:properties].each do |prop, value|
            output += "    #{prop}: #{value};\n"
          end
          output += "  }\n"
        end
        output += "}\n"
      else
        output += "#{rule[:selector]} {\n"
        rule[:properties].each do |prop, value|
          output += "  #{prop}: #{value};\n"
        end
        output += "}\n"
      end
    end
    output
  end
end

def create_css
  css = CSSGenerator.new
  
  # Root variables
  css.add_rule(":root", {
    "--bg" => "#fbfaf7",
    "--panel" => "#fff",
    "--line" => "#e6e3dc",
    "--text" => "#16191d",
    "--muted" => "#5f6773",
    "--ac" => "#0f766e",
    "--buehne" => "#0e1420",
    "--buehne-line" => "#1d2739",
    "color-scheme" => "light"
  })
  
  # Dark mode media query
  dark_mode_rules = [
    {
      selector: ":root",
      properties: {
        "--bg" => "#0f1115",
        "--panel" => "#171a21",
        "--line" => "#262b36",
        "--text" => "#f2f4f8",
        "--muted" => "#9aa3b2",
        "color-scheme" => "dark"
      }
    }
  ]
  css.add_media_query("(prefers-color-scheme: dark)", dark_mode_rules)
  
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
  
  # Raster grid
  css.add_rule(".raster", {
    "display" => "grid",
    "grid-template-columns" => "minmax(0,1fr) 288px",
    "gap" => "18px",
    "align-items" => "start"
  })
  
  # Raster media query
  raster_media_rules = [
    {
      selector: ".raster",
      properties: {
        "grid-template-columns" => "1fr"
      }
    }
  ]
  css.add_media_query("(max-width:880px)", raster_media_rules)
  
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
  
  # Button hover
  css.add_rule("button:hover", {
    "border-color" => "var(--ac)"
  })
  
  # Active button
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
  
  # Karte headings
  css.add_rule(".karte h2", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".09em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 12px"
  })
  
  css.add_rule(".karte h3", {
    "font-size" => "23px",
    "margin" => "0 0 4px",
    "letter-spacing" => "-.02em"
  })
  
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
  
  css.add_rule(".feld dt", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".08em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 3px"
  })
  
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
  
  css.add_rule(".legende span", {
    "display" => "inline-flex",
    "align-items" => "center",
    "gap" => "9px"
  })
  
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
  
  css.generate
end

# Main execution
if __FILE__ == $0
  if ARGV.length != 1
    puts "Usage: #{$0} <output_file>"
    exit 1
  end

  output_file = ARGV[0]
  
  begin
    css_content = create_css
    File.write(output_file, css_content)
    puts "CSS file generated successfully: #{output_file}"
  rescue => e
    puts "Error generating CSS file: #{e.message}"
    exit 1
  end
end
