#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "1a1f217f1be97d35bbe868fd264f920f3819daaf14dc5f73689439d1816a99aa", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "lua"}
-- 3d_f358b1.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/3d_f358b1.css
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- 3d.html — portiert nach css
-- Quelle: html, Projects@Telegram-Monitor:public/3d.html
-- Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

-- Kleiner CSS-Bausteinsatz: Regeln, At-Bloecke und Kommentare werden als
-- Knoten beschrieben und anschliessend serialisiert.

local function deklaration(prop, wert)
  return { prop = prop, wert = wert }
end

local function regel(selektor, deklarationen)
  return { art = "regel", selektor = selektor, deklarationen = deklarationen }
end

local function atblock(name, kinder)
  return { art = "at", name = name, kinder = kinder }
end

local function kommentar(text)
  return { art = "kommentar", text = text }
end

local function rendere_deklarationen(dekls, einzug, zeilen)
  for _, d in ipairs(dekls) do
    zeilen[#zeilen + 1] = einzug .. d.prop .. ":" .. d.wert .. ";"
  end
end

local function rendere_knoten(knoten, einzug, zeilen)
  if knoten.art == "kommentar" then
    zeilen[#zeilen + 1] = einzug .. "/* " .. knoten.text .. " */"
  elseif knoten.art == "regel" then
    zeilen[#zeilen + 1] = einzug .. knoten.selektor .. "{"
    rendere_deklarationen(knoten.deklarationen, einzug .. "  ", zeilen)
    zeilen[#zeilen + 1] = einzug .. "}"
  elseif knoten.art == "at" then
    zeilen[#zeilen + 1] = einzug .. knoten.name .. "{"
    for _, kind in ipairs(knoten.kinder) do
      rendere_knoten(kind, einzug .. "  ", zeilen)
    end
    zeilen[#zeilen + 1] = einzug .. "}"
  end
end

local function rendere_blatt(blatt)
  local zeilen = {}
  for _, knoten in ipairs(blatt) do
    rendere_knoten(knoten, "", zeilen)
  end
  return table.concat(zeilen, "\n") .. "\n"
end

-- Aufbau des Stylesheets

local blatt = {
  kommentar('abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"}'),
  kommentar("3d.html — portiert nach css"),
  kommentar("Quelle: html, Projects@Telegram-Monitor:public/3d.html"),
  kommentar("Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"),

  regel(":root", {
    deklaration("--bg", "#fbfaf7"),
    deklaration("--panel", "#fff"),
    deklaration("--line", "#e6e3dc"),
    deklaration("--text", "#16191d"),
    deklaration("--muted", "#5f6773"),
    deklaration("--ac", "#2481cc"),
    deklaration("--buehne", "#0e1420"),
    deklaration("--buehne-line", "#1d2739"),
    deklaration("color-scheme", " light"),
  }),

  atblock("@media (prefers-color-scheme: dark)", {
    regel(":root", {
      deklaration("--bg", "#0f1115"),
      deklaration("--panel", "#171a21"),
      deklaration("--line", "#262b36"),
      deklaration("--text", "#f2f4f8"),
      deklaration("--muted", "#9aa3b2"),
      deklaration("color-scheme", " dark"),
    }),
  }),

  regel("*", {
    deklaration("box-sizing", "border-box"),
  }),

  regel("body", {
    deklaration("margin", "0"),
    deklaration("background", "var(--bg)"),
    deklaration("color", "var(--text)"),
    deklaration("font", '15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif'),
  }),

  regel(".wrap", {
    deklaration("max-width", "1240px"),
    deklaration("margin", "0 auto"),
    deklaration("padding", "34px 22px 60px"),
  }),

  regel(".technik", {
    deklaration("font-size", "12px"),
    deklaration("font-weight", "700"),
    deklaration("letter-spacing", ".1em"),
    deklaration("text-transform", "uppercase"),
    deklaration("color", "var(--ac)"),
    deklaration("margin", "0 0 10px"),
  }),

  regel("h1", {
    deklaration("font-size", "clamp(30px,5vw,52px)"),
    deklaration("line-height", "1.05"),
    deklaration("margin", "0 0 14px"),
    deklaration("letter-spacing", "-.03em"),
  }),

  regel(".lede", {
    deklaration("font-size", "16.5px"),
    deklaration("color", "var(--muted)"),
    deklaration("max-width", "62ch"),
    deklaration("margin", "0 0 26px"),
  }),

  regel(".raster", {
    deklaration("display", "grid"),
    deklaration("grid-template-columns", "minmax(0,1fr) 288px"),
    deklaration("gap", "18px"),
    deklaration("align-items", "start"),
  }),

  atblock("@media (max-width:880px)", {
    regel(".raster", {
      deklaration("grid-template-columns", "1fr"),
    }),
  }),

  regel(".buehne", {
    deklaration("position", "relative"),
    deklaration("background", "var(--buehne)"),
    deklaration("border-radius", "14px"),
    deklaration("overflow", "hidden"),
    deklaration("min-height", "520px"),
    deklaration("aspect-ratio", "16/11"),
  }),

  regel(".buehne canvas", {
    deklaration("display", "block"),
    deklaration("width", "100%"),
    deklaration("height", "100%"),
  }),

  regel(".knoepfe", {
    deklaration("position", "absolute"),
    deklaration("top", "14px"),
    deklaration("right", "14px"),
    deklaration("display", "flex"),
    deklaration("gap", "8px"),
    deklaration("z-index", "2"),
  }),

  regel("button", {
    deklaration("font", "inherit"),
    deklaration("font-size", "14px"),
    deklaration("font-weight", "650"),
    deklaration("padding", "9px 14px"),
    deklaration("border-radius", "9px"),
    deklaration("border", "1px solid var(--line)"),
    deklaration("background", "var(--panel)"),
    deklaration("color", "var(--text)"),
    deklaration("cursor", "pointer"),
  }),

  regel("button:hover", {
    deklaration("border-color", "var(--ac)"),
  }),

  regel('button[aria-pressed="true"]', {
    deklaration("background", "var(--ac)"),
    deklaration("border-color", "var(--ac)"),
    deklaration("color", "#fff"),
  }),

  regel(".karte", {
    deklaration("background", "var(--panel)"),
    deklaration("border", "1px solid var(--line)"),
    deklaration("border-radius", "14px"),
    deklaration("padding", "20px"),
  }),

  regel(".karte h2", {
    deklaration("font-size", "11px"),
    deklaration("font-weight", "700"),
    deklaration("letter-spacing", ".09em"),
    deklaration("text-transform", "uppercase"),
    deklaration("color", "var(--muted)"),
    deklaration("margin", "0 0 12px"),
  }),

  regel(".karte h3", {
    deklaration("font-size", "23px"),
    deklaration("margin", "0 0 4px"),
    deklaration("letter-spacing", "-.02em"),
  }),

  regel(".karte .sub", {
    deklaration("color", "var(--muted)"),
    deklaration("margin", "0 0 18px"),
    deklaration("font-size", "14.5px"),
  }),

  regel(".feld", {
    deklaration("border-top", "1px solid var(--line)"),
    deklaration("padding", "12px 0 0"),
    deklaration("margin", "0 0 12px"),
  }),

  regel(".feld dt", {
    deklaration("font-size", "11px"),
    deklaration("font-weight", "700"),
    deklaration("letter-spacing", ".08em"),
    deklaration("text-transform", "uppercase"),
    deklaration("color", "var(--muted)"),
    deklaration("margin", "0 0 3px"),
  }),

  regel(".feld dd", {
    deklaration("margin", "0"),
    deklaration("font-weight", "650"),
  }),

  regel(".blaettern", {
    deklaration("display", "flex"),
    deklaration("gap", "8px"),
    deklaration("margin-top", "16px"),
  }),

  regel(".blaettern button", {
    deklaration("flex", "1"),
    deklaration("text-align", "center"),
    deklaration("line-height", "1.25"),
    deklaration("padding", "11px 8px"),
  }),

  regel(".legende", {
    deklaration("display", "flex"),
    deklaration("gap", "22px"),
    deklaration("flex-wrap", "wrap"),
    deklaration("margin", "16px 0 0"),
    deklaration("font-size", "13.5px"),
    deklaration("color", "var(--muted)"),
  }),

  regel(".legende span", {
    deklaration("display", "inline-flex"),
    deklaration("align-items", "center"),
    deklaration("gap", "9px"),
  }),

  regel(".strich", {
    deklaration("width", "30px"),
    deklaration("height", "0"),
    deklaration("border-top-width", "3px"),
    deklaration("border-top-style", "solid"),
    deklaration("display", "inline-block"),
  }),

  regel(".fuss", {
    deklaration("margin", "14px 0 0"),
    deklaration("font-size", "13px"),
    deklaration("color", "var(--muted)"),
    deklaration("max-width", "80ch"),
  }),

  regel(".fehler", {
    deklaration("padding", "40px"),
    deklaration("text-align", "center"),
    deklaration("color", "var(--muted)"),
  }),

  regel("a", {
    deklaration("color", "var(--ac)"),
  }),
}

-- Ausgabe: Zielpfad kommt aus dem ersten Aufrufparameter.

local ziel = (arg and arg[1]) or "3d_f358b1.css"

local inhalt = rendere_blatt(blatt)

local datei, fehler = io.open(ziel, "wb")
if not datei then
  io.stderr:write("Fehler: " .. tostring(fehler) .. "\n")
  os.exit(1)
end

datei:write(inhalt)
datei:close()

io.write("geschrieben: " .. ziel .. "\n")
