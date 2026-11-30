#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "c7e837b9b9918c0b1115422d1d2a468248a6fd1b7da96a6a4ea91513b3519eb5", "source_sha256": "0a544f696fa6adcfd2abc921a34651e3da8c00330caa5cc5c57bf5db23a967c0", "target_language": "ruby"}
# 3d_948857.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_948857.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "53a49e111e71471caba88613b8b30aa7d1b36d0e3a85061120424c4596cfd917", "source_sha256": "94885729e4ba377ddf2cb9714fce69ca5f9b052fac60946fde97fad90b92060b", "target_language": "ruby"}
# 3d.html — portiert nach css
# Quelle: html, Projects@tiktok-monitor:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

class CSSGenerator
  def initialize
    @rules = []
  end

  def add_rule(selector, properties)
    @rules << { selector: selector, properties: properties }
  end

  def generate
    output = ""
    @rules.each do |rule|
      output += "#{rule[:selector]} {\n"
      rule[:properties].each do |prop, value|
        output += "  #{prop}: #{value};\n"
      end
      output += "}\n"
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
    "--ac" => "#fe2c55",
    "--buehne" => "#0e1420",
    "--buehne-line" => "#1d2739",
    "color-scheme" => "light"
  })

  # Dark mode media query
  css.add_rule("@media (prefers-color-scheme: dark)", nil)
  css.add_rule("@media (prefers-color-scheme: dark) :root", {
    "--bg" => "#0f1115",
    "--panel" => "#171a21",
    "--line" => "#262b36",
    "--text" => "#f2f4f8",
    "--muted" => "#9aa3b2",
    "color-scheme" => "dark"
  })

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

  # Wrap container
  css.add_rule(".wrap", {
    "max-width" => "1240px",
    "margin" => "0 auto",
    "padding" => "34px 22px 60px"
  })

  # Technik heading
  css.add_rule(".technik", {
    "font-size" => "12px",
    "font-weight" => "700",
    "letter-spacing" => ".1em",
    "text-transform" => "uppercase",
    "color" => "var(--ac)",
    "margin" => "0 0 10px"
  })

  # Main heading
  css.add_rule("h1", {
    "font-size" => "clamp(30px,5vw,52px)",
    "line-height" => "1.05",
    "margin" => "0 0 14px",
    "letter-spacing" => "-.03em"
  })

  # Lede text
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
  css.add_rule("@media (max-width:880px)", nil)
  css.add_rule("@media (max-width:880px) .raster", {
    "grid-template-columns" => "1fr"
  })

  # Buehne stage area
  css.add_rule(".buehne", {
    "position" => "relative",
    "background" => "var(--buehne)",
    "border-radius" => "14px",
    "overflow" => "hidden",
    "min-height" => "520px",
    "aspect-ratio" => "16/11"
  })

  # Canvas in buehne
  css.add_rule(".buehne canvas", {
    "display" => "block",
    "width" => "100%",
    "height" => "100%"
  })

  # Buttons container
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

  # Card styles
  css.add_rule(".karte", {
    "background" => "var(--panel)",
    "border" => "1px solid var(--line)",
    "border-radius" => "14px",
    "padding" => "20px"
  })

  # Card headings
  css.add_rule(".karte h2", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".09em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 12px"
  })

  # Card subheadings
  css.add_rule(".karte h3", {
    "font-size" => "23px",
    "margin" => "0 0 4px",
    "letter-spacing" => "-.02em"
  })

  # Card subtitle
  css.add_rule(".karte .sub", {
    "color" => "var(--muted)",
    "margin" => "0 0 18px",
    "font-size" => "14.5px"
  })

  # Field styles
  css.add_rule(".feld", {
    "border-top" => "1px solid var(--line)",
    "padding" => "12px 0 0",
    "margin" => "0 0 12px"
  })

  # Field term
  css.add_rule(".feld dt", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".08em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 3px"
  })

  # Field description
  css.add_rule(".feld dd", {
    "margin" => "0",
    "font-weight" => "650"
  })

  # Pagination buttons
  css.add_rule(".blaettern", {
    "display" => "flex",
    "gap" => "8px",
    "margin-top" => "16px"
  })

  # Pagination button styles
  css.add_rule(".blaettern button", {
    "flex" => "1",
    "text-align" => "center",
    "line-height" => "1.25",
    "padding" => "11px 8px"
  })

  # Legend styles
  css.add_rule(".legende", {
    "display" => "flex",
    "gap" => "22px",
    "flex-wrap" => "wrap",
    "margin" => "16px 0 0",
    "font-size" => "13.5px",
    "color" => "var(--muted)"
  })

  # Legend items
  css.add_rule(".legende span", {
    "display" => "inline-flex",
    "align-items" => "center",
    "gap" => "9px"
  })

  # Line indicator
  css.add_rule(".strich", {
    "width" => "30px",
    "height" => "0",
    "border-top-width" => "3px",
    "border-top-style" => "solid",
    "display" => "inline-block"
  })

  # Footer
  css.add_rule(".fuss", {
    "margin" => "14px 0 0",
    "font-size" => "13px",
    "color" => "var(--muted)",
    "max-width" => "80ch"
  })

  # Error message
  css.add_rule(".fehler", {
    "padding" => "40px",
    "text-align" => "center",
    "color" => "var(--muted)"
  })

  # Links
  css.add_rule("a", {
    "color" => "var(--ac)"
  })

  css.generate
end

# Main execution
if __FILE__ == $0
  if ARGV.length != 1
    puts "Verwendung: #{$0} <ausgabedatei>"
    exit 1
  end

  output_file = ARGV[0]
  
  begin
    css_content = create_css
    File.write(output_file, css_content)
    puts "CSS-Datei erfolgreich erstellt: #{output_file}"
  rescue => e
    puts "Fehler beim Erstellen der CSS-Datei: #{e.message}"
    exit 1
  end
end
