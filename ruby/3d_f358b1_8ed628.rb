#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "09ae62f2345ea37d9fc622a338f03fb8ef38e9881e78892be72538fa8d8f4765", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "ruby"}
# 3d_f358b1.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_f358b1.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"}
# 3d.html — portiert nach css
# Quelle: html, Projects@Telegram-Monitor:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

# Kleiner CSS-Bausteinkasten: Regeln, At-Regeln und Deklarationen werden als
# Objekte aufgebaut und anschliessend serialisiert.

module CssBuilder
  # Traegt Deklarationen und verschachtelte Knoten einer Ebene.
  class Block
    def initialize
      @declarations = []
      @children = []
    end

    def decl(property, value)
      @declarations << [property, value]
      self
    end

    def rule(selector, &block)
      node = Rule.new(selector)
      block&.call(node)
      @children << node
      node
    end

    def at(header, &block)
      node = AtRule.new(header)
      block&.call(node)
      @children << node
      node
    end

    def render(indent)
      pad = "  " * indent
      out = +""
      @declarations.each { |property, value| out << "#{pad}#{property}:#{value};\n" }
      @children.each { |child| out << child.render(indent) }
      out
    end
  end

  # Eine gewoehnliche Regel mit Selektor.
  class Rule
    def initialize(selector)
      @selector = selector
      @body = Block.new
    end

    def decl(property, value)
      @body.decl(property, value)
      self
    end

    def rule(selector, &block)
      @body.rule(selector, &block)
    end

    def at(header, &block)
      @body.at(header, &block)
    end

    def render(indent)
      pad = "  " * indent
      "#{pad}#{@selector}{\n#{@body.render(indent + 1)}#{pad}}\n"
    end
  end

  # Eine At-Regel (@media, @supports, ...) mit eigenem Block.
  class AtRule
    def initialize(header)
      @header = header
      @body = Block.new
    end

    def decl(property, value)
      @body.decl(property, value)
      self
    end

    def rule(selector, &block)
      @body.rule(selector, &block)
    end

    def at(header, &block)
      @body.at(header, &block)
    end

    def render(indent)
      pad = "  " * indent
      "#{pad}#{@header}{\n#{@body.render(indent + 1)}#{pad}}\n"
    end
  end

  # Wurzel des Stylesheets.
  class Sheet
    def initialize
      @root = Block.new
    end

    def rule(selector, &block)
      @root.rule(selector, &block)
    end

    def at(header, &block)
      @root.at(header, &block)
    end

    def to_css
      @root.render(0)
    end
  end
end

sheet = CssBuilder::Sheet.new

# :root — Farbvariablen fuer den hellen Modus
sheet.rule(":root") do |r|
  r.decl("--bg", "#fbfaf7")
  r.decl("--panel", "#fff")
  r.decl("--line", "#e6e3dc")
  r.decl("--text", "#16191d")
  r.decl("--muted", "#5f6773")
  r.decl("--ac", "#2481cc")
  r.decl("--buehne", "#0e1420")
  r.decl("--buehne-line", "#1d2739")
  r.decl("color-scheme", "light")
end

# Dunkler Modus ueber die Systemeinstellung
sheet.at("@media (prefers-color-scheme: dark)") do |m|
  m.rule(":root") do |r|
    r.decl("--bg", "#0f1115")
    r.decl("--panel", "#171a21")
    r.decl("--line", "#262b36")
    r.decl("--text", "#f2f4f8")
    r.decl("--muted", "#9aa3b2")
    r.decl("color-scheme", "dark")
  end
end

sheet.rule("*") do |r|
  r.decl("box-sizing", "border-box")
end

sheet.rule("body") do |r|
  r.decl("margin", "0")
  r.decl("background", "var(--bg)")
  r.decl("color", "var(--text)")
  r.decl("font", '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif')
end

sheet.rule(".wrap") do |r|
  r.decl("max-width", "1240px")
  r.decl("margin", "0 auto")
  r.decl("padding", "34px 22px 60px")
end

sheet.rule(".technik") do |r|
  r.decl("font-size", "12px")
  r.decl("font-weight", "700")
  r.decl("letter-spacing", ".1em")
  r.decl("text-transform", "uppercase")
  r.decl("color", "var(--ac)")
  r.decl("margin", "0 0 10px")
end

sheet.rule("h1") do |r|
  r.decl("font-size", "clamp(30px,5vw,52px)")
  r.decl("line-height", "1.05")
  r.decl("margin", "0 0 14px")
  r.decl("letter-spacing", "-.03em")
end

sheet.rule(".lede") do |r|
  r.decl("font-size", "16.5px")
  r.decl("color", "var(--muted)")
  r.decl("max-width", "62ch")
  r.decl("margin", "0 0 26px")
end

sheet.rule(".raster") do |r|
  r.decl("display", "grid")
  r.decl("grid-template-columns", "minmax(0,1fr) 288px")
  r.decl("gap", "18px")
  r.decl("align-items", "start")
end

# Einspaltig auf schmalen Anzeigen
sheet.at("@media (max-width:880px)") do |m|
  m.rule(".raster") do |r|
    r.decl("grid-template-columns", "1fr")
  end
end

sheet.rule(".buehne") do |r|
  r.decl("position", "relative")
  r.decl("background", "var(--buehne)")
  r.decl("border-radius", "14px")
  r.decl("overflow", "hidden")
  r.decl("min-height", "520px")
  r.decl("aspect-ratio", "16/11")
end

sheet.rule(".buehne canvas") do |r|
  r.decl("display", "block")
  r.decl("width", "100%")
  r.decl("height", "100%")
end

sheet.rule(".knoepfe") do |r|
  r.decl("position", "absolute")
  r.decl("top", "14px")
  r.decl("right", "14px")
  r.decl("display", "flex")
  r.decl("gap", "8px")
  r.decl("z-index", "2")
end

sheet.rule("button") do |r|
  r.decl("font", "inherit")
  r.decl("font-size", "14px")
  r.decl("font-weight", "650")
  r.decl("padding", "9px 14px")
  r.decl("border-radius", "9px")
  r.decl("border", "1px solid var(--line)")
  r.decl("background", "var(--panel)")
  r.decl("color", "var(--text)")
  r.decl("cursor", "pointer")
end

sheet.rule("button:hover") do |r|
  r.decl("border-color", "var(--ac)")
end

sheet.rule('button[aria-pressed="true"]') do |r|
  r.decl("background", "var(--ac)")
  r.decl("border-color", "var(--ac)")
  r.decl("color", "#fff")
end

sheet.rule(".karte") do |r|
  r.decl("background", "var(--panel)")
  r.decl("border", "1px solid var(--line)")
  r.decl("border-radius", "14px")
  r.decl("padding", "20px")
end

sheet.rule(".karte h2") do |r|
  r.decl("font-size", "11px")
  r.decl("font-weight", "700")
  r.decl("letter-spacing", ".09em")
  r.decl("text-transform", "uppercase")
  r.decl("color", "var(--muted)")
  r.decl("margin", "0 0 12px")
end

sheet.rule(".karte h3") do |r|
  r.decl("font-size", "23px")
  r.decl("margin", "0 0 4px")
  r.decl("letter-spacing", "-.02em")
end

sheet.rule(".karte .sub") do |r|
  r.decl("color", "var(--muted)")
  r.decl("margin", "0 0 18px")
  r.decl("font-size", "14.5px")
end

sheet.rule(".feld") do |r|
  r.decl("border-top", "1px solid var(--line)")
  r.decl("padding", "12px 0 0")
  r.decl("margin", "0 0 12px")
end

sheet.rule(".feld dt") do |r|
  r.decl("font-size", "11px")
  r.decl("font-weight", "700")
  r.decl("letter-spacing", ".08em")
  r.decl("text-transform", "uppercase")
  r.decl("color", "var(--muted)")
  r.decl("margin", "0 0 3px")
end

sheet.rule(".feld dd") do |r|
  r.decl("margin", "0")
  r.decl("font-weight", "650")
end

sheet.rule(".blaettern") do |r|
  r.decl("display", "flex")
  r.decl("gap", "8px")
  r.decl("margin-top", "16px")
end

sheet.rule(".blaettern button") do |r|
  r.decl("flex", "1")
  r.decl("text-align", "center")
  r.decl("line-height", "1.25")
  r.decl("padding", "11px 8px")
end

sheet.rule(".legende") do |r|
  r.decl("display", "flex")
  r.decl("gap", "22px")
  r.decl("flex-wrap", "wrap")
  r.decl("margin", "16px 0 0")
  r.decl("font-size", "13.5px")
  r.decl("color", "var(--muted)")
end

sheet.rule(".legende span") do |r|
  r.decl("display", "inline-flex")
  r.decl("align-items", "center")
  r.decl("gap", "9px")
end

sheet.rule(".strich") do |r|
  r.decl("width", "30px")
  r.decl("height", "0")
  r.decl("border-top-width", "3px")
  r.decl("border-top-style", "solid")
  r.decl("display", "inline-block")
end

sheet.rule(".fuss") do |r|
  r.decl("margin", "14px 0 0")
  r.decl("font-size", "13px")
  r.decl("color", "var(--muted)")
  r.decl("max-width", "80ch")
end

sheet.rule(".fehler") do |r|
  r.decl("padding", "40px")
  r.decl("text-align", "center")
  r.decl("color", "var(--muted)")
end

sheet.rule("a") do |r|
  r.decl("color", "var(--ac)")
end

# Zielpfad kommt aus dem Aufrufparameter, sonst Standardname.
ziel = ARGV[0] || "3d_f358b1.css"

File.write(ziel, sheet.to_css)
warn "geschrieben: #{ziel}"
