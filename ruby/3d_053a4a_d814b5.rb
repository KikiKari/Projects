#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "a70e51d6148fe81e6416e8e23b91c5a0b1f7c050080114833b8d6051ab08d00d", "source_sha256": "d814b5fa581b3080572e19531ba742ecaaed31a441357b0bd0b5136aaeffef55", "target_language": "ruby"}
# 3d_053a4a.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_053a4a.css
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# abstraction-provenance: {"artifact_sha256": "39cdf1facfd3e19cbdc0a91042ca5c2d9248515a0591722e7c3e16b8d47a2712", "source_sha256": "053a4a25365c46b29ec10a81cfe903f6e9ea862724535da32839a93d5c3823f8", "target_language": "ruby"}
# 3d.html — portiert nach css
# Quelle: html, Projects@python-hardener:public/3d.html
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
    output = []
    
    # Add comments at the beginning
    output << "/* abstraction-provenance: {\"artifact_sha256\": \"39cdf1facfd3e19cbdc0a91042ca5c2d9248515a0591722e7c3e16b8d47a2712\", \"source_sha256\": \"053a4a25365c46b29ec10a81cfe903f6e9ea862724535da32839a93d5c3823f8\", \"target_language\": \"css\"} */"
    output << "/* 3d.html — portiert nach css */"
    output << "/* Quelle: html, Projects@python-hardener:public/3d.html */"
    output << "/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */"
    output << ""

    @rules.each do |rule|
      if rule[:media]
        output << "@media #{rule[:media]}{"
        rule[:rules].each do |inner_rule|
          output << "  #{inner_rule[:selector]}{"
          inner_rule[:properties].each do |prop, value|
            output << "    #{prop}:#{value};"
          end
          output << "  }"
        end
        output << "}"
      else
        output << "#{rule[:selector]}{"
        rule[:properties].each do |prop, value|
          output << "  #{prop}:#{value};"
        end
        output << "}"
      end
    end

    output.join("\n")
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
    "--ac" => "#b45309",
    "--buehne" => "#0e1420",
    "--buehne-line" => "#1d2739",
    "color-scheme" => "light"
  })

  # Dark mode media query
  css.add_media_query("(prefers-color-scheme: dark)", [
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
  ])

  # Universal selector
  css.add_rule("*", {
    "box-sizing" => "border-box"
  })

  # Body
  css.add_rule("body", {
    "margin" => "0",
    "background" => "var(--bg)",
    "color" => "var(--text)",
    "font" => "15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"
  })

  # Wrap
  css.add_rule(".wrap", {
    "max-width" => "1240px",
    "margin" => "0 auto",
    "padding" => "34px 22px 60px"
  })

  # Technik
  css.add_rule(".technik", {
    "font-size" => "12px",
    "font-weight" => "700",
    "letter-spacing" => ".1em",
    "text-transform" => "uppercase",
    "color" => "var(--ac)",
    "margin" => "0 0 10px"
  })

  # Heading 1
  css.add_rule("h1", {
    "font-size" => "clamp(30px,5vw,52px)",
    "line-height" => "1.05",
    "margin" => "0 0 14px",
    "letter-spacing" => "-.03em"
  })

  # Lede
  css.add_rule(".lede", {
    "font-size" => "16.5px",
    "color" => "var(--muted)",
    "max-width" => "62ch",
    "margin" => "0 0 26px"
  })

  # Raster
  css.add_rule(".raster", {
    "display" => "grid",
    "grid-template-columns" => "minmax(0,1fr) 288px",
    "gap" => "18px",
    "align-items" => "start"
  })

  # Raster media query
  css.add_media_query("(max-width:880px)", [
    {
      selector: ".raster",
      properties: {
        "grid-template-columns" => "1fr"
      }
    }
  ])

  # Buehne
  css.add_rule(".buehne", {
    "position" => "relative",
    "background" => "var(--buehne)",
    "border-radius" => "14px",
    "overflow" => "hidden",
    "min-height" => "520px",
    "aspect-ratio" => "16/11"
  })

  # Canvas
  css.add_rule(".buehne canvas", {
    "display" => "block",
    "width" => "100%",
    "height" => "100%"
  })

  # Knoepfe
  css.add_rule(".knoepfe", {
    "position" => "absolute",
    "top" => "14px",
    "right" => "14px",
    "display" => "flex",
    "gap" => "8px",
    "z-index" => "2"
  })

  # Button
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

  # Button pressed
  css.add_rule("button[aria-pressed=\"true\"]", {
    "background" => "var(--ac)",
    "border-color" => "var(--ac)",
    "color" => "#fff"
  })

  # Karte
  css.add_rule(".karte", {
    "background" => "var(--panel)",
    "border" => "1px solid var(--line)",
    "border-radius" => "14px",
    "padding" => "20px"
  })

  # Karte heading 2
  css.add_rule(".karte h2", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".09em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 12px"
  })

  # Karte heading 3
  css.add_rule(".karte h3", {
    "font-size" => "23px",
    "margin" => "0 0 4px",
    "letter-spacing" => "-.02em"
  })

  # Karte sub
  css.add_rule(".karte .sub", {
    "color" => "var(--muted)",
    "margin" => "0 0 18px",
    "font-size" => "14.5px"
  })

  # Feld
  css.add_rule(".feld", {
    "border-top" => "1px solid var(--line)",
    "padding" => "12px 0 0",
    "margin" => "0 0 12px"
  })

  # Feld definition term
  css.add_rule(".feld dt", {
    "font-size" => "11px",
    "font-weight" => "700",
    "letter-spacing" => ".08em",
    "text-transform" => "uppercase",
    "color" => "var(--muted)",
    "margin" => "0 0 3px"
  })

  # Feld definition description
  css.add_rule(".feld dd", {
    "margin" => "0",
    "font-weight" => "650"
  })

  # Blaettern
  css.add_rule(".blaettern", {
    "display" => "flex",
    "gap" => "8px",
    "margin-top" => "16px"
  })

  # Blaettern button
  css.add_rule(".blaettern button", {
    "flex" => "1",
    "text-align" => "center",
    "line-height" => "1.25",
    "padding" => "11px 8px"
  })

  # Legende
  css.add_rule(".legende", {
    "display" => "flex",
    "gap" => "22px",
    "flex-wrap" => "wrap",
    "margin" => "16px 0 0",
    "font-size" => "13.5px",
    "color" => "var(--muted)"
  })

  # Legende span
  css.add_rule(".legende span", {
    "display" => "inline-flex",
    "align-items" => "center",
    "gap" => "9px"
  })

  # Strich
  css.add_rule(".strich", {
    "width" => "30px",
    "height" => "0",
    "border-top-width" => "3px",
    "border-top-style" => "solid",
    "display" => "inline-block"
  })

  # Fuss
  css.add_rule(".fuss", {
    "margin" => "14px 0 0",
    "font-size" => "13px",
    "color" => "var(--muted)",
    "max-width" => "80ch"
  })

  # Fehler
  css.add_rule(".fehler", {
    "padding" => "40px",
    "text-align" => "center",
    "color" => "var(--muted)"
  })

  # Link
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
  
  File.open(output_file, 'w') do |file|
    file.write(create_css)
  end
  
  puts "CSS file generated: #{output_file}"
end
