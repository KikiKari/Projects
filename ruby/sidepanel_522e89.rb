#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "f8c598fd19987be7891ee6ede7c5fbdddf11953136e516cf7d52e1963a4b9889", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "ruby"}
# sidepanel.css — portiert nach ruby
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
# Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

# frozen_string_literal: true

require "optparse"

class CSSBuilder
  def initialize
    @rules = []
    @media_queries = []
    @comments = []
  end

  def root(&block)
    rule = RuleSet.new(":root")
    rule.instance_eval(&block) if block_given?
    @rules << rule
  end

  def rule(selector, &block)
    rule = RuleSet.new(selector)
    rule.instance_eval(&block) if block_given?
    @rules << rule
  end

  def media(query, &block)
    media_block = MediaQuery.new(query)
    media_block.instance_eval(&block) if block_given?
    @media_queries << media_block
  end

  def comment(text)
    @comments << Comment.new(text)
  end

  def to_css
    output = []
    output.concat(@comments.map(&:to_css))
    output.concat(@rules.map(&:to_css))
    output.concat(@media_queries.map(&:to_css))
    output.join("\n")
  end

  def write_file(path)
    File.write(path, to_css)
  end

  class RuleSet
    def initialize(selector)
      @selector = selector
      @declarations = []
      @nested = []
    end

    def property(name, value)
      @declarations << Declaration.new(name, value)
    end

    def nested(selector, &block)
      nested_rule = RuleSet.new(selector)
      nested_rule.instance_eval(&block) if block_given?
      @nested << nested_rule
    end

    def to_css(indent = 0)
      prefix = "  " * indent
      lines = ["#{prefix}#{@selector} {"]
      @declarations.each { |d| lines << "#{prefix}  #{d.to_css}" }
      @nested.each { |n| lines << n.to_css(indent + 1) }
      lines << "#{prefix}}"
      lines.join("\n")
    end
  end

  class MediaQuery
    def initialize(query)
      @query = query
      @rules = []
    end

    def rule(selector, &block)
      rule = RuleSet.new(selector)
      rule.instance_eval(&block) if block_given?
      @rules << rule
    end

    def to_css(indent = 0)
      prefix = "  " * indent
      lines = ["#{prefix}@media #{@query} {"]
      @rules.each { |r| lines << r.to_css(indent + 1) }
      lines << "#{prefix}}"
      lines.join("\n")
    end
  end

  class Declaration
    def initialize(name, value)
      @name = name
      @value = value
    end

    def to_css
      "#{@name}: #{@value};"
    end
  end

  class Comment
    def initialize(text)
      @text = text
    end

    def to_css
      "/* #{@text} */"
    end
  end
end

def build_sidepanel_css
  css = CSSBuilder.new

  css.comment("Header controls remain in one ordered group at the upper right.")

  css.root do
    property "color-scheme", "light dark"
    property "font-family", 'Inter, "Segoe UI", system-ui, sans-serif'
    property "--accent", "#fe2c55"
    property "--accent-dark", "#d91f46"
    property "--surface", "color-mix(in srgb, Canvas 94%, CanvasText 6%)"
    property "--border", "color-mix(in srgb, CanvasText 18%, transparent)"
    property "--muted", "color-mix(in srgb, CanvasText 65%, transparent)"
    property "--good", "#147d45"
    property "--warn", "#a65f00"
    property "--bad", "#b42318"
  end

  css.rule "*" do
    property "box-sizing", "border-box"
  end

  css.rule "body" do
    property "margin", "0"
    property "background", "Canvas"
    property "color", "CanvasText"
    property "min-width", "300px"
  end

  css.rule "header" do
    property "padding", "11px 18px"
    property "background", "linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas)"
    property "border-bottom", "1px solid var(--border)"
  end

  css.rule "h2" do
    property "margin", "0"
    property "font-size", "15px"
  end

  css.rule "main" do
    property "padding", "14px"
    property "display", "grid"
    property "grid-template-columns", "minmax(0, 1fr)"
    property "gap", "12px"
  end

  css.rule "section" do
    property "min-width", "0"
    property "padding", "14px"
    property "background", "var(--surface)"
    property "border", "1px solid var(--border)"
    property "border-radius", "13px"
    property "box-shadow", "0 5px 20px color-mix(in srgb, CanvasText 6%, transparent)"
  end

  css.rule ".section-title, .button-row" do
    property "display", "flex"
    property "align-items", "center"
    property "justify-content", "space-between"
    property "gap", "8px"
  end

  css.rule ".section-title" do
    property "min-width", "0"
    property "flex-wrap", "wrap"
  end

  css.rule ".title-actions" do
    property "display", "flex"
    property "min-width", "0"
    property "max-width", "100%"
    property "align-items", "center"
    property "justify-content", "flex-end"
    property "flex-wrap", "wrap"
    property "gap", "6px"
  end

  css.rule ".status-led" do
    property "width", "11px"
    property "height", "11px"
    property "flex", "0 0 11px"
    property "border-radius", "50%"
    property "background", "var(--bad)"
    property "box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"
  end

  css.rule ".status-led.on" do
    property "background", "var(--good)"
    property "box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent)"
  end

  css.rule ".status-led.off" do
    property "background", "var(--bad)"
  end

  css.rule ".button-row" do
    property "justify-content", "flex-start"
    property "flex-wrap", "wrap"
    property "margin-top", "10px"
  end

  css.rule "button" do
    property "border", "0"
    property "border-radius", "9px"
    property "padding", "9px 11px"
    property "font", "inherit"
    property "font-size", "12px"
    property "font-weight", "700"
    property "cursor", "pointer"
  end

  css.rule "button:disabled" do
    property "cursor", "not-allowed"
    property "opacity", ".55"
  end

  css.rule ".compact" do
    property "padding", "7px 9px"
  end

  css.rule ".settings-button" do
    property "min-width", "34px"
    property "font-size", "17px"
    property "line-height", "1"
  end

  css.rule ".primary" do
    property "color", "white"
    property "background", "var(--accent)"
  end

  css.rule ".primary:hover" do
    property "background", "var(--accent-dark)"
  end

  css.rule ".secondary" do
    property "color", "CanvasText"
    property "background", "color-mix(in srgb, CanvasText 9%, Canvas)"
    property "border", "1px solid var(--border)"
  end

  css.rule ".ghost" do
    property "color", "var(--muted)"
    property "background", "transparent"
  end

  css.rule ".danger-outline" do
    property "color", "var(--bad)"
    property "border-color", "color-mix(in srgb, var(--bad) 45%, transparent)"
  end

  css.rule "#enable-captions" do
    property "width", "100%"
    property "margin-top", "11px"
  end

  css.rule ".muted" do
    property "color", "var(--muted)"
  end

  css.rule ".small" do
    property "font-size", "12px"
    property "line-height", "1.45"
  end

  css.rule "#page-title" do
    property "margin", "0"
    property "font-size", "12px"
    property "white-space", "nowrap"
    property "overflow", "hidden"
    property "text-overflow", "ellipsis"
  end

  css.rule ".status-grid" do
    property "display", "grid"
    property "grid-template-columns", "1fr 1fr"
    property "gap", "7px"
    property "margin-top", "11px"
  end

  css.rule ".status" do
    property "padding", "9px"
    property "border", "1px solid var(--border)"
    property "border-radius", "9px"
    property "background", "Canvas"
  end

  css.rule ".status-label" do
    property "display", "block"
    property "color", "var(--muted)"
    property "font-size", "10px"
    property "text-transform", "uppercase"
    property "letter-spacing", ".06em"
  end

  css.rule ".status-value" do
    property "display", "block"
    property "margin-top", "3px"
    property "font-size", "12px"
    property "font-weight", "750"
  end

  css.rule ".good .status-value" do
    property "color", "var(--good)"
  end

  css.rule ".warn .status-value" do
    property "color", "var(--warn)"
  end

  css.rule ".bad .status-value" do
    property "color", "var(--bad)"
  end

  css.rule ".count" do
    property "min-width", "25px"
    property "padding", "3px 7px"
    property "border-radius", "999px"
    property "background", "color-mix(in srgb, var(--accent) 15%, Canvas)"
    property "color", "var(--accent)"
    property "text-align", "center"
    property "font-size", "11px"
    property "font-weight", "800"
  end

  css.rule ".count-button" do
    property "border", "1px solid color-mix(in srgb, var(--accent) 30%, transparent)"
    property "cursor", "pointer"
  end

  css.rule ".count-button:hover, .count-button:focus-visible" do
    property "background", "color-mix(in srgb, var(--accent) 25%, Canvas)"
  end

  css.rule ".live-indicator" do
    property "padding", "3px 7px"
    property "border-radius", "999px"
    property "background", "color-mix(in srgb, var(--muted) 15%, Canvas)"
    property "color", "var(--muted)"
    property "font-size", "10px"
    property "font-weight", "800"
    property "text-transform", "uppercase"
  end

  css.rule ".live-indicator.active" do
    property "background", "color-mix(in srgb, var(--good) 16%, Canvas)"
    property "color", "var(--good)"
  end

  css.rule ".stats-grid .status-value" do
    property "font-size", "16px"
    property "font-variant-numeric", "tabular-nums"
  end

  css.rule ".chat-list" do
    property "display", "grid"
    property "gap", "6px"
    property "margin-top", "11px"
  end

  css.rule ".chat-list.empty" do
    property "color", "var(--muted)"
    property "font-size", "12px"
  end

  css.rule ".chat-line" do
    property "margin", "0"
    property "padding", "7px 8px"
    property "border-left", "3px solid color-mix(in srgb, var(--accent) 45%, var(--border))"
    property "border-radius", "6px"
    property "background", "Canvas"
    property "font-size", "12px"
    property "line-height", "1.4"
    property "overflow-wrap", "anywhere"
  end

  css.rule ".chat-author" do
    property "font-weight", "800"
  end

  css.rule ".player-controls" do
    property "display", "grid"
    property "grid-template-columns", "repeat(2, minmax(0, 1fr))"
    property "gap", "7px"
    property "margin-top", "11px"
  end

  css.rule ".player-controls button" do
    property "width", "100%"
  end

  css.rule ".player-time" do
    property "font-size", "13px"
    property "font-weight", "800"
    property "font-variant-numeric", "tabular-nums"
  end

  css.rule ".audio-controls" do
    property "display", "grid"
    property "gap", "7px"
    property "margin-top", "12px"
    property "padding-top", "11px"
    property "border-top", "1px solid var(--border)"
  end

  css.rule ".control-label, .audio-meter-row" do
    property "display", "flex"
    property "align-items", "center"
    property "justify-content", "space-between"
    property "gap", "8px"
    property "font-size", "11px"
  end

  css.rule ".control-label output, .audio-meter-row strong" do
    property "font-variant-numeric", "tabular-nums"
  end

  css.rule 'input[type="range"]' do
    property "width", "100%"
    property "accent-color", "var(--accent)"
  end

  css.rule ".settings-grid" do
    property "display", "grid"
    property "gap", "7px"
    property "margin-top", "10px"
  end

  css.rule ".settings-grid label" do
    property "display", "grid"
    property "gap", "4px"
    property "color", "var(--muted)"
    property "font-size", "10px"
  end

  css.rule '.settings-grid label[hidden]' do
    property "display", "none"
  end

  css.rule 'input[type="url"], input[type="text"], input[type="password"], input[type="number"], select' do
    property "width", "100%"
    property "min-width", "0"
    property "padding", "7px 8px"
    property "border", "1px solid var(--border)"
    property "border-radius", "7px"
    property "background", "Canvas"
    property "color", "CanvasText"
    property "font", "inherit"
    property "font-size", "11px"
  end

  css.rule ".top-chatters" do
    property "display", "grid"
    property "gap", "6px"
    property "margin-top", "8px"
  end

  css.rule ".top-chatters.empty" do
    property "color", "var(--muted)"
    property "font-size", "12px"
  end

  css.rule ".top-chatters-actions" do
    property "display", "flex"
    property "justify-content", "flex-end"
    property "gap", "9px"
    property "margin-top", "7px"
  end

  css.rule '.top-chatters-actions[hidden]' do
    property "display", "none"
  end

  css.rule ".top-chatter-link" do
    property "padding", "0"
    property "color", "var(--accent)"
    property "background", "transparent"
    property "border", "0"
    property "border-radius", "0"
    property "font-weight", "700"
  end

  css.rule ".top-chatter-link:hover" do
    property "text-decoration", "underline"
  end

  css.rule ".chatter-row" do
    property "display", "grid"
    property "grid-template-columns", "minmax(0, 1fr) auto auto"
    property "align-items", "center"
    property "gap", "7px"
    property "padding", "7px 8px"
    property "border", "1px solid var(--border)"
    property "border-radius", "8px"
    property "background", "Canvas"
  end

  css.rule ".chatter-name" do
    property "min-width", "0"
    property "overflow", "hidden"
    property "text-overflow", "ellipsis"
    property "white-space", "nowrap"
    property "font-size", "11px"
    property "font-weight", "800"
  end

  css.rule ".chatter-metrics" do
    property "color", "var(--muted)"
    property "font-size", "10px"
    property "white-space", "nowrap"
  end

  css.rule ".mute-toggle" do
    property "display", "flex"
    property "align-items", "center"
    property "gap", "4px"
    property "color", "var(--muted)"
    property "font-size", "10px"
  end

  css.rule "#recognize-song" do
    property "width", "100%"
    property "margin-top", "10px"
  end

  css.rule ".song-result" do
    property "margin-top", "9px"
    property "padding", "9px"
    property "border", "1px solid var(--border)"
    property "border-radius", "9px"
    property "background", "Canvas"
    property "font-size", "11px"
    property "line-height", "1.45"
  end

  css.rule ".song-result strong, .song-result span, .song-result a" do
    property "display", "block"
  end

  css.rule ".song-result a" do
    property "margin-top", "4px"
    property "color", "var(--accent)"
    property "overflow-wrap", "anywhere"
  end

  css.rule ".modal-backdrop" do
    property "position", "fixed"
    property "inset", "0"
    property "z-index", "100"
    property "padding", "14px"
    property "background", "color-mix(in srgb, CanvasText 42%, transparent)"
    property "overflow", "auto"
  end

  css.rule ".modal" do
    property "width", "min(520px, 100%)"
    property "max-height", "calc(100vh - 28px)"
    property "margin", "0 auto"
    property "overflow", "auto"
    property "background", "Canvas"
  end

  css.rule ".audience-list, .chat-history-list, .recommendation-list" do
    property "display", "grid"
    property "gap", "7px"
    property "margin-top", "9px"
  end

  css.rule ".chat-history-row" do
    property "padding", "8px 9px"
    property "border", "1px solid var(--border)"
    property "border-radius", "9px"
    property "background", "var(--surface)"
    property "font-size", "11px"
    property "line-height", "1.4"
    property "overflow-wrap", "anywhere"
  end

  css.rule ".chat-history-meta" do
    property "display", "block"
    property "margin-bottom", "3px"
    property "color", "var(--muted)"
    property "font-size", "10px"
  end

  css.rule ".audience-row" do
    property "display", "grid"
    property "gap", "6px"
    property "padding", "9px"
    property "border", "1px solid var(--border)"
    property "border-radius", "9px"
    property "background", "var(--surface)"
  end

  css.rule ".audience-row-head" do
    property "display", "flex"
    property "align-items", "center"
    property "justify-content", "space-between"
    property "gap", "8px"
  end

  css.rule ".audience-row select" do
    property "width", "auto"
    property "max-width", "170px"
  end

  css.rule ".audience-metrics" do
    property "color", "var(--muted)"
    property "font-size", "10px"
    property "line-height", "1.45"
  end

  css.rule ".option-row" do
    property "display", "flex"
    property "align-items", "flex-start"
    property "gap", "7px"
    property "margin-top", "8px"
    property "color", "var(--muted)"
    property "font-size", "11px"
    property "line-height", "1.35"
  end

  css.rule ".option-row input" do
    property "margin", "1px 0 0"
    property "accent-color", "var(--accent)"
  end

  css.rule ".auto-chat-refresh" do
    property "align-items", "center"
  end

  css.rule ".external-speech-trigger-row" do
    property "align-items", "center"
  end

  css.rule ".external-speech-trigger-row label" do
    property "display", "flex"
    property "align-items", "center"
    property "gap", "7px"
  end

  css.rule '.external-speech-trigger-row input[type="text"]' do
    property "width", "48px"
    property "margin-left", "3px"
    property "padding", "3px 4px"
    property "border", "1px solid var(--border)"
    property "border-radius", "6px"
    property "background", "Canvas"
    property "color", "CanvasText"
    property "font", "inherit"
    property "font-size", "11px"
  end

  css.rule '.auto-chat-refresh input[type="number"]' do
    property "width", "48px"
    property "margin-left", "3px"
    property "padding", "3px 4px"
    property "border", "1px solid var(--border)"
    property "border-radius", "6px"
    property "background", "Canvas"
    property "color", "CanvasText"
    property "font", "inherit"
    property "font-size", "11px"
  end

  css.rule '.quick-recover-setting input[type="number"]' do
    property "width", "48px"
    property "margin-left", "3px"
    property "padding", "3px 4px"
    property "border", "1px solid var(--border)"
    property "border-radius", "6px"
    property "background", "Canvas"
    property "color", "CanvasText"
    property "font", "inherit"
    property "font-size", "11px"
  end

  css.rule ".audio-note" do
    property "margin", "1px 0 0"
  end

  css.rule ".profile-info" do
    property "display", "grid"
    property "gap", "8px"
    property "margin-top", "11px"
  end

  css.rule ".profile-heading" do
    property "margin", "0"
    property "font-size", "14px"
    property "font-weight", "800"
  end

  css.rule ".profile-handle, .profile-bio" do
    property "margin", "0"
    property "color", "var(--muted)"
    property "font-size", "11px"
    property "line-height", "1.45"
    property "white-space", "pre-wrap"
  end

  css.rule ".profile-stats" do
    property "display", "grid"
    property "grid-template-columns", "repeat(3, minmax(0, 1fr))"
    property "gap", "6px"
  end

  css.rule ".profile-stat" do
    property "padding", "7px"
    property "border", "1px solid var(--border)"
    property "border-radius", "8px"
    property "background", "Canvas"
  end

  css.rule ".profile-stat strong, .profile-stat span" do
    property "display", "block"
  end

  css.rule ".profile-stat span" do
    property "margin-top", "2px"
    property "color", "var(--muted)"
    property "font-size", "9px"
    property "text-transform", "uppercase"
  end

  css.rule ".summary-info" do
    property "margin-top", "10px"
    property "padding-top", "9px"
    property "border-top", "1px solid var(--border)"
    property "font-size", "11px"
    property "line-height", "1.45"
  end

  css.rule ".summary-text" do
    property "margin", "6px 0 0"
    property "white-space", "pre-wrap"
  end

  css.rule ".recommendation-controls" do
    property "display", "grid"
    property "grid-template-columns", "minmax(70px, .7fr) minmax(150px, 1.3fr)"
    property "gap", "8px"
    property "margin-top", "10px"
  end

  css.rule ".recommendation-controls label" do
    property "display", "grid"
    property "gap", "4px"
    property "color", "var(--muted)"
    property "font-size", "10px"
  end

  css.rule ".recommendation-list.empty" do
    property "display", "block"
    property "color", "var(--muted)"
    property "font-size", "12px"
  end

  css.rule ".recommendation-row" do
    property "padding", "9px"
    property "border", "1px solid var(--border)"
    property "border-radius", "9px"
    property "background", "Canvas"
  end

  css.rule ".recommendation-head" do
    property "display", "flex"
    property "align-items", "flex-start"
    property "justify-content", "space-between"
    property "gap", "8px"
  end

  css.rule ".recommendation-name" do
    property "min-width", "0"
    property "margin", "0"
    property "font-size", "11px"
    property "font-weight", "800"
    property "overflow-wrap", "anywhere"
  end

  css.rule ".recommendation-viewers" do
    property "flex", "0 0 auto"
    property "color", "var(--muted)"
    property "font-size", "10px"
    property "font-variant-numeric", "tabular-nums"
  end

  css.rule ".recommendation-description" do
    property "margin", "5px 0 0"
    property "color", "var(--muted)"
    property "font-size", "10px"
    property "line-height", "1.4"
    property "overflow-wrap", "anywhere"
  end

  css.rule ".recommendation-link" do
    property "display", "inline-block"
    property "margin-top", "6px"
    property "color", "var(--accent)"
    property "font-size", "11px"
    property "font-weight", "700"
  end

  css.rule ".list" do
    property "display", "grid"
    property "gap", "8px"
    property "margin-top", "11px"
    property "max-height", "300px"
    property "overflow", "auto"
  end

  css.rule ".list.empty" do
    property "display", "block"
    property "color", "var(--muted)"
    property "font-size", "12px"
  end

  css.rule ".item" do
    property "padding", "10px"
    property "border", "1px solid var(--border)"
    property "border-radius", "9px"
    property "background", "Canvas"
  end

  css.rule ".item-head" do
    property "display", "flex"
    property "align-items", "center"
    property "justify-content", "space-between"
    property "gap", "8px"
  end

  css.rule ".item-title" do
    property "font-size", "12px"
    property "font-weight", "800"
  end

  css.rule ".item-meta, .item-url, .caption-meta" do
    property "color", "var(--muted)"
    property "font-size", "10px"
  end

  css.rule ".item-url" do
    property "margin-top", "6px"
    property "overflow-wrap", "anywhere"
    property "max-height", "42px"
    property "overflow", "hidden"
  end

  css.rule ".copy" do
    property "flex", "0 0 auto"
    property "padding", "6px 8px"
  end

  css.rule ".caption-text" do
    property "margin", "5px 0 0"
    property "white-space", "pre-wrap"
    property "font-size", "12px"
    property "line-height", "1.4"
  end

  css.rule ".inline-status, .notice" do
    property "min-height", "17px"
    property "margin", "9px 0 0"
    property "color", "var(--muted)"
    property "font-size", "11px"
  end

  css.rule ".action-status" do
    property "line-height", "1.4"
  end

  css.rule ".reset-note" do
    property "margin", "7px 0 0"
  end

  css.rule ".notice" do
    property "margin", "0 3px 8px"
    property "color", "var(--bad)"
  end

  css.media "(min-width: 430px)" do
    rule ".speech-settings" do
      property "grid-template-columns", "1fr 1fr"
    end
    rule ".speech-settings label:first-child" do
      property "grid-column", "1 / -1"
    end
  end

  css.media "(prefers-reduced-motion: reduce)" do
    rule "*" do
      property "scroll-behavior", "auto !important"
    end
  end

  css.rule ".section-title.header-controls" do
    property "flex-wrap", "nowrap"
    property "align-items", "flex-start"
  end

  css.rule ".header-controls > .title-actions" do
    property "margin-inline-start", "auto"
    property "flex-wrap", "nowrap"
    property "flex-shrink", "0"
  end

  css.rule ".header-controls > .title-actions input[type=\"checkbox\"]" do
    property "margin", "0"
  end

  css.rule ".connection-status" do
    property "display", "flex"
    property "align-items", "center"
    property "gap", "8px"
  end

  css
end

def main
  options = { output: "sidepanel.css" }
  OptionParser.new do |opts|
    opts.banner = "Usage: #{$0} [options]"
    opts.on("-o", "--output FILE", "Output file path") { |v| options[:output] = v }
    opts.on("-h", "--help", "Show help") { puts opts; exit }
  end.parse!

  css = build_sidepanel_css
  css.write_file(options[:output])
  puts "Generated #{options[:output]}"
end

main if __FILE__ == $0
