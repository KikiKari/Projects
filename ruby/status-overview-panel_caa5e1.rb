#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "228700f1449e46c7dccccd340be15303c3a1440ae5add47d8aa8f33ba3c5c6ce", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "ruby"}
# status-overview-panel.css — portiert nach ruby
# Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# Erzeugt das Stylesheet status-overview-panel.css aus strukturierten Regeln.

class CssRule
  attr_reader :selector, :declarations

  def initialize(selector, declarations)
    @selector = selector
    @declarations = declarations
  end

  def to_css
    body = @declarations.map { |property, value| "#{property}:#{value};" }.join(" ")
    "#{@selector} { #{body} }"
  end
end

class Stylesheet
  def initialize
    @entries = []
  end

  def rule(selector, declarations)
    @entries << CssRule.new(selector, declarations)
    self
  end

  def blank
    @entries << :blank
    self
  end

  def to_css
    lines = @entries.map do |entry|
      entry == :blank ? "" : entry.to_css
    end
    lines.join("\n") + "\n"
  end
end

sheet = Stylesheet.new

sheet.rule ".overview-row", [
  ["display", "grid"],
  ["grid-template-columns", "24px minmax(0,1fr) 11px 22px auto"],
  ["gap", "7px"],
  ["align-items", "center"],
  ["margin", "6px 0"]
]

sheet.rule ".overview-row input", [
  ["min-width", "0"],
  ["width", "100%"]
]

sheet.rule ".overview-state", [
  ["width", "11px"],
  ["height", "11px"],
  ["border-radius", "50%"],
  ["background", "#888"]
]

sheet.rule ".overview-state.online", [
  ["background", "var(--good)"],
  ["box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)"]
]

sheet.rule ".overview-state.offline", [
  ["background", "var(--bad)"],
  ["box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"]
]

sheet.rule ".overview-state.checking", [
  ["background", "var(--warn)"]
]

sheet.rule ".overview-state.error", [
  ["background", "#e6c200"]
]

sheet.rule ".overview-count", [
  ["font-size", "11px"],
  ["text-align", "center"],
  ["font-variant-numeric", "tabular-nums"]
]

sheet.rule ".overview-actions", [
  ["display", "grid"],
  ["grid-template-columns", "44px repeat(2,minmax(0,1fr))"],
  ["gap", "6px"],
  ["align-items", "stretch"]
]

sheet.rule ".overview-actions button", [
  ["min-width", "0"],
  ["padding", "8px 2px"],
  ["font-size", "11px"],
  ["white-space", "nowrap"]
]

sheet.blank

sheet.rule "#overview-rows", [
  ["display", "flex"],
  ["flex-direction", "column"]
]

sheet.rule ".monitor-settings > label:not(.option-row)", [
  ["display", "block"],
  ["margin", "12px 0"]
]

sheet.rule ".monitor-settings .option-row input", [
  ["appearance", "auto"],
  ["width", "13px"],
  ["height", "13px"],
  ["min-width", "13px"],
  ["background", "none"]
]

sheet.rule ".overview-link", [
  ["padding", "8px 0"],
  ["border-bottom", "1px solid #bbb"],
  ["overflow-wrap", "anywhere"]
]

sheet.rule ".overview-link p", [
  ["margin", "4px 0"]
]

sheet.blank

sheet.rule ".overview-row .overview-retry", [
  ["width", "24px"],
  ["min-width", "24px"],
  ["height", "26px"],
  ["min-height", "26px"],
  ["padding", "0"],
  ["background-image", "var(--icon-reset)"],
  ["background-size", "20px"],
  ["background-position", "center"],
  ["background-repeat", "no-repeat"]
]

sheet.blank

sheet.rule ".top-setting input", [
  ["appearance", "auto"],
  ["-webkit-appearance", "checkbox"],
  ["width", "13px"],
  ["height", "13px"],
  ["min-width", "13px"],
  ["background", "none"]
]

sheet.blank

sheet.rule ".overview-visually-hidden", [
  ["position", "absolute"],
  ["width", "1px"],
  ["height", "1px"],
  ["padding", "0"],
  ["margin", "-1px"],
  ["overflow", "hidden"],
  ["clip", "rect(0,0,0,0)"],
  ["white-space", "nowrap"],
  ["border", "0"]
]

sheet.rule ".overview-row[hidden]", [
  ["display", "none"]
]

output_path = ARGV[0] || "status-overview-panel.css"
File.write(output_path, sheet.to_css)
