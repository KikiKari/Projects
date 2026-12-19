#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "a126abae78705774da281384578ac82a79301f51bbc4734b413cb23cae083ffd", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "ruby"}
# 3d_6d5dca.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/3d_6d5dca.css
# Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# abstraction-provenance: {"artifact_sha256": "da39a715d79c9ef8e8bf88d895ad853db980151af716e068801201b4da801614", "source_sha256": "6d5dca1c8e19dae2ce42eb7176af64667ccb1401e8cd9c26f7687d201f7eeca8", "target_language": "css"}
# 3d.html — portiert nach css
# Quelle: html, Projects@TikTok-Live-Companion:public/3d.html
# auch in: Projects@TikTok-Live-Companion-Android:public/3d.html
# auch in: Projects@TikTok-Live-Companion-iOS:public/3d.html
# auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:public/3d.html
# auch in: 1 weiteren Fundstellen
# Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

# Kleiner CSS-Bausteinsatz: ein Stylesheet ist eine geordnete Folge von
# Kommentaren, Regeln und @media-Bloecken. Deklarationen bleiben als
# geordnete Paare erhalten, damit die Reihenfolge der Ausgabe stimmt.
module Css
  class Sheet
    def initialize
      @items = []
    end

    def comment(text)
      @items << [:comment, text]
      self
    end

    def rule(selector, declarations)
      @items << [:rule, selector, declarations]
      self
    end

    def media(query)
      inner = Sheet.new
      yield inner
      @items << [:media, query, inner]
      self
    end

    def render(depth = 0)
      pad = '  ' * depth
      out = +''
      @items.each do |kind, a, b|
        case kind
        when :comment
          out << "#{pad}/* #{a} */\n"
        when :rule
          out << "#{pad}#{a}{\n"
          b.each { |prop, value| out << "#{pad}  #{prop}:#{value};\n" }
          out << "#{pad}}\n"
        when :media
          out << "#{pad}@media #{a}{\n"
          out << b.render(depth + 1)
          out << "#{pad}}\n"
        end
      end
      out
    end
  end
end

sheet = Css::Sheet.new

sheet.comment('abstraction-provenance: {"artifact_sha256": "da39a715d79c9ef8e8bf88d895ad853db980151af716e068801201b4da801614", "source_sha256": "6d5dca1c8e19dae2ce42eb7176af64667ccb1401e8cd9c26f7687d201f7eeca8", "target_language": "css"}')
sheet.comment('3d.html — portiert nach css')
sheet.comment('Quelle: html, Projects@TikTok-Live-Companion:public/3d.html')
sheet.comment('auch in: Projects@TikTok-Live-Companion-Android:public/3d.html')
sheet.comment('auch in: Projects@TikTok-Live-Companion-iOS:public/3d.html')
sheet.comment('auch in: Projects@vercel/install-and-configure-vercel-s-8vf8rt:public/3d.html')
sheet.comment('auch in: 1 weiteren Fundstellen')
sheet.comment('Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py')

# Farbvariablen im hellen Schema
sheet.rule(':root', [
  ['--bg', '#fbfaf7'],
  ['--panel', '#fff'],
  ['--line', '#e6e3dc'],
  ['--text', '#16191d'],
  ['--muted', '#5f6773'],
  ['--ac', '#fe2c55'],
  ['--buehne', '#0e1420'],
  ['--buehne-line', '#1d2739'],
  ['color-scheme', 'light']
])

# Farbvariablen im dunklen Schema
sheet.media('(prefers-color-scheme: dark)') do |m|
  m.rule(':root', [
    ['--bg', '#0f1115'],
    ['--panel', '#171a21'],
    ['--line', '#262b36'],
    ['--text', '#f2f4f8'],
    ['--muted', '#9aa3b2'],
    ['color-scheme', 'dark']
  ])
end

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
  ['max-width', '1240px'],
  ['margin', '0 auto'],
  ['padding', '34px 22px 60px']
])

sheet.rule('.technik', [
  ['font-size', '12px'],
  ['font-weight', '700'],
  ['letter-spacing', '.1em'],
  ['text-transform', 'uppercase'],
  ['color', 'var(--ac)'],
  ['margin', '0 0 10px']
])

sheet.rule('h1', [
  ['font-size', 'clamp(30px,5vw,52px)'],
  ['line-height', '1.05'],
  ['margin', '0 0 14px'],
  ['letter-spacing', '-.03em']
])

sheet.rule('.lede', [
  ['font-size', '16.5px'],
  ['color', 'var(--muted)'],
  ['max-width', '62ch'],
  ['margin', '0 0 26px']
])

sheet.rule('.raster', [
  ['display', 'grid'],
  ['grid-template-columns', 'minmax(0,1fr) 288px'],
  ['gap', '18px'],
  ['align-items', 'start']
])

sheet.media('(max-width:880px)') do |m|
  m.rule('.raster', [
    ['grid-template-columns', '1fr']
  ])
end

sheet.rule('.buehne', [
  ['position', 'relative'],
  ['background', 'var(--buehne)'],
  ['border-radius', '14px'],
  ['overflow', 'hidden'],
  ['min-height', '520px'],
  ['aspect-ratio', '16/11']
])

sheet.rule('.buehne canvas', [
  ['display', 'block'],
  ['width', '100%'],
  ['height', '100%']
])

sheet.rule('.knoepfe', [
  ['position', 'absolute'],
  ['top', '14px'],
  ['right', '14px'],
  ['display', 'flex'],
  ['gap', '8px'],
  ['z-index', '2']
])

sheet.rule('button', [
  ['font', 'inherit'],
  ['font-size', '14px'],
  ['font-weight', '650'],
  ['padding', '9px 14px'],
  ['border-radius', '9px'],
  ['border', '1px solid var(--line)'],
  ['background', 'var(--panel)'],
  ['color', 'var(--text)'],
  ['cursor', 'pointer']
])

sheet.rule('button:hover', [
  ['border-color', 'var(--ac)']
])

sheet.rule('button[aria-pressed="true"]', [
  ['background', 'var(--ac)'],
  ['border-color', 'var(--ac)'],
  ['color', '#fff']
])

sheet.rule('.karte', [
  ['background', 'var(--panel)'],
  ['border', '1px solid var(--line)'],
  ['border-radius', '14px'],
  ['padding', '20px']
])

sheet.rule('.karte h2', [
  ['font-size', '11px'],
  ['font-weight', '700'],
  ['letter-spacing', '.09em'],
  ['text-transform', 'uppercase'],
  ['color', 'var(--muted)'],
  ['margin', '0 0 12px']
])

sheet.rule('.karte h3', [
  ['font-size', '23px'],
  ['margin', '0 0 4px'],
  ['letter-spacing', '-.02em']
])

sheet.rule('.karte .sub', [
  ['color', 'var(--muted)'],
  ['margin', '0 0 18px'],
  ['font-size', '14.5px']
])

sheet.rule('.feld', [
  ['border-top', '1px solid var(--line)'],
  ['padding', '12px 0 0'],
  ['margin', '0 0 12px']
])

sheet.rule('.feld dt', [
  ['font-size', '11px'],
  ['font-weight', '700'],
  ['letter-spacing', '.08em'],
  ['text-transform', 'uppercase'],
  ['color', 'var(--muted)'],
  ['margin', '0 0 3px']
])

sheet.rule('.feld dd', [
  ['margin', '0'],
  ['font-weight', '650']
])

sheet.rule('.blaettern', [
  ['display', 'flex'],
  ['gap', '8px'],
  ['margin-top', '16px']
])

sheet.rule('.blaettern button', [
  ['flex', '1'],
  ['text-align', 'center'],
  ['line-height', '1.25'],
  ['padding', '11px 8px']
])

sheet.rule('.legende', [
  ['display', 'flex'],
  ['gap', '22px'],
  ['flex-wrap', 'wrap'],
  ['margin', '16px 0 0'],
  ['font-size', '13.5px'],
  ['color', 'var(--muted)']
])

sheet.rule('.legende span', [
  ['display', 'inline-flex'],
  ['align-items', 'center'],
  ['gap', '9px']
])

sheet.rule('.strich', [
  ['width', '30px'],
  ['height', '0'],
  ['border-top-width', '3px'],
  ['border-top-style', 'solid'],
  ['display', 'inline-block']
])

sheet.rule('.fuss', [
  ['margin', '14px 0 0'],
  ['font-size', '13px'],
  ['color', 'var(--muted)'],
  ['max-width', '80ch']
])

sheet.rule('.fehler', [
  ['padding', '40px'],
  ['text-align', 'center'],
  ['color', 'var(--muted)']
])

sheet.rule('a', [
  ['color', 'var(--ac)']
])

ziel = ARGV[0] || '3d_6d5dca.css'
File.write(ziel, sheet.render)
