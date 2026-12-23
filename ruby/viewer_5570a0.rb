#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "58a0976e8ce0100338ade17e8d747c2cd7fc36e661fd5437478debd412ee63cb", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "ruby"}
# viewer_5570a0.css — portiert nach ruby
# Quelle: css, Projects@abstractions:css/viewer_5570a0.css
# Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

# viewer_5570a0.rb — generates viewer_5570a0.css structurally
# Usage: ruby viewer_5570a0.rb [output.css]

require 'optparse'

class CSSBuilder
  def initialize
    @rules = []
  end

  def rule(selector, declarations = {}, &block)
    builder = RuleBuilder.new(selector, declarations)
    builder.instance_eval(&block) if block_given?
    @rules << builder.to_s
  end

  def media(query, &block)
    builder = MediaBuilder.new(query)
    builder.instance_eval(&block)
    @rules << builder.to_s
  end

  def keyframes(name, &block)
    builder = KeyframesBuilder.new(name)
    builder.instance_eval(&block)
    @rules << builder.to_s
  end

  def to_css
    @rules.join("\n\n")
  end

  class RuleBuilder
    def initialize(selector, declarations)
      @selector = selector
      @declarations = declarations
    end

    def prop(name, value)
      @declarations[name] = value
    end

    def to_s
      decls = @declarations.map { |k, v| "  #{k}:#{v}" }.join(";\n")
      "#{@selector}{\n#{decls};\n}"
    end
  end

  class MediaBuilder
    def initialize(query)
      @query = query
      @rules = []
    end

    def rule(selector, declarations = {}, &block)
      builder = RuleBuilder.new(selector, declarations)
      builder.instance_eval(&block) if block_given?
      @rules << builder.to_s
    end

    def to_s
      "@media #{@query}{\n#{@rules.map { |r| r.gsub(/^/, '  ') }.join("\n\n")}\n}"
    end
  end

  class KeyframesBuilder
    def initialize(name)
      @name = name
      @frames = []
    end

    def frame(selector, declarations = {}, &block)
      builder = RuleBuilder.new(selector, declarations)
      builder.instance_eval(&block) if block_given?
      @frames << builder.to_s
    end

    def to_s
      "@keyframes #{@name}{\n#{@frames.map { |f| f.gsub(/^/, '  ') }.join("\n\n")}\n}"
    end
  end
end

def build_css
  css = CSSBuilder.new

  css.rule(':root') do
    prop '--bg', '#0f1115'
    prop '--card', '#171a21'
    prop '--line', '#262b36'
    prop '--text', '#f2f4f8'
    prop '--muted', '#9aa3b2'
    prop '--tt', '#fe2c55'
    prop '--ok', '#22c55e'
    prop '--warn', '#f59e0b'
    prop 'color-scheme', 'dark'
  end

  css.media('(prefers-color-scheme: light)') do
    rule(':root') do
      prop '--bg', '#f6f7f9'
      prop '--card', '#fff'
      prop '--line', '#e3e6ea'
      prop '--text', '#16191d'
      prop '--muted', '#6b7280'
    end
  end

  css.rule('*') do
    prop 'box-sizing', 'border-box'
  end

  css.rule('body') do
    prop 'margin', '0'
    prop 'background', 'var(--bg)'
    prop 'color', 'var(--text)'
    prop 'font', '15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'
  end

  css.rule('.wrap') do
    prop 'max-width', '1180px'
    prop 'margin', '0 auto'
    prop 'padding', '16px'
  end

  css.rule('header') do
    prop 'display', 'flex'
    prop 'gap', '12px'
    prop 'align-items', 'center'
    prop 'flex-wrap', 'wrap'
    prop 'margin-bottom', '12px'
  end

  css.rule('h1') do
    prop 'font-size', '17px'
    prop 'margin', '0'
    prop 'font-weight', '650'
  end

  css.rule('.badge') do
    prop 'display', 'inline-flex'
    prop 'align-items', 'center'
    prop 'gap', '6px'
    prop 'font-size', '11.5px'
    prop 'font-weight', '700'
    prop 'padding', '3px 10px'
    prop 'border-radius', '99px'
    prop 'background', '#2a2f3a'
    prop 'color', 'var(--muted)'
  end

  css.rule('.badge.live') do
    prop 'background', 'var(--tt)'
    prop 'color', '#fff'
  end

  css.rule('.badge .dot') do
    prop 'width', '6px'
    prop 'height', '6px'
    prop 'border-radius', '50%'
    prop 'background', 'currentColor'
  end

  css.rule('.badge.live .dot') do
    prop 'animation', 'pulse 1.6s infinite'
  end

  css.keyframes('pulse') do
    frame('0%, 100%') do
      prop 'opacity', '1'
    end
    frame('50%') do
      prop 'opacity', '.25'
    end
  end

  css.rule('input, select, button') do
    prop 'font', 'inherit'
    prop 'border-radius', '8px'
    prop 'border', '1px solid var(--line)'
    prop 'background', 'var(--card)'
    prop 'color', 'var(--text)'
    prop 'padding', '9px 12px'
  end

  css.rule('input') do
    prop 'min-width', '220px'
  end

  css.rule('button') do
    prop 'cursor', 'pointer'
    prop 'font-weight', '600'
  end

  css.rule('button.primary') do
    prop 'background', 'var(--tt)'
    prop 'border-color', 'var(--tt)'
    prop 'color', '#fff'
  end

  css.rule('.row') do
    prop 'display', 'flex'
    prop 'gap', '8px'
    prop 'flex-wrap', 'wrap'
    prop 'align-items', 'center'
    prop 'margin-bottom', '10px'
  end

  css.rule('.grid') do
    prop 'display', 'grid'
    prop 'grid-template-columns', 'minmax(0,2fr) minmax(280px,1fr)'
    prop 'gap', '14px'
  end

  css.media('(max-width: 900px)') do
    rule('.grid') do
      prop 'grid-template-columns', '1fr'
    end
  end

  css.rule('.card') do
    prop 'background', 'var(--card)'
    prop 'border', '1px solid var(--line)'
    prop 'border-radius', '12px'
    prop 'padding', '14px'
  end

  css.rule('.player') do
    prop 'position', 'relative'
    prop 'width', '100%'
    prop 'aspect-ratio', '9/16'
    prop 'max-height', '80vh'
    prop 'background', '#000'
    prop 'border-radius', '12px'
    prop 'overflow', 'hidden'
    prop 'border', '1px solid var(--line)'
  end

  css.rule('.player iframe') do
    prop 'position', 'absolute'
    prop 'inset', '0'
    prop 'width', '100%'
    prop 'height', '100%'
    prop 'border', '0'
  end

  css.rule('.ph') do
    prop 'position', 'absolute'
    prop 'inset', '0'
    prop 'display', 'flex'
    prop 'flex-direction', 'column'
    prop 'gap', '10px'
    prop 'align-items', 'center'
    prop 'justify-content', 'center'
    prop 'color', 'var(--muted)'
    prop 'text-align', 'center'
    prop 'padding', '26px'
  end

  css.rule('h2') do
    prop 'font-size', '11.5px'
    prop 'text-transform', 'uppercase'
    prop 'letter-spacing', '.05em'
    prop 'color', 'var(--muted)'
    prop 'margin', '0 0 8px'
    prop 'font-weight', '650'
  end

  css.rule('.meta') do
    prop 'color', 'var(--muted)'
    prop 'font-size', '13px'
  end

  css.rule('.strong') do
    prop 'color', 'var(--text)'
    prop 'font-weight', '600'
  end

  css.rule('.stream') do
    prop 'display', 'flex'
    prop 'gap', '10px'
    prop 'padding', '6px 0'
    prop 'border-bottom', '1px solid var(--line)'
    prop 'font-size', '13px'
  end

  css.rule('.stream:last-child') do
    prop 'border-bottom', '0'
  end

  css.rule('.stream .when') do
    prop 'color', 'var(--muted)'
    prop 'white-space', 'nowrap'
    prop 'font-variant-numeric', 'tabular-nums'
  end

  css.rule('.stream .t') do
    prop 'flex', '1'
    prop 'min-width', '0'
    prop 'overflow', 'hidden'
    prop 'text-overflow', 'ellipsis'
    prop 'white-space', 'nowrap'
  end

  css.rule('.stream.now') do
    prop 'color', 'var(--tt)'
    prop 'font-weight', '650'
  end

  css.rule('.hint') do
    prop 'font-size', '12.5px'
    prop 'color', 'var(--muted)'
    prop 'line-height', '1.45'
    prop 'margin-top', '10px'
  end

  css.rule('a') do
    prop 'color', 'var(--tt)'
  end

  css.rule('a:hover') do
    prop 'text-decoration', 'underline'
  end

  css.rule('code') do
    prop 'background', 'rgba(127,127,127,.15)'
    prop 'padding', '1px 5px'
    prop 'border-radius', '4px'
    prop 'font-size', '12.5px'
    prop 'font-family', 'ui-monospace,SFMono-Regular,Menlo,monospace'
  end

  css
end

def main
  options = { output: 'viewer_5570a0.css' }
  OptionParser.new do |opts|
    opts.banner = 'Usage: ruby viewer_5570a0.rb [output.css]'
    opts.on('-o', '--output FILE', 'Output file path') { |f| options[:output] = f }
    opts.on('-h', '--help', 'Show help') { puts opts; exit }
  end.parse!

  options[:output] = ARGV.first if ARGV.first && !ARGV.first.start_with?('-')

  css = build_css
  File.write(options[:output], css.to_css + "\n")
  puts "Generated #{options[:output]}"
end

main if __FILE__ == $0
