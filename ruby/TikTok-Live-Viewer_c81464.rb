#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "bda0e72fb904bd53a46e1ba3a90ac09e174edf93ab2a6c200a3df8f67d1f2dfd", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "ruby"}
# TikTok-Live-Viewer.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
# Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

# encoding: UTF-8
#
# TikTok-Live-Viewer.css — struktureller Generator
# Quelle: TikTok-Live-Viewer.css (css)
#
# Aufruf: ruby TikTok-Live-Viewer.rb [ziel.css]

# Setzt aus Knoten (Kommentar / Regel / Block) einen CSS-Text zusammen.
class Stylesheet
  def initialize(nodes)
    @nodes = nodes
  end

  def to_css
    render_nodes(@nodes, 0, true) + "\n"
  end

  private

  # blank_line: trennt Geschwister durch eine Leerzeile (nur auf oberster Ebene).
  def render_nodes(nodes, indent, blank_line)
    nodes.map { |node| render_node(node, indent) }.join(blank_line ? "\n\n" : "\n")
  end

  def render_node(node, indent)
    pad = ' ' * indent
    case node[:type]
    when :comment
      node[:lines].map { |line| "#{pad}/* #{line} */" }.join("\n")
    when :rule
      body = node[:decls].map { |prop, value| "#{' ' * (indent + 2)}#{prop}: #{value};" }.join("\n")
      "#{pad}#{node[:selector]} {\n#{body}\n#{pad}}"
    when :block
      inner = render_nodes(node[:children], indent + 2, false)
      "#{pad}#{node[:header]} {\n#{inner}\n#{pad}}"
    else
      raise ArgumentError, "unbekannter Knoten: #{node[:type].inspect}"
    end
  end
end

def comment(*lines)
  { type: :comment, lines: lines }
end

def rule(selector, decls)
  { type: :rule, selector: selector, decls: decls }
end

def block(header, children)
  { type: :block, header: header, children: children }
end

nodes = []

nodes << comment(
  'abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}',
  'TikTok-Live-Viewer.html — portiert nach css',
  'Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html',
  'Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py'
)

nodes << rule(':root', {
  '--bg'          => '#0f1115',
  '--card'        => '#171a21',
  '--line'        => '#262b36',
  '--text'        => '#f2f4f8',
  '--muted'       => '#9aa3b2',
  '--tt'          => '#fe2c55',
  '--ok'          => '#22c55e',
  '--warn'        => '#f59e0b',
  'color-scheme'  => 'dark'
})

nodes << block('@media (prefers-color-scheme: light)', [
  rule(':root', {
    '--bg'    => '#f6f7f9',
    '--card'  => '#fff',
    '--line'  => '#e3e6ea',
    '--text'  => '#16191d',
    '--muted' => '#6b7280'
  })
])

nodes << rule('*', {
  'box-sizing' => 'border-box'
})

nodes << rule('body', {
  'margin'     => '0',
  'background' => 'var(--bg)',
  'color'      => 'var(--text)',
  'font'       => '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'
})

nodes << rule('.wrap', {
  'max-width' => '1180px',
  'margin'    => '0 auto',
  'padding'   => '16px'
})

nodes << rule('header', {
  'display'       => 'flex',
  'gap'           => '12px',
  'align-items'   => 'center',
  'flex-wrap'     => 'wrap',
  'margin-bottom' => '12px'
})

nodes << rule('h1', {
  'font-size'   => '17px',
  'margin'      => '0',
  'font-weight' => '650'
})

nodes << rule('.badge', {
  'display'      => 'inline-flex',
  'align-items'  => 'center',
  'gap'          => '6px',
  'font-size'    => '11.5px',
  'font-weight'  => '700',
  'padding'      => '3px 10px',
  'border-radius' => '99px',
  'background'   => '#2a2f3a',
  'color'        => 'var(--muted)'
})

nodes << rule('.badge.live', {
  'background' => 'var(--tt)',
  'color'      => '#fff'
})

nodes << rule('.badge .dot', {
  'width'        => '6px',
  'height'       => '6px',
  'border-radius' => '50%',
  'background'   => 'currentColor'
})

nodes << rule('.badge.live .dot', {
  'animation' => 'pulse 1.6s infinite'
})

nodes << block('@keyframes pulse', [
  rule('0%, 100%', { 'opacity' => '1' }),
  rule('50%',      { 'opacity' => '.25' })
])

nodes << rule('input, select, button', {
  'font'         => 'inherit',
  'border-radius' => '8px',
  'border'       => '1px solid var(--line)',
  'background'   => 'var(--card)',
  'color'        => 'var(--text)',
  'padding'      => '9px 12px'
})

nodes << rule('input', {
  'min-width' => '220px'
})

nodes << rule('button', {
  'cursor'      => 'pointer',
  'font-weight' => '600'
})

nodes << rule('button.primary', {
  'background'  => 'var(--tt)',
  'border-color' => 'var(--tt)',
  'color'       => '#fff'
})

nodes << rule('.row', {
  'display'       => 'flex',
  'gap'           => '8px',
  'flex-wrap'     => 'wrap',
  'align-items'   => 'center',
  'margin-bottom' => '10px'
})

nodes << rule('.grid', {
  'display'               => 'grid',
  'grid-template-columns' => 'minmax(0, 2fr) minmax(280px, 1fr)',
  'gap'                   => '14px'
})

nodes << block('@media (max-width: 900px)', [
  rule('.grid', { 'grid-template-columns' => '1fr' })
])

nodes << rule('.card', {
  'background'   => 'var(--card)',
  'border'       => '1px solid var(--line)',
  'border-radius' => '12px',
  'padding'      => '14px'
})

nodes << rule('.player', {
  'position'      => 'relative',
  'width'         => '100%',
  'aspect-ratio'  => '9/16',
  'max-height'    => '80vh',
  'background'    => '#000',
  'border-radius' => '12px',
  'overflow'      => 'hidden',
  'border'        => '1px solid var(--line)'
})

nodes << rule('.player iframe', {
  'position' => 'absolute',
  'inset'    => '0',
  'width'    => '100%',
  'height'   => '100%',
  'border'   => '0'
})

nodes << rule('.ph', {
  'position'        => 'absolute',
  'inset'           => '0',
  'display'         => 'flex',
  'flex-direction'  => 'column',
  'gap'             => '10px',
  'align-items'     => 'center',
  'justify-content' => 'center',
  'color'           => 'var(--muted)',
  'text-align'      => 'center',
  'padding'         => '26px'
})

nodes << rule('h2', {
  'font-size'      => '11.5px',
  'text-transform' => 'uppercase',
  'letter-spacing' => '.05em',
  'color'          => 'var(--muted)',
  'margin'         => '0 0 8px',
  'font-weight'    => '650'
})

nodes << rule('.meta', {
  'color'     => 'var(--muted)',
  'font-size' => '13px'
})

nodes << rule('.strong', {
  'color'      => 'var(--text)',
  'font-weight' => '600'
})

nodes << rule('.stream', {
  'display'       => 'flex',
  'gap'           => '10px',
  'padding'       => '6px 0',
  'border-bottom' => '1px solid var(--line)',
  'font-size'     => '13px'
})

nodes << rule('.stream:last-child', {
  'border-bottom' => '0'
})

nodes << rule('.stream .when', {
  'color'                => 'var(--muted)',
  'white-space'          => 'nowrap',
  'font-variant-numeric' => 'tabular-nums'
})

nodes << rule('.stream .t', {
  'flex'           => '1',
  'min-width'      => '0',
  'overflow'       => 'hidden',
  'text-overflow'  => 'ellipsis',
  'white-space'    => 'nowrap'
})

nodes << rule('.stream.now', {
  'color'      => 'var(--tt)',
  'font-weight' => '650'
})

nodes << rule('.hint', {
  'font-size'   => '12.5px',
  'color'       => 'var(--muted)',
  'line-height' => '1.45',
  'margin-top'  => '10px'
})

nodes << rule('a', {
  'color' => 'var(--tt)'
})

nodes << rule('a:hover', {
  'text-decoration' => 'underline'
})

nodes << rule('code', {
  'background'   => 'rgba(127, 127, 127, .15)',
  'padding'      => '1px 5px',
  'border-radius' => '4px',
  'font-size'    => '12.5px',
  'font-family'  => 'ui-monospace, SFMono-Regular, Menlo, monospace'
})

ziel = ARGV[0] || 'TikTok-Live-Viewer.css'
File.write(ziel, Stylesheet.new(nodes).to_css)
