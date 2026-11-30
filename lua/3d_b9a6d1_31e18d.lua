#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "13dc7315a658ec034483578aa1af61bbe46c52b0aa316eb923f20191049f4f93", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "lua"}
-- 3d_b9a6d1.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
-- Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

local function generate_css()
    local css = {}

    local function append(...)
        table.insert(css, table.concat({...}, ""))
    end

    -- Root variables
    append(":root{\n")
    append("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n")
    append("  --ac:#f5654a; --buehne:#0e1420; --buehne-line:#1d2739;\n")
    append("  color-scheme: light;\n")
    append("}\n\n")

    -- Dark mode media query
    append("@media (prefers-color-scheme: dark){\n")
    append("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n")
    append("         color-scheme: dark; }\n")
    append("}\n\n")

    -- Universal selector
    append("*{box-sizing:border-box}\n\n")

    -- Body styles
    append("body{margin:0;background:var(--bg);color:var(--text);\n")
    append("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n\n")

    -- Wrap container
    append(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n\n")

    -- Technik heading
    append(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n")
    append("         color:var(--ac);margin:0 0 10px}\n\n")

    -- Main heading
    append("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n\n")

    -- Lede text
    append(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n\n")

    -- Grid layout
    append(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n\n")

    -- Responsive grid
    append("@media (max-width:880px){ \n")
    append("  .raster{grid-template-columns:1fr} \n")
    append("}\n\n")

    -- Stage area
    append(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n")
    append("        min-height:520px;aspect-ratio:16/11}\n\n")

    -- Canvas in stage
    append(".buehne canvas{display:block;width:100%;height:100%}\n\n")

    -- Buttons container
    append(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n\n")

    -- Button styles
    append("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n")
    append("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n\n")

    append("button:hover{border-color:var(--ac)}\n\n")

    append("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n\n")

    -- Card component
    append(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n\n")

    append(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n")
    append("          color:var(--muted);margin:0 0 12px}\n\n")

    append(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n\n")

    append(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n\n")

    -- Field definitions
    append(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n\n")

    append(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n")
    append("         color:var(--muted);margin:0 0 3px}\n\n")

    append(".feld dd{margin:0;font-weight:650}\n\n")

    -- Pagination controls
    append(".blaettern{display:flex;gap:8px;margin-top:16px}\n\n")

    append(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n\n")

    -- Legend section
    append(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n\n")

    append(".legende span{display:inline-flex;align-items:center;gap:9px}\n\n")

    -- Line element for legend
    append(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n\n")

    -- Footer
    append(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n\n")

    -- Error state
    append(".fehler{padding:40px;text-align:center;color:var(--muted)}\n\n")

    -- Link styling
    append("a{color:var(--ac)}\n")

    return table.concat(css, "")
end

-- Main execution
local filename = arg[1]
if not filename then
    print("Bitte geben Sie einen Dateinamen an")
    os.exit(1)
end

local file = io.open(filename, "w")
if not file then
    print("Fehler beim Öffnen der Datei: " .. filename)
    os.exit(1)
end

file:write(generate_css())
file:close()

print("CSS erfolgreich in " .. filename .. " geschrieben")
