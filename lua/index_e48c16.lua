#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "acca9306974893cf70f43e9c12d3bc153102e9e0ceffff0d9dbd3b504824ad0f", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "lua"}
-- index.html — portiert nach lua
-- Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html
-- auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html
-- Erzeugt: 2026-12-17 durch ABSTRACTIONS_MANAGER.py

-- index_html.lua
-- Erzeugt die Eggdrop-1.10.1-Dokumentations-Startseite (index.html)
-- als strukturiertes HTML und schreibt sie in die per Argument
-- uebergebene Zieldatei.

local USAGE = "Verwendung: lua index_html.lua <zieldatei.html>"

----------------------------------------------------------------------
-- Kleiner HTML-Baumgenerator
----------------------------------------------------------------------

-- Elemente ohne schliessenden Tag (HTML-Void-Elemente)
local VOID_TAGS = {
  meta = true, link = true, input = true,
  br = true, hr = true, img = true,
}

-- Text-Knoten
local function T(text)
  return { _text = text }
end

-- Roh-Text (bereits fertiges HTML, z. B. Entities), wird unveraendert
-- ausgegeben
local function RAW(html)
  return { _raw = html }
end

-- Element-Knoten: elem("div", { class = "x" }, kind1, kind2, ...)
local function elem(tag, attrs, ...)
  local node = { _tag = tag, _attrs = attrs or {}, _children = {} }
  for i = 1, select("#", ...) do
    local child = select(i, ...)
    if child ~= nil then
      node._children[#node._children + 1] = child
    end
  end
  return node
end

-- Attributwerte HTML-gerecht maskieren
local function escape_attr(value)
  local s = tostring(value)
  s = s:gsub("&", "&amp;")
  s = s:gsub('"', "&quot;")
  s = s:gsub("<", "&lt;")
  s = s:gsub(">", "&gt;")
  return s
end

-- Text maskieren (Entities wie &#8212; bleiben unangetastet, da kein
-- '&' mehr vorkommt, nachdem &amp; gesetzt wurde)
local function escape_text(text)
  local s = tostring(text)
  s = s:gsub("&", "&amp;")
  s = s:gsub("<", "&lt;")
  s = s:gsub(">", "&gt;")
  return s
end

-- Attributliste in definierter Reihenfolge serialisieren
local function render_attrs(node)
  local parts = {}
  local keys = {}
  for k in pairs(node._attrs) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b)
    -- id und class zuerst, Rest alphabetisch -> stabiles Ergebnis
    local order = { id = 1, class = 2 }
    local oa, ob = order[a] or 3, order[b] or 3
    if oa ~= ob then return oa < ob end
    return a < b
  end)
  for _, k in ipairs(keys) do
    parts[#parts + 1] = string.format('%s="%s"', k, escape_attr(node._attrs[k]))
  end
  return table.concat(parts, " ")
end

-- Kompletten Baum in eine Liste von Zeilen serialisieren
local function serialize(node, lines, depth)
  local indent = string.rep("  ", depth)

  if type(node) ~= "table" then
    lines[#lines + 1] = indent .. escape_text(node)
    return
  end

  if node._text ~= nil then
    lines[#lines + 1] = indent .. escape_text(node._text)
    return
  end

  if node._raw ~= nil then
    lines[#lines + 1] = indent .. node._raw
    return
  end

  local attrs = render_attrs(node)
  local open = "<" .. node._tag
  if attrs ~= "" then open = open .. " " .. attrs end

  if VOID_TAGS[node._tag] then
    lines[#lines + 1] = indent .. open .. " />"
    return
  end

  if #node._children == 0 then
    lines[#lines + 1] = indent .. open .. "></" .. node._tag .. ">"
    return
  end

  lines[#lines + 1] = indent .. open .. ">"
  for _, child in ipairs(node._children) do
    serialize(child, lines, depth + 1)
  end
  lines[#lines + 1] = indent .. "</" .. node._tag .. ">"
end

local function render_document(node)
  local lines = {}
  serialize(node, lines, 0)
  return table.concat(lines, "\n") .. "\n"
end

----------------------------------------------------------------------
-- Wiederverwendbare Bauste
