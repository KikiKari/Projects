#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "02b2abfb082a60f6eee358692edb9e638e197650ac73f81de1b44181200a12b7", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "lua"}
-- TikTok-Live-Viewer.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- TikTok-Live-Viewer.css — portiert nach Lua
-- Quelle: css, Projects@Telegram-Monitor:TikTok-Live-Viewer.css
-- Erzeugt das Stylesheet strukturell und schreibt es in eine Datei.

-- ---------------------------------------------------------------------------
-- Bausteine fuer das Stylesheet-Modell
-- ---------------------------------------------------------------------------

-- Eine Deklaration (Eigenschaft/Wert) als geordnetes Paar.
local function d(prop, value)
  return { prop, value }
end

-- Eine Regel mit Selektor und Deklarationsliste.
local function r(selector, decls)
  return { kind = "rule", selector = selector, decls = decls }
end

-- Ein At-Rule-Block (@media, @keyframes, ...) mit Kindknoten.
local function at(name, params, children, sep)
  return {
    kind = "at",
    name = name,
    params = params,
    children = children,
    sep = sep or "\n\n",
  }
end

-- Ein Block aus Kommentarzeilen.
local function comments(lines)
  return { kind = "comments", lines = lines }
end

-- ---------------------------------------------------------------------------
-- Serialisierung
-- ---------------------------------------------------------------------------

local render

local function renderNode(node, indent)
  if node.kind == "comments" then
    local out = {}
    for _, line in ipairs(node.lines) do
      out[#out + 1] = indent .. "/* " .. line .. " */"
    end
    return table.concat(out, "\n")
  elseif node.kind == "rule" then
    local out = { indent .. node.selector .. " {" }
    for _, decl in ipairs(node.decls) do
      out[#out + 1] = indent .. "  " .. decl[1] .. ": " .. decl[2] .. ";"
    end
    out[#out + 1] = indent .. "}"
    return table.concat(out, "\n")
  elseif node.kind == "at" then
    local head = indent .. "@" .. node.name
    if node.params and node.params ~= "" then
      head = head .. " " .. node.params
    end
    local inner = render(node.children, indent .. "  ", node.sep)
    return head .. " {\n" .. inner .. "\n" .. indent .. "}"
  end
  error("Unbekannter Knoten: " .. tostring(node.kind))
end

render = function(nodes, indent, sep)
  indent = indent or ""
  sep = sep or "\n\n"
  local blocks = {}
  for _, node in ipairs(nodes) do
    blocks[#blocks + 1] = renderNode(node, indent)
  end
  return table.concat(blocks, sep)
end

-- ---------------------------------------------------------------------------
-- Aufbau des Dokuments
-- ---------------------------------------------------------------------------

local sheet = {
  comments({
    'abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}',
    "TikTok-Live-Viewer.html — portiert nach css",
    "Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html",
    "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py",
  }),

  r(":root", {
    d("--bg", "#0f1115"),
    d("--card", "#171a21"),
    d("--line", "#262b36"),
    d("--text", "#f2f4f8"),
    d("--muted", "#9aa3b2"),
    d("--tt", "#fe2c55"),
    d("--ok", "#22c55e"),
    d("--warn", "#f59e0b"),
    d("color-scheme", "dark"),
  }),

  at("media", "(prefers-color-scheme: light)", {
    r(":root", {
      d("--bg", "#f6f7f9"),
      d("--card", "#fff"),
      d("--line", "#e3e6ea"),
      d("--text", "#16191d"),
      d("--muted", "#6b7280"),
    }),
  }),

  r("*", {
    d("box-sizing", "border-box"),
  }),

  r("body", {
    d("margin", "0"),
    d("background", "var(--bg)"),
    d("color", "var(--text)"),
    d("font", '15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif'),
  }),

  r(".wrap", {
    d("max-width", "1180px"),
    d("margin", "0 auto"),
    d("padding", "16px"),
  }),

  r("header", {
    d("display", "flex"),
    d("gap", "12px"),
    d("align-items", "center"),
    d("flex-wrap", "wrap"),
    d("margin-bottom", "12px"),
  }),

  r("h1", {
    d("font-size", "17px"),
    d("margin", "0"),
    d("font-weight", "650"),
  }),

  r(".badge", {
    d("display", "inline-flex"),
    d("align-items", "center"),
    d("gap", "6px"),
    d("font-size", "11.5px"),
    d("font-weight", "700"),
    d("padding", "3px 10px"),
    d("border-radius", "99px"),
    d("background", "#2a2f3a"),
    d("color", "var(--muted)"),
  }),

  r(".badge.live", {
    d("background", "var(--tt)"),
    d("color", "#fff"),
  }),

  r(".badge .dot", {
    d("width", "6px"),
    d("height", "6px"),
    d("border-radius", "50%"),
    d("background", "currentColor"),
  }),

  r(".badge.live .dot", {
    d("animation", "pulse 1.6s infinite"),
  }),

  at("keyframes", "pulse", {
    r("0%, 100%", {
      d("opacity", "1"),
    }),
    r("50%", {
      d("opacity", ".25"),
    }),
  }, "\n"),

  r("input, select, button", {
    d("font", "inherit"),
    d("border-radius", "8px"),
    d("border", "1px solid var(--line)"),
    d("background", "var(--card)"),
    d("color", "var(--text)"),
    d("padding", "9px 12px"),
  }),

  r("input", {
    d("min-width", "220px"),
  }),

  r("button", {
    d("cursor", "pointer"),
    d("font-weight", "600"),
  }),

  r("button.primary", {
    d("background", "var(--tt)"),
    d("border-color", "var(--tt)"),
    d("color", "#fff"),
  }),

  r(".row", {
    d("display", "flex"),
    d("gap", "8px"),
    d("flex-wrap", "wrap"),
    d("align-items", "center"),
    d("margin-bottom", "10px"),
  }),

  r(".grid", {
    d("display", "grid"),
    d("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)"),
    d("gap", "14px"),
  }),

  at("media", "(max-width: 900px)", {
    r(".grid", {
      d("grid-template-columns", "1fr"),
    }),
  }),

  r(".card", {
    d("background", "var(--card)"),
    d("border", "1px solid var(--line)"),
    d("border-radius", "12px"),
    d("padding", "14px"),
  }),

  r(".player", {
    d("position", "relative"),
    d("width", "100%"),
    d("aspect-ratio", "9/16"),
    d("max-height", "80vh"),
    d("background", "#000"),
    d("border-radius", "12px"),
    d("overflow", "hidden"),
    d("border", "1px solid var(--line)"),
  }),

  r(".player iframe", {
    d("position", "absolute"),
    d("inset", "0"),
    d("width", "100%"),
    d("height", "100%"),
    d("border", "0"),
  }),

  r(".ph", {
    d("position", "absolute"),
    d("inset", "0"),
    d("display", "flex"),
    d("flex-direction", "column"),
    d("gap", "10px"),
    d("align-items", "center"),
    d("justify-content", "center"),
    d("color", "var(--muted)"),
    d("text-align", "center"),
    d("padding", "26px"),
  }),

  r("h2", {
    d("font-size", "11.5px"),
    d("text-transform", "uppercase"),
    d("letter-spacing", ".05em"),
    d("color", "var(--muted)"),
    d("margin", "0 0 8px"),
    d("font-weight", "650"),
  }),

  r(".meta", {
    d("color", "var(--muted)"),
    d("font-size", "13px"),
  }),

  r(".strong", {
    d("color", "var(--text)"),
    d("font-weight", "600"),
  }),

  r(".stream", {
    d("display", "flex"),
    d("gap", "10px"),
    d("padding", "6px 0"),
    d("border-bottom", "1px solid var(--line)"),
    d("font-size", "13px"),
  }),

  r(".stream:last-child", {
    d("border-bottom", "0"),
  }),

  r(".stream .when", {
    d("color", "var(--muted)"),
    d("white-space", "nowrap"),
    d("font-variant-numeric", "tabular-nums"),
  }),

  r(".stream .t", {
    d("flex", "1"),
    d("min-width", "0"),
    d("overflow", "hidden"),
    d("text-overflow", "ellipsis"),
    d("white-space", "nowrap"),
  }),

  r(".stream.now", {
    d("color", "var(--tt)"),
    d("font-weight", "650"),
  }),

  r(".hint", {
    d("font-size", "12.5px"),
    d("color", "var(--muted)"),
    d("line-height", "1.45"),
    d("margin-top", "10px"),
  }),

  r("a", {
    d("color", "var(--tt)"),
  }),

  r("a:hover", {
    d("text-decoration", "underline"),
  }),

  r("code", {
    d("background", "rgba(127, 127, 127, .15)"),
    d("padding", "1px 5px"),
    d("border-radius", "4px"),
    d("font-size", "12.5px"),
    d("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"),
  }),
}

-- ---------------------------------------------------------------------------
-- Ausgabe
-- ---------------------------------------------------------------------------

local out_path = (arg and arg[1]) or "TikTok-Live-Viewer.css"

local css = render(sheet, "", "\n\n") .. "\n"

local fh, err = io.open(out_path, "w")
if not fh then
  io.stderr:write("Fehler beim Schreiben von " .. out_path .. ": " .. tostring(err) .. "\n")
  os.exit(1)
end

fh:write(css)
fh:close()
