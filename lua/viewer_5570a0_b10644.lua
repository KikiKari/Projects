#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "8453b9e0b39bd45ed616c2b1f7eea54e5b90c96f1dc9268f02ddd3bed2f041ee", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "lua"}
-- viewer_5570a0.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/viewer_5570a0.css
-- Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

-- CSS Generator for viewer_5570a0.css
-- Erzeugt die CSS-Datei strukturiert statt als String-Literal

local function write_css(output_path)
  local out = io.open(output_path, "w")
  if not out then
    error("Cannot open " .. output_path .. " for writing")
  end

  local function w(s) out:write(s) end
  local function wl(s) out:write(s .. "\n") end

  -- Helper: write a rule set
  local function rule(selector, declarations)
    w(selector .. "{\n")
    for prop, val in pairs(declarations) do
      w("  " .. prop .. ":" .. val .. ";\n")
    end
    w("}\n\n")
  end

  -- Helper: write a media query block
  local function media(query, fn)
    w("@media " .. query .. "{\n")
    fn()
    w("}\n\n")
  end

  -- Helper: write keyframes
  local function keyframes(name, frames)
    w("@keyframes " .. name .. "{\n")
    for pct, decls in pairs(frames) do
      w(pct .. "{\n")
      for prop, val in pairs(decls) do
        w("  " .. prop .. ":" .. val .. ";\n")
      end
      w("}\n")
    end
    w("}\n\n")
  end

  -- :root custom properties
  rule(":root", {
    ["--bg"] = "#0f1115",
    ["--card"] = "#171a21",
    ["--line"] = "#262b36",
    ["--text"] = "#f2f4f8",
    ["--muted"] = "#9aa3b2",
    ["--tt"] = "#fe2c55",
    ["--ok"] = "#22c55e",
    ["--warn"] = "#f59e0b",
    ["color-scheme"] = "dark",
  })

  -- Light color scheme media query
  media("(prefers-color-scheme: light)", function()
    rule(":root", {
      ["--bg"] = "#f6f7f9",
      ["--card"] = "#fff",
      ["--line"] = "#e3e6ea",
      ["--text"] = "#16191d",
      ["--muted"] = "#6b7280",
    })
  end)

  -- Universal selector
  rule("*", {
    ["box-sizing"] = "border-box",
  })

  -- body
  rule("body", {
    ["margin"] = "0",
    ["background"] = "var(--bg)",
    ["color"] = "var(--text)",
    ["font"] = '15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif',
  })

  -- .wrap
  rule(".wrap", {
    ["max-width"] = "1180px",
    ["margin"] = "0 auto",
    ["padding"] = "16px",
  })

  -- header
  rule("header", {
    ["display"] = "flex",
    ["gap"] = "12px",
    ["align-items"] = "center",
    ["flex-wrap"] = "wrap",
    ["margin-bottom"] = "12px",
  })

  -- h1
  rule("h1", {
    ["font-size"] = "17px",
    ["margin"] = "0",
    ["font-weight"] = "650",
  })

  -- .badge
  rule(".badge", {
    ["display"] = "inline-flex",
    ["align-items"] = "center",
    ["gap"] = "6px",
    ["font-size"] = "11.5px",
    ["font-weight"] = "700",
    ["padding"] = "3px 10px",
    ["border-radius"] = "99px",
    ["background"] = "#2a2f3a",
    ["color"] = "var(--muted)",
  })

  -- .badge.live
  rule(".badge.live", {
    ["background"] = "var(--tt)",
    ["color"] = "#fff",
  })

  -- .badge .dot
  rule(".badge .dot", {
    ["width"] = "6px",
    ["height"] = "6px",
    ["border-radius"] = "50%",
    ["background"] = "currentColor",
  })

  -- .badge.live .dot
  rule(".badge.live .dot", {
    ["animation"] = "pulse 1.6s infinite",
  })

  -- input, select, button (grouped)
  rule("input,select,button", {
    ["font"] = "inherit",
    ["border-radius"] = "8px",
    ["border"] = "1px solid var(--line)",
    ["background"] = "var(--card)",
    ["color"] = "var(--text)",
    ["padding"] = "9px 12px",
  })

  -- input
  rule("input", {
    ["min-width"] = "220px",
  })

  -- button
  rule("button", {
    ["cursor"] = "pointer",
    ["font-weight"] = "600",
  })

  -- button.primary
  rule("button.primary", {
    ["background"] = "var(--tt)",
    ["border-color"] = "var(--tt)",
    ["color"] = "#fff",
  })

  -- .row
  rule(".row", {
    ["display"] = "flex",
    ["gap"] = "8px",
    ["flex-wrap"] = "wrap",
    ["align-items"] = "center",
    ["margin-bottom"] = "10px",
  })

  -- .grid
  rule(".grid", {
    ["display"] = "grid",
    ["grid-template-columns"] = "minmax(0,2fr) minmax(280px,1fr)",
    ["gap"] = "14px",
  })

  -- Media query for grid responsive
  media("(max-width:900px)", function()
    rule(".grid", {
      ["grid-template-columns"] = "1fr",
    })
  end)

  -- .card
  rule(".card", {
    ["background"] = "var(--card)",
    ["border"] = "1px solid var(--line)",
    ["border-radius"] = "12px",
    ["padding"] = "14px",
  })

  -- .player
  rule(".player", {
    ["position"] = "relative",
    ["width"] = "100%",
    ["aspect-ratio"] = "9/16",
    ["max-height"] = "80vh",
    ["background"] = "#000",
    ["border-radius"] = "12px",
    ["overflow"] = "hidden",
    ["border"] = "1px solid var(--line)",
  })

  -- .player iframe
  rule(".player iframe", {
    ["position"] = "absolute",
    ["inset"] = "0",
    ["width"] = "100%",
    ["height"] = "100%",
    ["border"] = "0",
  })

  -- .ph
  rule(".ph", {
    ["position"] = "absolute",
    ["inset"] = "0",
    ["display"] = "flex",
    ["flex-direction"] = "column",
    ["gap"] = "10px",
    ["align-items"] = "center",
    ["justify-content"] = "center",
    ["color"] = "var(--muted)",
    ["text-align"] = "center",
    ["padding"] = "26px",
  })

  -- h2
  rule("h2", {
    ["font-size"] = "11.5px",
    ["text-transform"] = "uppercase",
    ["letter-spacing"] = ".05em",
    ["color"] = "var(--muted)",
    ["margin"] = "0 0 8px",
    ["font-weight"] = "650",
  })

  -- .meta
  rule(".meta", {
    ["color"] = "var(--muted)",
    ["font-size"] = "13px",
  })

  -- .strong
  rule(".strong", {
    ["color"] = "var(--text)",
    ["font-weight"] = "600",
  })

  -- .stream
  rule(".stream", {
    ["display"] = "flex",
    ["gap"] = "10px",
    ["padding"] = "6px 0",
    ["border-bottom"] = "1px solid var(--line)",
    ["font-size"] = "13px",
  })

  -- .stream:last-child
  rule(".stream:last-child", {
    ["border-bottom"] = "0",
  })

  -- .stream .when
  rule(".stream .when", {
    ["color"] = "var(--muted)",
    ["white-space"] = "nowrap",
    ["font-variant-numeric"] = "tabular-nums",
  })

  -- .stream .t
  rule(".stream .t", {
    ["flex"] = "1",
    ["min-width"] = "0",
    ["overflow"] = "hidden",
    ["text-overflow"] = "ellipsis",
    ["white-space"] = "nowrap",
  })

  -- .stream.now
  rule(".stream.now", {
    ["color"] = "var(--tt)",
    ["font-weight"] = "650",
  })

  -- .hint
  rule(".hint", {
    ["font-size"] = "12.5px",
    ["color"] = "var(--muted)",
    ["line-height"] = "1.45",
    ["margin-top"] = "10px",
  })

  -- a
  rule("a", {
    ["color"] = "var(--tt)",
  })

  -- a:hover
  rule("a:hover", {
    ["text-decoration"] = "underline",
  })

  -- code
  rule("code", {
    ["background"] = "rgba(127,127,127,.15)",
    ["padding"] = "1px 5px",
    ["border-radius"] = "4px",
    ["font-size"] = "12.5px",
    ["font-family"] = "ui-monospace,SFMono-Regular,Menlo,monospace",
  })

  -- Keyframes pulse
  keyframes("pulse", {
    ["0%,100%"] = { opacity = "1" },
    ["50%"] = { opacity = ".25" },
  })

  out:close()
end

-- Main
local args = arg or {}
local output_file = args[1] or "viewer_5570a0.css"
write_css(output_file)
print("Generated " .. output_file)
