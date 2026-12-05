#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "2e2e9cb0fb03c52c59ed410c4d2cf3f6f335d7f8ac6cd6af25c52097591afcb0", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "ruby"}
# index.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/index.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# encoding: utf-8

# index.html — portiert nach css
# Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
# auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

# Kleiner Baustein, der ein CSS-Dokument aus Kommentaren, Regeln und
# @media-Bloecken zusammensetzt und daraus Text erzeugt.
class Stylesheet
  INDENT = "  "

  def initialize
    @nodes = []
  end

  # Kommentarblock: jede uebergebene Zeile wird zu einem /* ... */-Kommentar.
  def comment(*lines)
    @nodes << [:comment, lines.flatten]
    self
  end

  # Regel mit einem oder mehreren Selektoren und den Deklarationen.
  def rule(selectors, declarations)
    @nodes << [:rule, Array(selectors), declarations.to_a]
    self
  end

  # @media-Block; die enthaltenen Regeln werden im uebergebenen Stylesheet gesammelt.
  def media(condition)
    children = Stylesheet.new
    yield children
    @nodes << [:media, condition, children]
    self
  end

  def render(indent = 0)
    pad = INDENT * indent
    blocks = @nodes.map { |node| render_node(node, indent, pad) }
    return "" if blocks.empty?

    if indent.zero?
      blocks.join("\n\n") + "\n"
    else
      blocks.join("\n#{pad}\n") + "\n"
    end
  end

  private

  def render_node(node, indent, pad)
    case node[0]
    when :comment
      node[1].map { |line| "#{pad}/* #{line} */" }.join("\n")
    when :rule
      render_rule(node[1], node[2], pad)
    when :media
      inner = node[2].render(indent + 1)
      "#{pad}@media #{node[1]} {\n#{inner}#{pad}}"
    else
      raise ArgumentError, "unbekannter Knoten: #{node[0].inspect}"
    end
  end

  def render_rule(selectors, declarations, pad)
    selector_text = selectors.join(",\n#{pad}")
    body = declarations.map { |prop, value| "#{pad}#{INDENT}#{prop}: #{value};\n" }.join
    "#{pad}#{selector_text} {\n#{body}#{pad}}"
  end
end

sheet = Stylesheet.new

sheet.comment(
  'abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"}',
  'index.html — portiert nach css',
  'Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html',
  'auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html',
  'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'
)

# Allgemeine Stilrichtlinien
sheet.comment('Allgemeine Stilrichtlinien')
sheet.rule('body', {
  'font-family' => 'Arial, sans-serif',
  'margin' => '0',
  'padding' => '0',
  'background-color' => '#f8f8f8',
  'color' => '#333'
})

# Header-Bereich
sheet.comment('Header-Bereich')
sheet.rule('.header-wrapper', {
  'background-color' => '#333',
  'color' => 'white',
  'padding' => '10px 20px',
  'box-shadow' => '0 2px 4px rgba(0,0,0,0.1)'
})
sheet.rule('.header', {
  'display' => 'flex',
  'justify-content' => 'space-between',
  'align-items' => 'center',
  'max-width' => '1200px',
  'margin' => '0 auto'
})
sheet.rule('.headertitle a', {
  'color' => 'white',
  'text-decoration' => 'none',
  'font-size' => '1.5em',
  'font-weight' => 'bold'
})
sheet.rule('.rel a', {
  'color' => 'white',
  'text-decoration' => 'none',
  'padding' => '5px 10px',
  'border' => '1px solid #555',
  'border-radius' => '3px',
  'transition' => 'background-color 0.3s'
})
sheet.rule('.rel a:hover', {
  'background-color' => '#555'
})

# Hauptinhalt
sheet.comment('Hauptinhalt')
sheet.rule('.content-wrapper', {
  'max-width' => '1200px',
  'margin' => '20px auto',
  'padding' => '0 20px',
  'display' => 'flex',
  'gap' => '20px'
})

# Sidebar
sheet.comment('Sidebar')
sheet.rule('.sidebar', {
  'width' => '250px',
  'background-color' => '#fff',
  'padding' => '15px',
  'border-radius' => '5px',
  'box-shadow' => '0 1px 3px rgba(0,0,0,0.1)',
  'height' => 'fit-content'
})
sheet.rule('.sidebar h3', {
  'margin-top' => '0',
  'color' => '#333',
  'border-bottom' => '1px solid #eee',
  'padding-bottom' => '5px'
})
sheet.rule('.sidebar ul', {
  'list-style-type' => 'none',
  'padding-left' => '0'
})
sheet.rule('.sidebar li', {
  'margin' => '5px 0'
})
sheet.rule('.sidebar a', {
  'text-decoration' => 'none',
  'color' => '#0066cc'
})
sheet.rule('.sidebar a:hover', {
  'text-decoration' => 'underline'
})
sheet.rule('.sidebar .caption', {
  'font-weight' => 'bold',
  'margin-top' => '20px'
})

# Dokumentenbereich
sheet.comment('Dokumentenbereich')
sheet.rule('.document', {
  'flex' => '1',
  'background-color' => '#fff',
  'padding' => '20px',
  'border-radius' => '5px',
  'box-shadow' => '0 1px 3px rgba(0,0,0,0.1)'
})
sheet.rule('.document h1, .document h2, .document h3', {
  'color' => '#333'
})
sheet.rule('.document p', {
  'line-height' => '1.6'
})
sheet.rule('.document ul', {
  'line-height' => '1.6'
})
sheet.rule('.document a', {
  'color' => '#0066cc',
  'text-decoration' => 'none'
})
sheet.rule('.document a:hover', {
  'text-decoration' => 'underline'
})
sheet.rule('.document .headerlink', {
  'visibility' => 'hidden',
  'font-size' => '0.8em',
  'margin-left' => '5px'
})
sheet.rule([
  '.document h1:hover .headerlink',
  '.document h2:hover .headerlink',
  '.document h3:hover .headerlink'
], {
  'visibility' => 'visible'
})

# Suchbereich in der Sidebar
sheet.comment('Suchbereich in der Sidebar')
sheet.rule('.sidebar .search', {
  'margin-top' => '20px'
})
sheet.rule('.sidebar .search input[type="text"]', {
  'width' => '100%',
  'padding' => '8px',
  'margin-top' => '5px',
  'box-sizing' => 'border-box',
  'border' => '1px solid #ccc',
  'border-radius' => '3px'
})
sheet.rule('.sidebar .search input[type="submit"]', {
  'width' => '100%',
  'padding' => '8px',
  'margin-top' => '10px',
  'background-color' => '#0066cc',
  'color' => 'white',
  'border' => 'none',
  'border-radius' => '3px',
  'cursor' => 'pointer'
})
sheet.rule('.sidebar .search input[type="submit"]:hover', {
  'background-color' => '#0052a3'
})

# Footer-Bereich
sheet.comment('Footer-Bereich')
sheet.rule('.footer-wrapper', {
  'background-color' => '#333',
  'color' => 'white',
  'padding' => '20px 0',
  'margin-top' => '40px'
})
sheet.rule('.footer', {
  'max-width' => '1200px',
  'margin' => '0 auto',
  'padding' => '0 20px',
  'display' => 'flex',
  'justify-content' => 'space-between',
  'align-items' => 'center'
})
sheet.rule('.footer a', {
  'color' => 'white',
  'text-decoration' => 'none'
})
sheet.rule('.footer a:hover', {
  'text-decoration' => 'underline'
})

# Responsive Design
sheet.comment('Responsive Design')
sheet.media('(max-width: 768px)') do |m|
  m.rule('.content-wrapper', {
    'flex-direction' => 'column'
  })
  m.rule('.sidebar', {
    'width' => '100%'
  })
  m.rule('.header', {
    'flex-direction' => 'column',
    'text-align' => 'center'
  })
  m.rule('.rel', {
    'margin-top' => '10px'
  })
end

ziel = ARGV[0] || 'index.css'
File.write(ziel, sheet.render)
