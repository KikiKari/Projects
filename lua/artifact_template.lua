#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "2cc441cfaa7cbf9f2f183fc795c02dc4b6807a7db6177a4db5c37b3c86a0e6d1", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "lua"}
-- artifact_template.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/artifact_template.css
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede43c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"}
-- artifact_template.html — portiert nach css
-- Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html
-- Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

local out_path = (arg and arg[1]) or "artifact_template.css"

-- Kleiner CSS-Baukasten: das Stylesheet wird als Baum aus Regeln, At-Rules
-- und Kommentaren aufgebaut und erst am Ende nach CSS serialisiert.
local function d(prop, value)
  return { prop, value }
end

local function rule(selector, decls)
  return { kind = "rule", selector = selector, decls = decls }
end

local function atrule(name, prelude, children)
  return { kind = "at", name = name, prelude = prelude, children = children }
end

local function comment(text)
  return { kind = "comment", text = text }
end

local function render_decls(decls, indent)
  local lines = {}
  for _, pair in ipairs(decls) do
    lines[#lines + 1] = indent .. pair[1] .. ":" .. pair[2] .. ";"
  end
  return table.concat(lines, "\n")
end

local render

local function render_children(children, indent)
  local parts = {}
  for _, child in ipairs(children) do
    parts[#parts + 1] = render(child, indent)
  end
  return table.concat(parts, "\n")
end

render = function(node, indent)
  indent = indent or ""
  if node.kind == "comment" then
    return indent .. "/* " .. node.text .. " */"
  elseif node.kind == "rule" then
    return indent .. node.selector .. "{\n"
      .. render_decls(node.decls, indent .. "  ") .. "\n"
      .. indent .. "}"
  elseif node.kind == "at" then
    local head = indent .. "@" .. node.name
    if node.prelude and node.prelude ~= "" then
      head = head .. " " .. node.prelude
    end
    return head .. "{\n"
      .. render_children(node.children, indent .. "  ") .. "\n"
      .. indent .. "}"
  end
  error("unbekannter Knoten: " .. tostring(node.kind))
end

local sheet = {
  comment('abstraction-provenance: {"artifact_sha256": "52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba", "source_sha256": "16d4a1cafc71290f848ede43c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "css"}'),
  comment("artifact_template.html — portiert nach css"),
  comment("Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html"),
  comment("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),

  rule(":root", {
    d("--bg", "#ffffff"),
    d("--soft", "#f6f7f9"),
    d("--line", "#e3e6ea"),
    d("--text", "#16191d"),
    d("--muted", "#6b7280"),
    d("--accent", "#2481cc"),
    d("--accent-soft", "#e8f2fb"),
    d("--discord", "#5865f2"),
    d("--discord-soft", "#eceefe"),
    d("--ok", "#15803d"),
    d("--ok-soft", "#e7f6ec"),
    d("--err", "#b91c1c"),
    d("--err-soft", "#fdeceb"),
    d("--warn", "#b45309"),
    d("--warn-soft", "#fdf3e3"),
    d("color-scheme", "light"),
  }),

  rule("*", {
    d("box-sizing", "border-box"),
  }),

  rule("body", {
    d("margin", "0"),
    d("background", "var(--bg)"),
    d("color", "var(--text)"),
    d("font", '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'),
  }),

  rule(".wrap", {
    d("max-width", "940px"),
    d("margin", "0 auto"),
    d("padding", "4px 2px 40px"),
  }),

  rule("h1", {
    d("font-size", "20px"),
    d("margin", "0 0 4px"),
  }),

  rule("h2", {
    d("font-size", "14px"),
    d("margin", "26px 0 10px"),
    d("text-transform", "uppercase"),
    d("letter-spacing", ".05em"),
    d("color", "var(--muted)"),
    d("font-weight", "650"),
  }),

  rule(".sub", {
    d("color", "var(--muted)"),
    d("font-size", "13px"),
    d("margin", "0 0 12px"),
  }),

  rule(".bar", {
    d("display", "flex"),
    d("gap", "8px"),
    d("flex-wrap", "wrap"),
    d("align-items", "center"),
    d("margin", "12px 0 6px"),
  }),

  rule("select,input", {
    d("font", "inherit"),
    d("border", "1px solid var(--line)"),
    d("border-radius", "8px"),
    d("padding", "7px 10px"),
    d("background", "var(--bg)"),
    d("color", "var(--text)"),
  }),

  rule("button", {
    d("font", "inherit"),
    d("font-weight", "600"),
    d("border", "1px solid var(--line)"),
    d("background", "var(--bg)"),
    d("color", "var(--text)"),
    d("border-radius", "8px"),
    d("padding", "7px 13px"),
    d("cursor", "pointer"),
  }),

  rule("button.primary", {
    d("background", "var(--accent)"),
    d("border-color", "var(--accent)"),
    d("color", "#fff"),
  }),

  rule("button:disabled", {
    d("opacity", ".55"),
    d("cursor", "default"),
  }),

  rule(".live", {
    d("display", "inline-flex"),
    d("align-items", "center"),
    d("gap", "7px"),
    d("font-size", "12.5px"),
    d("color", "var(--muted)"),
    d("font-weight", "600"),
  }),

  rule(".dot", {
    d("width", "9px"),
    d("height", "9px"),
    d("border-radius", "50%"),
    d("background", "var(--ok)"),
    d("animation", "pulse 1.8s infinite"),
  }),

  rule(".dot.paused", {
    d("background", "var(--muted)"),
    d("animation", "none"),
  }),

  rule(".dot.err", {
    d("background", "var(--err)"),
    d("animation", "none"),
  }),

  atrule("keyframes", "pulse", {
    rule("0%,100%", { d("opacity", "1") }),
    rule("50%", { d("opacity", ".3") }),
  }),

  rule(".chips", {
    d("display", "flex"),
    d("gap", "6px"),
    d("flex-wrap", "wrap"),
    d("margin", "8px 0 4px"),
  }),

  rule(".chip", {
    d("font-size", "11.5px"),
    d("padding", "3px 9px"),
    d("border-radius", "99px"),
    d("background", "var(--ok-soft)"),
    d("color", "var(--ok)"),
    d("font-weight", "650"),
  }),

  rule(".chip.off", {
    d("background", "var(--soft)"),
    d("color", "var(--muted)"),
  }),

  rule(".chip.mode", {
    d("background", "var(--accent-soft)"),
    d("color", "var(--accent)"),
  }),

  rule(".chip.warn", {
    d("background", "var(--warn-soft)"),
    d("color", "var(--warn)"),
  }),

  rule(".card", {
    d("border", "1px solid var(--line)"),
    d("border-radius", "12px"),
    d("padding", "14px 16px"),
    d("margin-bottom", "10px"),
  }),

  rule(".head", {
    d("display", "flex"),
    d("gap", "11px"),
    d("align-items", "flex-start"),
  }),

  rule(".avatar", {
    d("width", "38px"),
    d("height", "38px"),
    d("border-radius", "50%"),
    d("object-fit", "cover"),
    d("background", "var(--soft)"),
    d("flex", "none"),
  }),

  rule(".title", {
    d("font-weight", "650"),
    d("font-size", "15px"),
    d("display", "flex"),
    d("gap", "7px"),
    d("align-items", "center"),
    d("flex-wrap", "wrap"),
  }),

  rule(".meta", {
    d("color", "var(--muted)"),
    d("font-size", "12.5px"),
    d("margin-top", "2px"),
  }),

  rule(".desc", {
    d("font-size", "13.5px"),
    d("margin-top", "7px"),
    d("white-space", "pre-wrap"),
  }),

  rule(".tag", {
    d("font-size", "11px"),
    d("padding", "2px 7px"),
    d("border-radius", "5px"),
    d("background", "var(--soft)"),
    d("color", "var(--muted)"),
    d("font-weight", "650"),
  }),

  rule(".tag.tg", {
    d("background", "var(--accent-soft)"),
    d("color", "var(--accent)"),
  }),

  rule(".tag.dc", {
    d("background", "var(--discord-soft)"),
    d("color", "var(--discord)"),
  }),

  rule(".tag.ok", {
    d("background", "var(--ok-soft)"),
    d("color", "var(--ok)"),
  }),

  rule(".tag.no", {
    d("background", "var(--err-soft)"),
    d("color", "var(--err)"),
  }),

  rule(".score", {
    d("font-variant-numeric", "tabular-nums"),
    d("font-size", "11.5px"),
    d("color", "var(--muted)"),
    d("border", "1px solid var(--line)"),
    d("border-radius", "5px"),
    d("padding", "1px 6px"),
  }),

  rule(".stream", {
    d("max-height", "430px"),
    d("overflow", "auto"),
    d("border", "1px solid var(--line)"),
    d("border-radius", "10px"),
    d("padding", "4px 12px"),
    d("margin-top", "11px"),
    d("background", "var(--soft)"),
  }),

  rule(".post", {
    d("border-left", "3px solid var(--accent-soft)"),
    d("padding", "6px 0 6px 11px"),
    d("margin", "9px 0"),
    d("background", "var(--bg)"),
    d("border-radius", "0 6px 6px 0"),
    d("padding-right", "8px"),
  }),

  rule(".post.fresh", {
    d("border-left-color", "var(--ok)"),
    d("background", "#f3fbf5"),
  }),

  rule(".when", {
    d("color", "var(--muted)"),
    d("font-size", "12px"),
  }),

  rule(".txt", {
    d("font-size", "13.5px"),
    d("white-space", "pre-wrap"),
    d("margin-top", "3px"),
    d("word-break", "break-word"),
  }),

  rule(".reac", {
    d("font-size", "12px"),
    d("color", "var(--muted)"),
    d("margin-top", "4px"),
  }),

  rule(".new-badge", {
    d("background", "var(--ok)"),
    d("color", "#fff"),
    d("font-size", "10.5px"),
    d("font-weight", "700"),
    d("padding", "1px 6px"),
    d("border-radius", "4px"),
    d("margin-left", "6px"),
  }),

  rule(".empty", {
    d("color", "var(--muted)"),
    d("border", "1px dashed var(--line)"),
    d("border-radius", "10px"),
    d("padding", "16px"),
    d("text-align", "center"),
    d("font-size", "13.5px"),
  }),

  rule(".errbox", {
    d("background", "var(--err-soft)"),
    d("border", "1px solid #f5c6c2"),
    d("color", "var(--err)"),
    d("padding", "9px 12px"),
    d("border-radius", "8px"),
    d("font-size", "13px"),
    d("margin-top", "8px"),
  }),

  rule(".note", {
    d("background", "var(--soft)"),
    d("border", "1px solid var(--line)"),
    d("border-radius", "10px"),
    d("padding", "12px 14px"),
    d("font-size", "13.5px"),
    d("color", "var(--muted)"),
    d("margin-top", "18px"),
  }),

  rule(".note b", {
    d("color", "var(--text)"),
  }),

  rule("code", {
    d("background", "var(--soft)"),
    d("padding", "1px 5px"),
    d("border-radius", "4px"),
    d("font-size", "12.5px"),
    d("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace"),
  }),

  rule("a", {
    d("color", "var(--accent)"),
    d("text-decoration", "none"),
  }),

  rule("a:hover", {
    d("text-decoration", "underline"),
  }),

  rule("details", {
    d("margin-top", "20px"),
    d("border", "1px solid var(--line)"),
    d("border-radius", "12px"),
    d("padding", "12px 14px"),
  }),

  rule("summary", {
    d("cursor", "pointer"),
    d("font-weight", "650"),
    d("font-size", "14px"),
  }),
}

local parts = {}
for _, node in ipairs(sheet) do
  parts[#parts + 1] = render(node, "")
end
local css = table.concat(parts, "\n\n") .. "\n"

local fh, err = io.open(out_path, "w")
if not fh then
  io.stderr:write("Fehler beim Schreiben von " .. out_path .. ": " .. tostring(err) .. "\n")
  os.exit(1)
end
fh:write(css)
fh:close()
