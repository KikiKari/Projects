#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "4babd1f5d6bd3147f2ea16c7273d421ead11b7d5cd67f33e1d093f323e21def9", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "lua"}
-- index.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/index.css
-- Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

-- index.css — Erzeuger
-- Baut das Stylesheet aus einer strukturellen Beschreibung auf und
-- schreibt es in die als Parameter uebergebene Datei.

-- ---------------------------------------------------------------------------
-- Knoten-Konstruktoren
-- ---------------------------------------------------------------------------

-- Kommentarblock: mehrere aufeinanderfolgende /* ... */-Zeilen
local function kommentarblock(zeilen)
  return { art = "kommentarblock", zeilen = zeilen }
end

-- Einzelkommentar
local function kommentar(text)
  return kommentarblock({ text })
end

-- Regel: Selektoren (String oder Liste) + Deklarationen
local function regel(selektoren, deklarationen)
  if type(selektoren) == "string" then
    selektoren = { selektoren }
  end
  return { art = "regel", selektoren = selektoren, deklarationen = deklarationen }
end

-- Medienblock (@media) mit Kindknoten
local function medien(abfrage, kinder)
  return { art = "medien", abfrage = abfrage, kinder = kinder }
end

-- Deklaration (Eigenschaft, Wert)
local function d(eigenschaft, wert)
  return { eigenschaft, wert }
end

-- ---------------------------------------------------------------------------
-- Serialisierung
-- ---------------------------------------------------------------------------

local function einrueckung(stufe)
  return string.rep("  ", stufe)
end

local function rendere_knoten(knoten, stufe)
  local pad = einrueckung(stufe)

  if knoten.art == "kommentarblock" then
    local zeilen = {}
    for _, text in ipairs(knoten.zeilen) do
      zeilen[#zeilen + 1] = pad .. "/* " .. text .. " */"
    end
    return table.concat(zeilen, "\n")

  elseif knoten.art == "regel" then
    local kopf
    if #knoten.selektoren == 1 then
      kopf = knoten.selektoren[1]
    else
      kopf = table.concat(knoten.selektoren, ",\n" .. pad)
    end
    local zeilen = { pad .. kopf .. " {" }
    for _, dekl in ipairs(knoten.deklarationen) do
      zeilen[#zeilen + 1] = pad .. "  " .. dekl[1] .. ": " .. dekl[2] .. ";"
    end
    zeilen[#zeilen + 1] = pad .. "}"
    return table.concat(zeilen, "\n")

  elseif knoten.art == "medien" then
    local zeilen = { pad .. "@media " .. knoten.abfrage .. " {" }
    local teile = {}
    for _, kind in ipairs(knoten.kinder) do
      teile[#teile + 1] = rendere_knoten(kind, stufe + 1)
    end
    zeilen[#zeilen + 1] = table.concat(teile, "\n\n")
    zeilen[#zeilen + 1] = pad .. "}"
    return table.concat(zeilen, "\n")
  end

  error("Unbekannte Knotenart: " .. tostring(knoten.art))
end

local function rendere(dokument)
  local teile = {}
  for _, knoten in ipairs(dokument) do
    teile[#teile + 1] = rendere_knoten(knoten, 0)
  end
  return table.concat(teile, "\n\n") .. "\n"
end

-- ---------------------------------------------------------------------------
-- Dokumentbeschreibung
-- ---------------------------------------------------------------------------

local dokument = {
  kommentarblock({
    [[abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"}]],
    "index.html — portiert nach css",
    "Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html",
    "auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html",
    "Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py",
  }),

  -- Allgemeine Stilrichtlinien
  kommentar("Allgemeine Stilrichtlinien"),
  regel("body", {
    d("font-family", "Arial, sans-serif"),
    d("margin", "0"),
    d("padding", "0"),
    d("background-color", "#f8f8f8"),
    d("color", "#333"),
  }),

  -- Header-Bereich
  kommentar("Header-Bereich"),
  regel(".header-wrapper", {
    d("background-color", "#333"),
    d("color", "white"),
    d("padding", "10px 20px"),
    d("box-shadow", "0 2px 4px rgba(0,0,0,0.1)"),
  }),
  regel(".header", {
    d("display", "flex"),
    d("justify-content", "space-between"),
    d("align-items", "center"),
    d("max-width", "1200px"),
    d("margin", "0 auto"),
  }),
  regel(".headertitle a", {
    d("color", "white"),
    d("text-decoration", "none"),
    d("font-size", "1.5em"),
    d("font-weight", "bold"),
  }),
  regel(".rel a", {
    d("color", "white"),
    d("text-decoration", "none"),
    d("padding", "5px 10px"),
    d("border", "1px solid #555"),
    d("border-radius", "3px"),
    d("transition", "background-color 0.3s"),
  }),
  regel(".rel a:hover", {
    d("background-color", "#555"),
  }),

  -- Hauptinhalt
  kommentar("Hauptinhalt"),
  regel(".content-wrapper", {
    d("max-width", "1200px"),
    d("margin", "20px auto"),
    d("padding", "0 20px"),
    d("display", "flex"),
    d("gap", "20px"),
  }),

  -- Sidebar
  kommentar("Sidebar"),
  regel(".sidebar", {
    d("width", "250px"),
    d("background-color", "#fff"),
    d("padding", "15px"),
    d("border-radius", "5px"),
    d("box-shadow", "0 1px 3px rgba(0,0,0,0.1)"),
    d("height", "fit-content"),
  }),
  regel(".sidebar h3", {
    d("margin-top", "0"),
    d("color", "#333"),
    d("border-bottom", "1px solid #eee"),
    d("padding-bottom", "5px"),
  }),
  regel(".sidebar ul", {
    d("list-style-type", "none"),
    d("padding-left", "0"),
  }),
  regel(".sidebar li", {
    d("margin", "5px 0"),
  }),
  regel(".sidebar a", {
    d("text-decoration", "none"),
    d("color", "#0066cc"),
  }),
  regel(".sidebar a:hover", {
    d("text-decoration", "underline"),
  }),
  regel(".sidebar .caption", {
    d("font-weight", "bold"),
    d("margin-top", "20px"),
  }),

  -- Dokumentenbereich
  kommentar("Dokumentenbereich"),
  regel(".document", {
    d("flex", "1"),
    d("background-color", "#fff"),
    d("padding", "20px"),
    d("border-radius", "5px"),
    d("box-shadow", "0 1px 3px rgba(0,0,0,0.1)"),
  }),
  regel({ ".document h1", ".document h2", ".document h3" }, {
    d("color", "#333"),
  }),
  regel(".document p", {
    d("line-height", "1.6"),
  }),
  regel(".document ul", {
    d("line-height", "1.6"),
  }),
  regel(".document a", {
    d("color", "#0066cc"),
    d("text-decoration", "none"),
  }),
  regel(".document a:hover", {
    d("text-decoration", "underline"),
  }),
  regel(".document .headerlink", {
    d("visibility", "hidden"),
    d("font-size", "0.8em"),
    d("margin-left", "5px"),
  }),
  regel({
    ".document h1:hover .headerlink",
    ".document h2:hover .headerlink",
    ".document h3:hover .headerlink",
  }, {
    d("visibility", "visible"),
  }),

  -- Suchbereich in der Sidebar
  kommentar("Suchbereich in der Sidebar"),
  regel(".sidebar .search", {
    d("margin-top", "20px"),
  }),
  regel('.sidebar .search input[type="text"]', {
    d("width", "100%"),
    d("padding", "8px"),
    d("margin-top", "5px"),
    d("box-sizing", "border-box"),
    d("border", "1px solid #ccc"),
    d("border-radius", "3px"),
  }),
  regel('.sidebar .search input[type="submit"]', {
    d("width", "100%"),
    d("padding", "8px"),
    d("margin-top", "10px"),
    d("background-color", "#0066cc"),
    d("color", "white"),
    d("border", "none"),
    d("border-radius", "3px"),
    d("cursor", "pointer"),
  }),
  regel('.sidebar .search input[type="submit"]:hover', {
    d("background-color", "#0052a3"),
  }),

  -- Footer-Bereich
  kommentar("Footer-Bereich"),
  regel(".footer-wrapper", {
    d("background-color", "#333"),
    d("color", "white"),
    d("padding", "20px 0"),
    d("margin-top", "40px"),
  }),
  regel(".footer", {
    d("max-width", "1200px"),
    d("margin", "0 auto"),
    d("padding", "0 20px"),
    d("display", "flex"),
    d("justify-content", "space-between"),
    d("align-items", "center"),
  }),
  regel(".footer a", {
    d("color", "white"),
    d("text-decoration", "none"),
  }),
  regel(".footer a:hover", {
    d("text-decoration", "underline"),
  }),

  -- Responsive Design
  kommentar("Responsive Design"),
  medien("(max-width: 768px)", {
    regel(".content-wrapper", {
      d("flex-direction", "column"),
    }),
    regel(".sidebar", {
      d("width", "100%"),
    }),
    regel(".header", {
      d("flex-direction", "column"),
      d("text-align", "center"),
    }),
    regel(".rel", {
      d("margin-top", "10px"),
    }),
  }),
}

-- ---------------------------------------------------------------------------
-- Ausgabe
-- ---------------------------------------------------------------------------

local ziel = (arg and arg[1]) or "index.css"
local inhalt = rendere(dokument)

local datei, fehler = io.open(ziel, "w")
if not datei then
  io.stderr:write("Fehler beim Oeffnen von " .. ziel .. ": " .. tostring(fehler) .. "\n")
  os.exit(1)
end

datei:write(inhalt)
datei:close()

print(string.format("%s geschrieben (%d Bytes)", ziel, #inhalt))
