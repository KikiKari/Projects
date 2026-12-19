#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "6be8eef6a1d20df498fdb0d378b1dc2e9e2d38c6ae18b31e87f8cf49d9ec0531", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "ruby"}
# viewer.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/viewer.css
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# encoding: UTF-8
# viewer.html — portiert nach css
# Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html
# Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

# Kleiner CSS-Baukasten: Regeln werden als Baum aufgebaut und serialisiert,
# damit die Struktur des Dokuments nachvollziehbar bleibt.

module CssBuilder
  # Eine einzelne Deklaration (Eigenschaft: Wert;)
  class Decl
    attr_reader :prop, :value

    def initialize(prop, value)
      @prop = prop
      @value = value
    end

    def render(indent)
      "#{'  ' * indent}#{@prop}: #{@value};"
    end
  end

  # Ein Regelblock (Selektor { ... })
  class Rule
    attr_reader :selector, :children

    def initialize(selector, children = [])
      @selector = selector
      @children = children
    end

    def render(indent)
      pad = '  ' * indent
      inner = @children.map { |child| child.render(indent + 1) }.join("\n")
      "#{pad}#{@selector} {\n#{inner}\n#{pad}}"
    end
  end

  # Ein At-Block (@media ..., @keyframes ... { ... })
  class AtRule
    attr_reader :head, :children

    def initialize(head, children = [])
      @head = head
      @children = children
    end

    def render(indent)
      pad = '  ' * indent
      inner = @children.map { |child| child.render(indent + 1) }.join("\n")
      "#{pad}#{@head} {\n#{inner}\n#{pad}}"
    end
  end

  # Ein Kommentar im Stylesheet
  class Comment
    def initialize(text)
      @text = text
    end

    def render(indent)
      "#{'  ' * indent}/* #{@text} */"
    end
  end

  # Das gesamte Stylesheet
  class Sheet
    def initialize(items)
      @items = items
    end

    def to_s
      out = +''
      @items.each_with_index do |item, index|
        if index.positive?
          out << (@items[index - 1].is_a?(Comment) ? "\n" : "\n\n")
        end
        out << item.render(0)
      end
      out << "\n"
      out
    end
  end
end

# Kurzschreibweisen fuer den Aufbau
def d(prop, value)
  CssBuilder::Decl.new(prop, value)
end

def r(selector, *children)
  CssBuilder::Rule.new(selector, children)
end

def at(head, *children)
  CssBuilder::AtRule.new(head, children)
end

def c(text)
  CssBuilder::Comment.new(text)
end

# --- Aufbau des Dokuments ---------------------------------------------------

items = []

items << c('abstraction-provenance: {"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"}')
items << c('viewer.html — portiert nach css')
items << c('Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html')
items << c('Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py')

# Farbvariablen (dunkles Schema)
items << r(':root',
           d('--bg', '#0f1115'),
           d('--card', '#171a21'),
           d('--line', '#262b36'),
           d('--text', '#f2f4f8'),
           d('--muted', '#9aa3b2'),
           d('--tt', '#fe2c55'),
           d('--ok', '#22c55e'),
           d('--warn', '#f59e0b'),
           d('color-scheme', 'dark'))

# Helles Schema
items << at('@media (prefers-color-scheme: light)',
            r(':root',
              d('--bg', '#f6f7f9'),
              d('--card', '#fff'),
              d('--line', '#e3e6ea'),
              d('--text', '#16191d'),
              d('--muted', '#6b7280')))

items << r('*',
           d('box-sizing', 'border-box'))

items << r('body',
           d('margin', '0'),
           d('background', 'var(--bg)'),
           d('color', 'var(--text)'),
           d('font', '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'))

items << r('.wrap',
           d('max-width', '1180px'),
           d('margin', '0 auto'),
           d('padding', '16px'))

items << r('header',
           d('display', 'flex'),
           d('gap', '12px'),
           d('align-items', 'center'),
           d('flex-wrap', 'wrap'),
           d('margin-bottom', '12px'))

items << r('h1',
           d('font-size', '17px'),
           d('margin', '0'),
           d('font-weight', '650'))

items << r('.badge',
           d('display', 'inline-flex'),
           d('align-items', 'center'),
           d('gap', '6px'),
           d('font-size', '11.5px'),
           d('font-weight', '700'),
           d('padding', '3px 10px'),
           d('border-radius', '99px'),
           d('background', '#2a2f3a'),
           d('color', 'var(--muted)'))

items << r('.badge.live',
           d('background', 'var(--tt)'),
           d('color', '#fff'))

items << r('.badge .dot',
           d('width', '6px'),
           d('height', '6px'),
           d('border-radius', '50%'),
           d('background', 'currentColor'))

items << r('.badge.live .dot',
           d('animation', 'pulse 1.6s infinite'))

items << at('@keyframes pulse',
            r('0%, 100%',
              d('opacity', '1')),
            r('50%',
              d('opacity', '.25')))

items << r('input, select, button',
           d('font', 'inherit'),
           d('border-radius', '8px'),
           d('border', '1px solid var(--line)'),
           d('background', 'var(--card)'),
           d('color', 'var(--text)'),
           d('padding', '9px 12px'))

items << r('input',
           d('min-width', '220px'))

items << r('button',
           d('cursor', 'pointer'),
           d('font-weight', '600'))

items << r('button.primary',
           d('background', 'var(--tt)'),
           d('border-color', 'var(--tt)'),
           d('color', '#fff'))

items << r('.row',
           d('display', 'flex'),
           d('gap', '8px'),
           d('flex-wrap', 'wrap'),
           d('align-items', 'center'),
           d('margin-bottom', '10px'))

items << r('.grid',
           d('display', 'grid'),
           d('grid-template-columns', 'minmax(0, 2fr) minmax(280px, 1fr)'),
           d('gap', '14px'))

items << at('@media (max-width: 900px)',
            r('.grid',
              d('grid-template-columns', '1fr')))

items << r('.card',
           d('background', 'var(--card)'),
           d('border', '1px solid var(--line)'),
           d('border-radius', '12px'),
           d('padding', '14px'))

items << r('.player',
           d('position', 'relative'),
           d('width', '100%'),
           d('aspect-ratio', '9/16'),
           d('max-height', '80vh'),
           d('background', '#000'),
           d('border-radius', '12px'),
           d('overflow', 'hidden'),
           d('border', '1px solid var(--line)'))

items << r('.player iframe',
           d('position', 'absolute'),
           d('inset', '0'),
           d('width', '100%'),
           d('height', '100%'),
           d('border', '0'))

items << r('.ph',
           d('position', 'absolute'),
           d('inset', '0'),
           d('display', 'flex'),
           d('flex-direction', 'column'),
           d('gap', '10px'),
           d('align-items', 'center'),
           d('justify-content', 'center'),
           d('color', 'var(--muted)'),
           d('text-align', 'center'),
           d('padding', '26px'))

items << r('h2',
           d('font-size', '11.5px'),
           d('text-transform', 'uppercase'),
           d('letter-spacing', '.05em'),
           d('color', 'var(--muted)'),
           d('margin', '0 0 8px'),
           d('font-weight', '650'))

items << r('.meta',
           d('color', 'var(--muted)'),
           d('font-size', '13px'))

items << r('.strong',
           d('color', 'var(--text)'),
           d('font-weight', '600'))

items << r('.stream',
           d('display', 'flex'),
           d('gap', '10px'),
           d('padding', '6px 0'),
           d('border-bottom', '1px solid var(--line)'),
           d('font-size', '13px'))

items << r('.stream:last-child',
           d('border-bottom', '0'))

items << r('.stream .when',
           d('color', 'var(--muted)'),
           d('white-space', 'nowrap'),
           d('font-variant-numeric', 'tabular-nums'))

items << r('.stream .t',
           d('flex', '1'),
           d('min-width', '0'),
           d('overflow', 'hidden'),
           d('text-overflow', 'ellipsis'),
           d('white-space', 'nowrap'))

items << r('.stream.now',
           d('color', 'var(--tt)'),
           d('font-weight', '650'))

items << r('.hint',
           d('font-size', '12.5px'),
           d('color', 'var(--muted)'),
           d('line-height', '1.45'),
           d('margin-top', '10px'))

items << r('a',
           d('color', 'var(--tt)'))

items << r('a:hover',
           d('text-decoration', 'underline'))

items << r('code',
           d('background', 'rgba(127, 127, 127, .15)'),
           d('padding', '1px 5px'),
           d('border-radius', '4px'),
           d('font-size', '12.5px'),
           d('font-family', 'ui-monospace, SFMono-Regular, Menlo, monospace'))

# --- Ausgabe ----------------------------------------------------------------

sheet = CssBuilder::Sheet.new(items)
ziel = ARGV[0] || 'viewer.css'
File.write(ziel, sheet.to_s)
