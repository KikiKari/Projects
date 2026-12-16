#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "9c593b146080859f2182149f614c2fe37e882259cbffbdd7414d5c46f25541cf", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "ruby"}
# artifact_template.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/artifact_template.css
# Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# Erzeugt das Stylesheet artifact_template.css aus einer strukturierten
# Beschreibung und schreibt es in die als Argument uebergebene Datei.

class Stylesheet
  def initialize
    @blocks = []
  end

  def comment(text)
    @blocks << [:comment, text]
    self
  end

  def rule(selector, declarations)
    @blocks << [:rule, selector, declarations]
    self
  end

  def at_rule(header, inner)
    @blocks << [:at, header, inner]
    self
  end

  def to_css
    @blocks.map { |block| render(block) }.join("\n")
  end

  private

  def render(block)
    case block.first
    when :comment
      "/* #{block[1]} */"
    when :rule
      _, selector, declarations = block
      body = declarations.map { |prop, value| "  #{prop}:#{value};" }.join("\n")
      "#{selector}{\n#{body}\n}"
    when :at
      _, header, inner = block
      body = inner.map { |child| indent(render(child), 2) }.join("\n")
      "#{header}{\n#{body}\n}"
    end
  end

  def indent(text, width)
    pad = " " * width
    text.lines.map { |line| line.strip.empty? ? line : pad + line }.join
  end
end

sheet = Stylesheet.new

sheet.comment('abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"}')
sheet.comment('artifact_template.html — portiert nach css')
sheet.comment('Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html')
sheet.comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py')

sheet.rule(':root', [
  ['--bg', '#ffffff'],
  ['--soft', '#f6f7f9'],
  ['--line', '#e3e6ea'],
  ['--text', '#16191d'],
  ['--muted', '#6b7280'],
  ['--accent', '#2481cc'],
  ['--accent-soft', '#e8f2fb'],
  ['--discord', '#5865f2'],
  ['--discord-soft', '#eceefe'],
  ['--ok', '#15803d'],
  ['--ok-soft', '#e7f6ec'],
  ['--err', '#b91c1c'],
  ['--err-soft', '#fdeceb'],
  ['--warn', '#b45309'],
  ['--warn-soft', '#fdf3e3'],
  ['color-scheme', 'light']
])

sheet.rule('*', [
  ['box-sizing', 'border-box']
])

sheet.rule('body', [
  ['margin', '0'],
  ['background', 'var(--bg)'],
  ['color', 'var(--text)'],
  ['font', '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif']
])

sheet.rule('.wrap', [
  ['max-width', '940px'],
  ['margin', '0 auto'],
  ['padding', '4px 2px 40px']
])

sheet.rule('h1', [
  ['font-size', '20px'],
  ['margin', '0 0 4px']
])

sheet.rule('h2', [
  ['font-size', '14px'],
  ['margin', '26px 0 10px'],
  ['text-transform', 'uppercase'],
  ['letter-spacing', '.05em'],
  ['color', 'var(--muted)'],
  ['font-weight', '650']
])

sheet.rule('.sub', [
  ['color', 'var(--muted)'],
  ['font-size', '13px'],
  ['margin', '0 0 12px']
])

sheet.rule('.bar', [
  ['display', 'flex'],
  ['gap', '8px'],
  ['flex-wrap', 'wrap'],
  ['align-items', 'center'],
  ['margin', '12px 0 6px']
])

sheet.rule('select,input', [
  ['font', 'inherit'],
  ['border', '1px solid var(--line)'],
  ['border-radius', '8px'],
  ['padding', '7px 10px'],
  ['background', 'var(--bg)'],
  ['color', 'var(--text)']
])

sheet.rule('button', [
  ['font', 'inherit'],
  ['font-weight', '600'],
  ['border', '1px solid var(--line)'],
  ['background', 'var(--bg)'],
  ['color', 'var(--text)'],
  ['border-radius', '8px'],
  ['padding', '7px 13px'],
  ['cursor', 'pointer']
])

sheet.rule('button.primary', [
  ['background', 'var(--accent)'],
  ['border-color', 'var(--accent)'],
  ['color', '#fff']
])

sheet.rule('button:disabled', [
  ['opacity', '.55'],
  ['cursor', 'default']
])

sheet.rule('.live', [
  ['display', 'inline-flex'],
  ['align-items', 'center'],
  ['gap', '7px'],
  ['font-size', '12.5px'],
  ['color', 'var(--muted)'],
  ['font-weight', '600']
])

sheet.rule('.dot', [
  ['width', '9px'],
  ['height', '9px'],
  ['border-radius', '50%'],
  ['background', 'var(--ok)'],
  ['animation', 'pulse 1.8s infinite']
])

sheet.rule('.dot.paused', [
  ['background', 'var(--muted)'],
  ['animation', 'none']
])

sheet.rule('.dot.err', [
  ['background', 'var(--err)'],
  ['animation', 'none']
])

sheet.at_rule('@keyframes pulse', [
  [:rule, '0%,100%', [['opacity', '1']]],
  [:rule, '50%', [['opacity', '.3']]]
])

sheet.rule('.chips', [
  ['display', 'flex'],
  ['gap', '6px'],
  ['flex-wrap', 'wrap'],
  ['margin', '8px 0 4px']
])

sheet.rule('.chip', [
  ['font-size', '11.5px'],
  ['padding', '3px 9px'],
  ['border-radius', '99px'],
  ['background', 'var(--ok-soft)'],
  ['color', 'var(--ok)'],
  ['font-weight', '650']
])

sheet.rule('.chip.off', [
  ['background', 'var(--soft)'],
  ['color', 'var(--muted)']
])

sheet.rule('.chip.mode', [
  ['background', 'var(--accent-soft)'],
  ['color', 'var(--accent)']
])

sheet.rule('.chip.warn', [
  ['background', 'var(--warn-soft)'],
  ['color', 'var(--warn)']
])

sheet.rule('.card', [
  ['border', '1px solid var(--line)'],
  ['border-radius', '12px'],
  ['padding', '14px 16px'],
  ['margin-bottom', '10px']
])

sheet.rule('.head', [
  ['display', 'flex'],
  ['gap', '11px'],
  ['align-items', 'flex-start']
])

sheet.rule('.avatar', [
  ['width', '38px'],
  ['height', '38px'],
  ['border-radius', '50%'],
  ['object-fit', 'cover'],
  ['background', 'var(--soft)'],
  ['flex', 'none']
])

sheet.rule('.title', [
  ['font-weight', '650'],
  ['font-size', '15px'],
  ['display', 'flex'],
  ['gap', '7px'],
  ['align-items', 'center'],
  ['flex-wrap', 'wrap']
])

sheet.rule('.meta', [
  ['color', 'var(--muted)'],
  ['font-size', '12.5px'],
  ['margin-top', '2px']
])

sheet.rule('.desc', [
  ['font-size', '13.5px'],
  ['margin-top', '7px'],
  ['white-space', 'pre-wrap']
])

sheet.rule('.tag', [
  ['font-size', '11px'],
  ['padding', '2px 7px'],
  ['border-radius', '5px'],
  ['background', 'var(--soft)'],
  ['color', 'var(--muted)'],
  ['font-weight', '650']
])

sheet.rule('.tag.tg', [
  ['background', 'var(--accent-soft)'],
  ['color', 'var(--accent)']
])

sheet.rule('.tag.dc', [
  ['background', 'var(--discord-soft)'],
  ['color', 'var(--discord)']
])

sheet.rule('.tag.ok', [
  ['background', 'var(--ok-soft)'],
  ['color', 'var(--ok)']
])

sheet.rule('.tag.no', [
  ['background', 'var(--err-soft)'],
  ['color', 'var(--err)']
])

sheet.rule('.score', [
  ['font-variant-numeric', 'tabular-nums'],
  ['font-size', '11.5px'],
  ['color', 'var(--muted)'],
  ['border', '1px solid var(--line)'],
  ['border-radius', '5px'],
  ['padding', '1px 6px']
])

sheet.rule('.stream', [
  ['max-height', '430px'],
  ['overflow', 'auto'],
  ['border', '1px solid var(--line)'],
  ['border-radius', '10px'],
  ['padding', '4px 12px'],
  ['margin-top', '11px'],
  ['background', 'var(--soft)']
])

sheet.rule('.post', [
  ['border-left', '3px solid var(--accent-soft)'],
  ['padding', '6px 0 6px 11px'],
  ['margin', '9px 0'],
  ['background', 'var(--bg)'],
  ['border-radius', '0 6px 6px 0'],
  ['padding-right', '8px']
])

sheet.rule('.post.fresh', [
  ['border-left-color', 'var(--ok)'],
  ['background', '#f3fbf5']
])

sheet.rule('.when', [
  ['color', 'var(--muted)'],
  ['font-size', '12px']
])

sheet.rule('.txt', [
  ['font-size', '13.5px'],
  ['white-space', 'pre-wrap'],
  ['margin-top', '3px'],
  ['word-break', 'break-word']
])

sheet.rule('.reac', [
  ['font-size', '12px'],
  ['color', 'var(--muted)'],
  ['margin-top', '4px']
])

sheet.rule('.new-badge', [
  ['background', 'var(--ok)'],
  ['color', '#fff'],
  ['font-size', '10.5px'],
  ['font-weight', '700'],
  ['padding', '1px 6px'],
  ['border-radius', '4px'],
  ['margin-left', '6px']
])

sheet.rule('.empty', [
  ['color', 'var(--muted)'],
  ['border', '1px dashed var(--line)'],
  ['border-radius', '10px'],
  ['padding', '16px'],
  ['text-align', 'center'],
  ['font-size', '13.5px']
])

sheet.rule('.errbox', [
  ['background', 'var(--err-soft)'],
  ['border', '1px solid #f5c6c2'],
  ['color', 'var(--err)'],
  ['padding', '9px 12px'],
  ['border-radius', '8px'],
  ['font-size', '13px'],
  ['margin-top', '8px']
])

sheet.rule('.note', [
  ['background', 'var(--soft)'],
  ['border', '1px solid var(--line)'],
  ['border-radius', '10px'],
  ['padding', '12px 14px'],
  ['font-size', '13.5px'],
  ['color', 'var(--muted)'],
  ['margin-top', '18px']
])

sheet.rule('.note b', [
  ['color', 'var(--text)']
])

sheet.rule('code', [
  ['background', 'var(--soft)'],
  ['padding', '1px 5px'],
  ['border-radius', '4px'],
  ['font-size', '12.5px'],
  ['font-family', 'ui-monospace,SFMono-Regular,Menlo,monospace']
])

sheet.rule('a', [
  ['color', 'var(--accent)'],
  ['text-decoration', 'none']
])

sheet.rule('a:hover', [
  ['text-decoration', 'underline']
])

sheet.rule('details', [
  ['margin-top', '20px'],
  ['border', '1px solid var(--line)'],
  ['border-radius', '12px'],
  ['padding', '12px 14px']
])

sheet.rule('summary', [
  ['cursor', 'pointer'],
  ['font-weight', '650'],
  ['font-size', '14px']
])

ziel = ARGV[0] || 'artifact_template.css'
File.write(ziel, sheet.to_css)
