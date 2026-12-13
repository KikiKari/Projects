#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "8fd04f6c2a1e17f991b67f73c2875239232a5e632b71eda16eb157993e08a059", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "lua"}
-- viewer.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/viewer.css
-- Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

-- viewer.html — portiert nach css
-- Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html
-- Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

local PROVENANCE = '{"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"}'

-- Kleiner CSS-Bausteinkasten: Regeln, Deklarationen und At-Rules werden als
-- Daten beschrieben und danach serialisiert.
local function rule(selector, decls)
  return { kind = "rule", selector = selector, decls = decls }
end

local function at(name, prelude, children)
  return { kind = "at", name = name, prelude = prelude, children = children }
end

local function render(node, indent)
  local pad = string.rep("  ", indent)
  if node.kind == "rule" then
    local lines = { pad .. node.selector .. " {" }
    for _, d in ipairs(node.decls) do
      lines[#lines + 1] = pad .. "  " .. d[1] .. ": " .. d[2] .. ";"
    end
    lines[#lines + 1] = pad .. "}"
    return table.concat(lines, "\n")
  elseif node.kind == "at" then
    local head = "@" .. node.name
    if node.prelude and node.prelude ~= "" then
      head = head .. " " .. node.prelude
    end
    local parts = {}
    for _, child in ipairs(node.children) do
      parts[#parts + 1] = render(child, indent + 1)
    end
    return pad .. head .. " {\n" .. table.concat(parts, "\n") .. "\n" .. pad .. "}"
  end
  error("unbekannter Knoten: " .. tostring(node.kind))
end

-- Struktur des Stylesheets
local sheet = {
  rule(":root", {
    { "--bg", "#0f1115" },
    { "--card", "#171a21" },
    { "--line", "#262b36" },
    { "--text", "#f2f4f8" },
    { "--muted", "#9aa3b2" },
    { "--tt", "#fe2c55" },
    { "--ok", "#22c55e" },
    { "--warn", "#f59e0b" },
    { "color-scheme", "dark" },
  }),

  at("media", "(prefers-color-scheme: light)", {
    rule(":root", {
      { "--bg", "#f6f7f9" },
      { "--card", "#fff" },
      { "--line", "#e3e6ea" },
      { "--text", "#16191d" },
      { "--muted", "#6b7280" },
    }),
  }),

  rule("*", {
    { "box-sizing", "border-box" },
  }),

  rule("body", {
    { "margin", "0" },
    { "background", "var(--bg)" },
    { "color", "var(--text)" },
    { "font", '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif' },
  }),

  rule(".wrap", {
    { "max-width", "1180px" },
    { "margin", "0 auto" },
    { "padding", "16px" },
  }),

  rule("header", {
    { "display", "flex" },
    { "gap", "12px" },
    { "align-items", "center" },
    { "flex-wrap", "wrap" },
    { "margin-bottom", "12px" },
  }),

  rule("h1", {
    { "font-size", "17px" },
    { "margin", "0" },
    { "font-weight", "650" },
  }),

  rule(".badge", {
    { "display", "inline-flex" },
    { "align-items", "center" },
    { "gap", "6px" },
    { "font-size", "11.5px" },
    { "font-weight", "700" },
    { "padding", "3px 10px" },
    { "border-radius", "99px" },
    { "background", "#2a2f3a" },
    { "color", "var(--muted)" },
  }),

  rule(".badge.live", {
    { "background", "var(--tt)" },
    { "color", "#fff" },
  }),

  rule(".badge .dot", {
    { "width", "6px" },
    { "height", "6px" },
    { "border-radius", "50%" },
    { "background", "currentColor" },
  }),

  rule(".badge.live .dot", {
    { "animation", "pulse 1.6s infinite" },
  }),

  at("keyframes", "pulse", {
    rule("0%, 100%", {
      { "opacity", "1" },
    }),
    rule("50%", {
      { "opacity", ".25" },
    }),
  }),

  rule("input, select, button", {
    { "font", "inherit" },
    { "border-radius", "8px" },
    { "border", "1px solid var(--line)" },
    { "background", "var(--card)" },
    { "color", "var(--text)" },
    { "padding", "9px 12px" },
  }),

  rule("input", {
    { "min-width", "220px" },
  }),

  rule("button", {
    { "cursor", "pointer" },
    { "font-weight", "600" },
  }),

  rule("button.primary", {
    { "background", "var(--tt)" },
    { "border-color", "var(--tt)" },
    { "color", "#fff" },
  }),

  rule(".row", {
    { "display", "flex" },
    { "gap", "8px" },
    { "flex-wrap", "wrap" },
    { "align-items", "center" },
    { "margin-bottom", "10px" },
  }),

  rule(".grid", {
    { "display", "grid" },
    { "grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)" },
    { "gap", "14px" },
  }),

  at("media", "(max-width: 900px)", {
    rule(".grid", {
      { "grid-template-columns", "1fr" },
    }),
  }),

  rule(".card", {
    { "background", "var(--card)" },
    { "border", "1px solid var(--line)" },
    { "border-radius", "12px" },
    { "padding", "14px" },
  }),

  rule(".player", {
    { "position", "relative" },
    { "width", "100%" },
    { "aspect-ratio", "9/16" },
    { "max-height", "80vh" },
    { "background", "#000" },
    { "border-radius", "12px" },
    { "overflow", "hidden" },
    { "border", "1px solid var(--line)" },
  }),

  rule(".player iframe", {
    { "position", "absolute" },
    { "inset", "0" },
    { "width", "100%" },
    { "height", "100%" },
    { "border", "0" },
  }),

  rule(".ph", {
    { "position", "absolute" },
    { "inset", "0" },
    { "display", "flex" },
    { "flex-direction", "column" },
    { "gap", "10px" },
    { "align-items", "center" },
    { "justify-content", "center" },
    { "color", "var(--muted)" },
    { "text-align", "center" },
    { "padding", "26px" },
  }),

  rule("h2", {
    { "font-size", "11.5px" },
    { "text-transform", "uppercase" },
    { "letter-spacing", ".05em" },
    { "color", "var(--muted)" },
    { "margin", "0 0 8px" },
    { "font-weight", "650" },
  }),

  rule(".meta", {
    { "color", "var(--muted)" },
    { "font-size", "13px" },
  }),

  rule(".strong", {
    { "color", "var(--text)" },
    { "font-weight", "600" },
  }),

  rule(".stream", {
    { "display", "flex" },
    { "gap", "10px" },
    { "padding", "6px 0" },
    { "border-bottom", "1px solid var(--line)" },
    { "font-size", "13px" },
  }),

  rule(".stream:last-child", {
    { "border-bottom", "0" },
  }),

  rule(".stream .when", {
    { "color", "var(--muted)" },
    { "white-space", "nowrap" },
    { "font-variant-numeric", "tabular-nums" },
  }),

  rule(".stream .t", {
    { "flex", "1" },
    { "min-width", "0" },
    { "overflow", "hidden" },
    { "text-overflow", "ellipsis" },
    { "white-space", "nowrap" },
  }),

  rule(".stream.now", {
    { "color", "var(--tt)" },
    { "font-weight", "650" },
  }),

  rule(".hint", {
    { "font-size", "12.5px" },
    { "color", "var(--muted)" },
    { "line-height", "1.45" },
    { "margin-top", "10px" },
  }),

  rule("a", {
    { "color", "var(--tt)" },
  }),

  rule("a:hover", {
    { "text-decoration", "underline" },
  }),

  rule("code", {
    { "background", "rgba(127, 127, 127, .15)" },
    { "padding", "1px 5px" },
    { "border-radius", "4px" },
    { "font-size", "12.5px" },
    { "font-family", "ui-monospace, SFMono-Regular, Menlo, monospace" },
  }),
}

-- Stylesheet zusammensetzen
local header = table.concat({
  "/* abstraction-provenance: " .. PROVENANCE .. " */",
  "/* viewer.html — portiert nach css */",
  "/* Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html */",
  "/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */",
}, "\n")

local blocks = {}
for _, node in ipairs(sheet) do
  blocks[#blocks + 1] = render(node, 0)
end

local css = header .. "\n\n" .. table.concat(blocks, "\n\n") .. "\n"

-- Ausgabepfad kommt aus dem Parameter
local path = (arg and arg[1]) or "viewer.css"
local f, err = io.open(path, "wb")
if not f then
  io.stderr:write("Fehler: " .. tostring(err) .. "\n")
  os.exit(1)
end
f:write(css)
f:close()
