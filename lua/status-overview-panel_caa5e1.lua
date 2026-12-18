#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "005523f9802fb8293fe207316f04785c1c86348b27bd2ceeca8d61c9ffcb7f83", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "lua"}
-- status-overview-panel.css — portiert nach lua
-- Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
-- Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

local function rule(selector, declarations)
  local parts = {}
  for _, declaration in ipairs(declarations) do
    parts[#parts + 1] = declaration[1] .. ":" .. declaration[2]
  end
  return selector .. " { " .. table.concat(parts, "; ") .. "; }"
end

local groups = {
  {
    rule(".overview-row", {
      {"display", "grid"},
      {"grid-template-columns", "24px minmax(0,1fr) 11px 22px auto"},
      {"gap", "7px"},
      {"align-items", "center"},
      {"margin", "6px 0"},
    }),
    rule(".overview-row input", {
      {"min-width", "0"},
      {"width", "100%"},
    }),
    rule(".overview-state", {
      {"width", "11px"},
      {"height", "11px"},
      {"border-radius", "50%"},
      {"background", "#888"},
    }),
    rule(".overview-state.online", {
      {"background", "var(--good)"},
      {"box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)"},
    }),
    rule(".overview-state.offline", {
      {"background", "var(--bad)"},
      {"box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"},
    }),
    rule(".overview-state.checking", {
      {"background", "var(--warn)"},
    }),
    rule(".overview-state.error", {
      {"background", "#e6c200"},
    }),
    rule(".overview-count", {
      {"font-size", "11px"},
      {"text-align", "center"},
      {"font-variant-numeric", "tabular-nums"},
    }),
    rule(".overview-actions", {
      {"display", "grid"},
      {"grid-template-columns", "44px repeat(2,minmax(0,1fr))"},
      {"gap", "6px"},
      {"align-items", "stretch"},
    }),
    rule(".overview-actions button", {
      {"min-width", "0"},
      {"padding", "8px 2px"},
      {"font-size", "11px"},
      {"white-space", "nowrap"},
    }),
  },
  {
    rule("#overview-rows", {
      {"display", "flex"},
      {"flex-direction", "column"},
    }),
    rule(".monitor-settings > label:not(.option-row)", {
      {"display", "block"},
      {"margin", "12px 0"},
    }),
    rule(".monitor-settings .option-row input", {
      {"appearance", "auto"},
      {"width", "13px"},
      {"height", "13px"},
      {"min-width", "13px"},
      {"background", "none"},
    }),
    rule(".overview-link", {
      {"padding", "8px 0"},
      {"border-bottom", "1px solid #bbb"},
      {"overflow-wrap", "anywhere"},
    }),
    rule(".overview-link p", {
      {"margin", "4px 0"},
    }),
  },
  {
    rule(".overview-row .overview-retry", {
      {"width", "24px"},
      {"min-width", "24px"},
      {"height", "26px"},
      {"min-height", "26px"},
      {"padding", "0"},
      {"background-image", "var(--icon-reset)"},
      {"background-size", "20px"},
      {"background-position", "center"},
      {"background-repeat", "no-repeat"},
    }),
  },
  {
    rule(".top-setting input", {
      {"appearance", "auto"},
      {"-webkit-appearance", "checkbox"},
      {"width", "13px"},
      {"height", "13px"},
      {"min-width", "13px"},
      {"background", "none"},
    }),
  },
  {
    rule(".overview-visually-hidden", {
      {"position", "absolute"},
      {"width", "1px"},
      {"height", "1px"},
      {"padding", "0"},
      {"margin", "-1px"},
      {"overflow", "hidden"},
      {"clip", "rect(0,0,0,0)"},
      {"white-space", "nowrap"},
      {"border", "0"},
    }),
    rule(".overview-row[hidden]", {
      {"display", "none"},
    }),
  },
}

local chunks = {}
for _, group in ipairs(groups) do
  chunks[#chunks + 1] = table.concat(group, "\n")
end
local css = table.concat(chunks, "\n\n") .. "\n"

local path = arg[1]
if not path then
  io.stderr:write("Usage: " .. (arg[0] or "status-overview-panel.lua") .. " <output-file>\n")
  os.exit(1)
end

local file, err = io.open(path, "w")
if not file then
  io.stderr:write("Cannot open " .. path .. ": " .. tostring(err) .. "\n")
  os.exit(1)
end

file:write(css)
file:close()
