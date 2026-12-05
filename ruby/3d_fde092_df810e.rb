#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "18ea23484ee60e12098ad97d8164cee59a0ab8ae40cbc713185bed0198cff46b", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "ruby"}
# 3d_fde092.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_fde092.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "css"}
# 3d.html — portiert nach css
# Quelle: html, Projects@secret-vault-public:public/3d.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

# Kleiner CSS-Bausteinkasten: Regeln, Deklarationen, At-Rules und Kommentare
# werden als Knoten aufgebaut und anschliessend serialisiert.
module Css
  INDENT = '  '

  # Eine einzelne Deklaration (Eigenschaft:Wert).
  class Decl
    attr_reader :prop, :value

    def initialize(prop, value)
      @prop = prop
      @value = value
    end

    def render(depth)
      "#{INDENT * depth}#{@prop}:#{@value};"
    end
  end

  # Gemeinsame Basis aller serialisierbaren Knoten.
  class Node
    def render(_depth)
      raise NotImplementedError, "#{self.class} muss render implementieren"
    end
  end

  # Ein Kommentar im Stylesheet.
  class Comment < Node
    def initialize(text)
      @text = text
    end

    def render(depth)
      "#{INDENT * depth}/* #{@text} */"
    end
  end

  # Eine Regel: Selektor plus Deklarationsliste.
  class Rule < Node
    attr_reader :selector, :decls

    def initialize(selector, decls = [])
      @selector = selector
      @decls = decls
    end

    def decl(prop, value)
      @decls << Decl.new(prop, value)
      self
    end

    def render(depth)
      pad = INDENT * depth
      body = @decls.map { |d| d.render(depth + 1) }.join("\n")
      "#{pad}#{@selector}{\n#{body}\n#{pad}}"
    end
  end

  # Eine At-Rule (@media ...) mit geschachtelten Knoten.
  class AtRule < Node
    attr_reader :prelude, :children

    def initialize(prelude, children = [])
      @prelude = prelude
      @children = children
    end

    def add(node)
      @children << node
      self
    end

    def rule(selector)
      r = Rule.new(selector)
      yield r if block_given?
      @children << r
      r
    end

    def render(depth)
      pad = INDENT * depth
      body = @children.map { |c| c.render(depth + 1) }.join("\n")
      "#{pad}#{@prelude}{\n#{body}\n#{pad}}"
    end
  end

  # Das gesamte Stylesheet: geordnete Liste von Knoten.
  class Sheet
    def initialize
      @nodes = []
    end

    def add(node)
      @nodes << node
      self
    end

    def comment(text)
      add(Comment.new(text))
    end

    def rule(selector)
      r = Rule.new(selector)
      yield r if block_given?
      add(r)
      r
    end

    def at(prelude)
      a = AtRule.new(prelude)
      yield a if block_given?
      add(a)
      a
    end

    def to_css
      "#{@nodes.map { |n| n.render(0) }.join("\n\n")}\n"
    end
  end
end

# Baut das Stylesheet fuer 3d.html auf.
def build_sheet
  sheet = Css::Sheet.new

  sheet.comment('abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "css"}')
  sheet.comment('3d.html — portiert nach css')
  sheet.comment('Quelle: html, Projects@secret-vault-public:public/3d.html')
  sheet.comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py')

  # Farbvariablen fuer den hellen Modus.
  sheet.rule(':root') do |r|
    r.decl('--bg', '#fbfaf7')
    r.decl('--panel', '#fff')
    r.decl('--line', '#e6e3dc')
    r.decl('--text', '#16191d')
    r.decl('--muted', '#5f6773')
    r.decl('--ac', '#5b5bd6')
    r.decl('--buehne', '#0e1420')
    r.decl('--buehne-line', '#1d2739')
    r.decl('color-scheme', 'light')
  end

  # Farbvariablen fuer den dunklen Modus.
  sheet.at('@media (prefers-color-scheme: dark)') do |m|
    m.rule(':root') do |r|
      r.decl('--bg', '#0f1115')
      r.decl('--panel', '#171a21')
      r.decl('--line', '#262b36')
      r.decl('--text', '#f2f4f8')
      r.decl('--muted', '#9aa3b2')
      r.decl('color-scheme', 'dark')
    end
  end

  sheet.rule('*') do |r|
    r.decl('box-sizing', 'border-box')
  end

  sheet.rule('body') do |r|
    r.decl('margin', '0')
    r.decl('background', 'var(--bg)')
    r.decl('color', 'var(--text)')
    r.decl('font', '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif')
  end

  sheet.rule('.wrap') do |r|
    r.decl('max-width', '1240px')
    r.decl('margin', '0 auto')
    r.decl('padding', '34px 22px 60px')
  end

  sheet.rule('.technik') do |r|
    r.decl('font-size', '12px')
    r.decl('font-weight', '700')
    r.decl('letter-spacing', '.1em')
    r.decl('text-transform', 'uppercase')
    r.decl('color', 'var(--ac)')
    r.decl('margin', '0 0 10px')
  end

  sheet.rule('h1') do |r|
    r.decl('font-size', 'clamp(30px,5vw,52px)')
    r.decl('line-height', '1.05')
    r.decl('margin', '0 0 14px')
    r.decl('letter-spacing', '-.03em')
  end

  sheet.rule('.lede') do |r|
    r.decl('font-size', '16.5px')
    r.decl('color', 'var(--muted)')
    r.decl('max-width', '62ch')
    r.decl('margin', '0 0 26px')
  end

  sheet.rule('.raster') do |r|
    r.decl('display', 'grid')
    r.decl('grid-template-columns', 'minmax(0,1fr) 288px')
    r.decl('gap', '18px')
    r.decl('align-items', 'start')
  end

  # Einspaltig auf schmalen Anzeigen.
  sheet.at('@media (max-width:880px)') do |m|
    m.rule('.raster') do |r|
      r.decl('grid-template-columns', '1fr')
    end
  end

  sheet.rule('.buehne') do |r|
    r.decl('position', 'relative')
    r.decl('background', 'var(--buehne)')
    r.decl('border-radius', '14px')
    r.decl('overflow', 'hidden')
    r.decl('min-height', '520px')
    r.decl('aspect-ratio', '16/11')
  end

  sheet.rule('.buehne canvas') do |r|
    r.decl('display', 'block')
    r.decl('width', '100%')
    r.decl('height', '100%')
  end

  sheet.rule('.knoepfe') do |r|
    r.decl('position', 'absolute')
    r.decl('top', '14px')
    r.decl('right', '14px')
    r.decl('display', 'flex')
    r.decl('gap', '8px')
    r.decl('z-index', '2')
  end

  sheet.rule('button') do |r|
    r.decl('font', 'inherit')
    r.decl('font-size', '14px')
    r.decl('font-weight', '650')
    r.decl('padding', '9px 14px')
    r.decl('border-radius', '9px')
    r.decl('border', '1px solid var(--line)')
    r.decl('background', 'var(--panel)')
    r.decl('color', 'var(--text)')
    r.decl('cursor', 'pointer')
  end

  sheet.rule('button:hover') do |r|
    r.decl('border-color', 'var(--ac)')
  end

  sheet.rule('button[aria-pressed="true"]') do |r|
    r.decl('background', 'var(--ac)')
    r.decl('border-color', 'var(--ac)')
    r.decl('color', '#fff')
  end

  sheet.rule('.karte') do |r|
    r.decl('background', 'var(--panel)')
    r.decl('border', '1px solid var(--line)')
    r.decl('border-radius', '14px')
    r.decl('padding', '20px')
  end

  sheet.rule('.karte h2') do |r|
    r.decl('font-size', '11px')
    r.decl('font-weight', '700')
    r.decl('letter-spacing', '.09em')
    r.decl('text-transform', 'uppercase')
    r.decl('color', 'var(--muted)')
    r.decl('margin', '0 0 12px')
  end

  sheet.rule('.karte h3') do |r|
    r.decl('font-size', '23px')
    r.decl('margin', '0 0 4px')
    r.decl('letter-spacing', '-.02em')
  end

  sheet.rule('.karte .sub') do |r|
    r.decl('color', 'var(--muted)')
    r.decl('margin', '0 0 18px')
    r.decl('font-size', '14.5px')
  end

  sheet.rule('.feld') do |r|
    r.decl('border-top', '1px solid var(--line)')
    r.decl('padding', '12px 0 0')
    r.decl('margin', '0 0 12px')
  end

  sheet.rule('.feld dt') do |r|
    r.decl('font-size', '11px')
    r.decl('font-weight', '700')
    r.decl('letter-spacing', '.08em')
    r.decl('text-transform', 'uppercase')
    r.decl('color', 'var(--muted)')
    r.decl('margin', '0 0 3px')
  end

  sheet.rule('.feld dd') do |r|
    r.decl('margin', '0')
    r.decl('font-weight', '650')
  end

  sheet.rule('.blaettern') do |r|
    r.decl('display', 'flex')
    r.decl('gap', '8px')
    r.decl('margin-top', '16px')
  end

  sheet.rule('.blaettern button') do |r|
    r.decl('flex', '1')
    r.decl('text-align', 'center')
    r.decl('line-height', '1.25')
    r.decl('padding', '11px 8px')
  end

  sheet.rule('.legende') do |r|
    r.decl('display', 'flex')
    r.decl('gap', '22px')
    r.decl('flex-wrap', 'wrap')
    r.decl('margin', '16px 0 0')
    r.decl('font-size', '13.5px')
    r.decl('color', 'var(--muted)')
  end

  sheet.rule('.legende span') do |r|
    r.decl('display', 'inline-flex')
    r.decl('align-items', 'center')
    r.decl('gap', '9px')
  end

  sheet.rule('.strich') do |r|
    r.decl('width', '30px')
    r.decl('height', '0')
    r.decl('border-top-width', '3px')
    r.decl('border-top-style', 'solid')
    r.decl('display', 'inline-block')
  end

  sheet.rule('.fuss') do |r|
    r.decl('margin', '14px 0 0')
    r.decl('font-size', '13px')
    r.decl('color', 'var(--muted)')
    r.decl('max-width', '80ch')
  end

  sheet.rule('.fehler') do |r|
    r.decl('padding', '40px')
    r.decl('text-align', 'center')
    r.decl('color', 'var(--muted)')
  end

  sheet.rule('a') do |r|
    r.decl('color', 'var(--ac)')
  end

  sheet
end

if __FILE__ == $PROGRAM_NAME
  if ARGV.empty?
    warn "Aufruf: #{File.basename($PROGRAM_NAME)} <ausgabedatei.css>"
    exit 1
  end

  ziel = ARGV[0]
  css = build_sheet.to_css
  File.write(ziel, css, mode: 'w:UTF-8')
  puts "CSS geschrieben: #{ziel} (#{css.bytesize} Bytes)"
end
