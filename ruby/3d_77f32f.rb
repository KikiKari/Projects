#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c814539677af769657b9a400176dd9bc465c22899dff94975e3d05b78c0c63a6", "source_sha256": "77f32f8d00a7c0f8387135a3233e4f5f03342f3470c47ea503d8081f71b8c9fd", "target_language": "ruby"}
# 3d.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "b19f0892bbfb0737bd3f85b00419d84851499531edc000a1d931d93703697507", "source_sha256": "1af3533731f49a592a9bf1403bd2219e023d0d8fc974ae8ed0223565071239ed", "target_language": "ruby"}
# 3d.html — portiert nach css
# Quelle: html, Projects@MCP-Server-Monitor:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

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
    css << "/* abstraction-provenance: {\"artifact_sha256\": \"b19f0892bbfb0737bd3f85b00419d84851499531edc000a1d931d93703697507\", \"source_sha256\": \"1af3533731f49a592a9bf1403bd2219e023d0d8fc974ae8ed0223565071239ed\", \"target_language\": \"css\"} */"
    css << "/* 3d.html — portiert nach css */"
    css << "/* Quelle: html, Projects@MCP-Server-Monitor:public/3d.html */"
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

def create_3d_css
  css_gen = CSSGenerator.new

  # Root variables
  css_gen.add_rule(":root", {
    "--bg" => "#fbfaf7",
    "--panel" => "#fff",
    "--line" => "#e6e3dc",
    "--text" => "#16191d",
    "--muted" => "#5f6773",
    "--ac" => "#6d5bd0",
    "--buehne" => "#0e1420",
    "--buehne-line" => "#1d2739",
    "color-scheme" => "light"
  })

  # Media query for dark mode
  css_gen.add_rule("@media (prefers-color-scheme: dark)", [
    ":root" => {
      "--bg" => "#0f1115",
      "--panel" => "#171a21",
      "--line" => "#262b36",
      "--text" => "#f2f4f8",
      "--muted" => "#9aa3b2",
      "color-scheme" => "dark"
    }
  ])

  # Universal selector
  css_gen.add_rule("*", {
    "box-sizing" => "border-box"
  })

  # Body styles
  css_gen.add_rule("body", {
    "margin" => "0",
    "background" => "var(--bg)",
    "color" => "var(--text)",
    "font" => "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
  })

  # Wrap styles
  css_gen.add_rule(".wrap", {
    "max-width" => "1240px",
    "margin" => "0 auto",
    "padding" => "34px 22px 60px"
  })

  # Technik styles
  css_gen.add_rule(".technik", {
    "font-size" => "12px",
    "font-weight" => "700",
    "letter-spacing" => ".1em",
    "text-transform" => "uppercase",
    "color" => "var(--ac)",
    "margin" => "0 0 10px"
  })

  # Heading styles
  css_gen.add_rule("h1", {
    "font-size" => "clamp(30px,5vw,52px)",
    "line-height" => "1.05",
    "margin" => "0 0 14px",
    "letter-spacing" => "-.03em"
  })

  # Lede styles
  css_gen.add_rule(".lede", {
    "font-size" => "16.5px",
    "color" => "var(--muted)",
    "max-width" => "62ch",
    "margin" => "0 0 26px"
  })

  # Raster grid
  css_gen.add_rule(".raster", {
    "display" => "grid",
    "grid-template-columns" => "minmax(0,1fr) 288px",
    "gap" => "18px",
    "align-items" => "start"
  })

  # Raster media query
  css_gen.add_rule("@media (max-width:880px)", [
    ".raster" => {
      "grid-template-columns" => "1fr"
    }
  ])

  # Buehne styles
  css_gen.add_rule(".buehne", {
    "position" => "relative",
    "background" => "var(--buehne)",
    "border-radius" => "14px",
    "overflow" => "hidden",
    "min-height" => "520px",
    "aspect-ratio" => "16/11"
  })

  # Canvas styles
  css_gen.add_rule(".buehne canvas", {
    "display" => "block",
    "width" => "100%",
    "height" => "100%"
  })

  # Knoepfe styles
  css_gen.add_rule(".knoepfe", {
    "position" => "absolute",
    "top" => "14px",
    "right" => "14px",
    "display" => "flex",
    "gap" => "8px",
    "z-index" => "2"
  })

  # Button styles
  css_gen.add_rule("button", {
    "font" => "inherit",
    "font-size" => "14px",
    "font-weight" => "600",
    "padding" => "9px 14px",
    "border-radius" => "9px",
    "border" => "1px solid var(--line)",
    "background" => "var(--panel)",
    "color" => "var(--text)",
    "cursor" => "pointer"
  })

  # Button hover
  css_gen.add_rule("button:hover", {
    "border-color" => "var(--ac)"
  })

  # Active button
  css_gen.add_rule("button[aria-pressed=\"true\"]", {
    "background" => "var(--ac)",
    "border-color" => "var(--ac)",
    "color" => "#fff"
  })

  # Karte styles
  css_gen.add_rule(".karte", {
    "background" => "var(--panel)",
    "border" => "1px solid var(--line)",
    "border-radius" => "14px",
    "padding" => "20px"
  })

  # Karte heading 2
  css_gen.add_rule(".karte h2", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".09em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 12px"
  })

  # Karte heading 3
  css_gen.add_rule(".karte h3", {
    "font-size" => "23px",
    "margin" => "0 0 4px",
    "letter-spacing" => "-.02em"
  })

  # Karte subheading
  css_gen.add_rule(".karte .sub", {
    "color" => "var(--muted)",
    "margin" => "0 0 18px",
    "font-size" => "14.5px"
  })

  # Feld styles
  css_gen.add_rule(".feld", {
    "border-top" => "1px solid var(--line)",
    "padding" => "12px 0 0",
    "margin" => "0 0 12px"
  })

  # Feld term
  css_gen.add_rule(".feld dt", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".08em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 3px"
  })

  # Feld description
  css_gen.add_rule(".feld dd", {
    "margin" => "0",
    "font-weight" => "600"
  })

  # Blaettern styles
  css_gen.add_rule(".blaettern", {
    "display" => "flex",
    "gap" => "8px",
    "margin-top" => "16px"
  })

  # Blaettern buttons
  css_gen.add_rule(".blaettern button", {
    "flex" => "1",
    "text-align" => "center",
    "line-height" => "1.25",
    "padding" => "11px 8px"
  })

  # Legende styles
  css_gen.add_rule(".legende", {
    "display" => "flex",
    "gap" => "22px",
    "flex-wrap" => "wrap",
    "margin" => "16px 0 0",
    "font-size" => "13.5px",
    "color" => "var(--muted)"
  })

  # Legende span
  css_gen.add_rule(".legende span", {
    "display" => "inline-flex",
    "align-items" => "center",
    "gap" => "9px"
  })

  # Strich styles
  css_gen.add_rule(".strich", {
    "width" => "30px",
    "height" => "0",
    "border-top-width" => "3px",
    "border-top-style" => "solid",
    "display" => "inline-block"
  })

  # Fuss styles
  css_gen.add_rule(".fuss", {
    "margin" => "14px 0 0",
    "font-size" => "13px",
    "color" => "var(--muted)",
    "max-width" => "80ch"
  })

  # Fehler styles
  css_gen.add_rule(".fehler", {
    "padding" => "40px",
    "text-align" => "center",
    "color" => "var(--muted)"
  })

  # Link styles
  css_gen.add_rule("a", {
    "color" => "var(--ac)"
  })

  css_gen.generate_css
end

# Main execution
if __FILE__ == $0
  if ARGV.length != 1
    puts "Usage: #{$0} <output_file>"
    exit 1
  end

  output_file = ARGV[0]
  
  begin
    css_content = create_3d_css
    File.write(output_file, css_content)
    puts "CSS file generated successfully: #{output_file}"
  rescue => e
    puts "Error generating CSS file: #{e.message}"
    exit 1
  end
end
