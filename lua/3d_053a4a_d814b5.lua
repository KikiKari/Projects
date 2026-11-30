#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "06097dbbe0a0c7994f5198880dc2c1ecf627546bfa3154edf41d311bf5ed928d", "source_sha256": "d814b5fa581b3080572e19531ba742ecaaed31a441357b0bd0b5136aaeffef55", "target_language": "lua"}
-- 3d_053a4a.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/3d_053a4a.css
-- Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

local function write_css(filename)
  local css = {
    ":root{",
    "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;",
    "  --ac:#b45309; --buehne:#0e1420; --buehne-line:#1d2739;",
    "  color-scheme: light;",
    "}",
    "@media (prefers-color-scheme: dark){",
    "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;",
    "         color-scheme: dark; }",
    "}",
    "*{box-sizing:border-box}",
    "body{margin:0;background:var(--bg);color:var(--text);",
    "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}",
    ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}",
    ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;",
    "         color:var(--ac);margin:0 0 10px}",
    "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}",
    ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}",
    ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}",
    "@media (max-width:880px){ .raster{grid-template-columns:1fr} }",
    ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;",
    "        min-height:520px;aspect-ratio:16/11}",
    ".buehne canvas{display:block;width:100%;height:100%}",
    ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}",
    "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;",
    "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}",
    "button:hover{border-color:var(--ac)}",
    "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}",
    ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}",
    ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;",
    "          color:var(--muted);margin:0 0 12px}",
    ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}",
    ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}",
    ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}",
    ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;",
    "         color:var(--muted);margin:0 0 3px}",
    ".feld dd{margin:0;font-weight:650}",
    ".blaettern{display:flex;gap:8px;margin-top:16px}",
    ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}",
    ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}",
    ".legende span{display:inline-flex;align-items:center;gap:9px}",
    ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}",
    ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}",
    ".fehler{padding:40px;text-align:center;color:var(--muted)}",
    "a{color:var(--ac)}",
  }

  local file = io.open(filename, "w")
  if not file then
    error("Could not open file for writing: " .. filename)
  end
  
  file:write("/* abstraction-provenance: {\"artifact_sha256\": \"39cdf1facfd3e19cbdc0a91042ca5c2d9248515a0591722e7c3e16b8d47a2712\", \"source_sha256\": \"053a4a25365c46b29ec10a81cfe903f6e9ea862724535da32839a93d5c3823f8\", \"target_language\": \"css\"} */\n")
  file:write("/* 3d.html — portiert nach css */\n")
  file:write("/* Quelle: html, Projects@python-hardener:public/3d.html */\n")
  file:write("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n")
  
  for _, line in ipairs(css) do
    file:write(line .. "\n")
  end
  
  file:close()
end

if #arg ~= 1 then
  print("Usage: " .. arg[0] .. " <output-file>")
  os.exit(1)
end

write_css(arg[1])
