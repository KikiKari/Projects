#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "a90ffdd0a3e4b018782ef6c7b7cad780df2ea61710e75d2ee7a4e4f15bbe288a", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "lua"}
-- 3d_6d5dca.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/3d_6d5dca.css
-- Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py

local function generate_css()
    local css = {}

    -- Root variables
    table.insert(css, ":root{")
    table.insert(css, "  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;")
    table.insert(css, "  --ac:#fe2c55; --buehne:#0e1420; --buehne-line:#1d2739;")
    table.insert(css, "  color-scheme: light;")
    table.insert(css, "}")

    -- Dark mode media query
    table.insert(css, "@media (prefers-color-scheme: dark){")
    table.insert(css, "  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;")
    table.insert(css, "         color-scheme: dark; }")
    table.insert(css, "}")

    -- Universal selector
    table.insert(css, "*{box-sizing:border-box}")

    -- Body styles
    table.insert(css, "body{margin:0;background:var(--bg);color:var(--text);")
    table.insert(css, "     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}")

    -- Wrap container
    table.insert(css, ".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}")

    -- Technik heading
    table.insert(css, ".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;")
    table.insert(css, "         color:var(--ac);margin:0 0 10px}")

    -- Main heading
    table.insert(css, "h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}")

    -- Lede text
    table.insert(css, ".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}")

    -- Grid layout
    table.insert(css, ".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}")

    -- Responsive grid
    table.insert(css, "@media (max-width:880px){ .raster{grid-template-columns:1fr} }")

    -- Stage section
    table.insert(css, ".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;")
    table.insert(css, "        min-height:520px;aspect-ratio:16/11}")

    -- Canvas in stage
    table.insert(css, ".buehne canvas{display:block;width:100%;height:100%}")

    -- Buttons container
    table.insert(css, ".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}")

    -- Button styles
    table.insert(css, "button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;")
    table.insert(css, "       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}")
    table.insert(css, "button:hover{border-color:var(--ac)}")
    table.insert(css, "button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}")

    -- Card styles
    table.insert(css, ".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}")
    table.insert(css, ".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;")
    table.insert(css, "          color:var(--muted);margin:0 0 12px}")
    table.insert(css, ".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}")
    table.insert(css, ".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}")

    -- Field styles
    table.insert(css, ".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}")
    table.insert(css, ".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;")
    table.insert(css, "         color:var(--muted);margin:0 0 3px}")
    table.insert(css, ".feld dd{margin:0;font-weight:650}")

    -- Pagination buttons
    table.insert(css, ".blaettern{display:flex;gap:8px;margin-top:16px}")
    table.insert(css, ".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}")

    -- Legend styles
    table.insert(css, ".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}")
    table.insert(css, ".legende span{display:inline-flex;align-items:center;gap:9px}")

    -- Line element
    table.insert(css, ".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}")

    -- Footer
    table.insert(css, ".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}")

    -- Error message
    table.insert(css, ".fehler{padding:40px;text-align:center;color:var(--muted)}")

    -- Link styles
    table.insert(css, "a{color:var(--ac)}")

    return table.concat(css, "\n")
end

local function write_css_to_file(filename)
    local file = io.open(filename, "w")
    if not file then
        error("Could not open file for writing: " .. filename)
    end
    
    file:write(generate_css())
    file:close()
end

-- Main execution
if #arg ~= 1 then
    print("Usage: " .. arg[0] .. " <output_filename>")
    os.exit(1)
end

write_css_to_file(arg[1])
