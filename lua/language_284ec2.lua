#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "17b6c1635c6416bc869a5f6eedc999077b94cf4166f86aa99fa6b2cbfcecfebf", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "lua"}
-- language.css — portiert nach lua
-- Quelle: css, Projects@abstractions:css/language.css
-- Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

-- language.css — nach Lua portiert
-- Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html
-- auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html
-- Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

local PROVENANCE = 'abstraction-provenance: {"artifact_sha256": "b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634", "source_sha256": "0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6", "target_language": "css"}'

-- Deklaration (Eigenschaft/Wert) als geordnetes Paar
local function D(prop, value)
    return { prop, value }
end

-- Dokumentknoten
local function comment(text)
    return { kind = "comment", text = text }
end

local function rule(selector, decls)
    return { kind = "rule", selector = selector, decls = decls }
end

local function media(query, rules)
    return { kind = "media", query = query, rules = rules }
end

-- Serialisierung
local function render_decls(decls, indent)
    local lines = {}
    for _, d in ipairs(decls) do
        lines[#lines + 1] = indent .. d[1] .. ": " .. d[2] .. ";"
    end
    return table.concat(lines, "\n")
end

local function render_rule(r, indent)
    return indent .. r.selector .. " {\n"
        .. render_decls(r.decls, indent .. "    ") .. "\n"
        .. indent .. "}"
end

local function render_node(node, indent)
    if node.kind == "comment" then
        return indent .. "/* " .. node.text .. " */"
    elseif node.kind == "rule" then
        return render_rule(node, indent)
    elseif node.kind == "media" then
        local parts = {}
        for _, r in ipairs(node.rules) do
            parts[#parts + 1] = render_rule(r, indent .. "    ")
        end
        return indent .. "@media " .. node.query .. " {\n"
            .. table.concat(parts, "\n\n") .. "\n"
            .. indent .. "}"
    end
    error("unbekannter Knoten: " .. tostring(node.kind))
end

-- Struktur des Dokuments
local document = {
    comment("Base styles from HTML document"),

    rule("html", {
        D("scroll-padding-top", "60px"),
    }),

    rule("body", {
        D("font-family", "Arial, sans-serif"),
        D("margin", "0"),
        D("padding", "0"),
        D("background-color", "#fff"),
        D("color", "#333"),
    }),

    comment("Navigation styles"),

    rule(".navbar", {
        D("position", "fixed"),
        D("top", "0"),
        D("width", "100%"),
        D("background-color", "#333"),
        D("z-index", "1000"),
        D("display", "flex"),
        D("flex-wrap", "wrap"),
        D("align-items", "center"),
        D("justify-content", "space-between"),
    }),

    rule(".navbar-item", {
        D("padding", "0.5rem 1rem"),
    }),

    rule(".navbar-logo", {
        D("display", "flex"),
        D("align-items", "center"),
    }),

    rule(".navbar-logo img", {
        D("height", "38px"),
        D("width", "52.83px"),
    }),

    rule(".navbar-logo-tm", {
        D("font-size", "0.8rem"),
        D("margin-left", "0.5rem"),
        D("color", "#fff"),
    }),

    rule(".navbar-menu", {
        D("display", "flex"),
        D("flex-grow", "1"),
        D("justify-content", "space-between"),
    }),

    rule(".navbar-start, .navbar-end", {
        D("display", "flex"),
        D("align-items", "center"),
    }),

    rule(".navbar-dropdown", {
        D("background-color", "#333"),
        D("border-radius", "4px"),
        D("display", "none"),
        D("min-width", "160px"),
        D("position", "absolute"),
        D("z-index", "1"),
    }),

    rule(".navbar-dropdown.is-right", {
        D("right", "0"),
    }),

    rule(".navbar-dropdown.is-rounded", {
        D("border-radius", "4px"),
    }),

    rule(".navbar-link:hover + .navbar-dropdown,\n.navbar-dropdown:hover", {
        D("display", "block"),
    }),

    rule(".navbar-divider", {
        D("background-color", "#666"),
        D("border", "none"),
        D("height", "1px"),
        D("margin", "0.5rem 0"),
    }),

    rule(".navbar-item.has-dropdown", {
        D("position", "relative"),
    }),

    rule(".navbar-item.has-dropdown:hover .navbar-dropdown", {
        D("display", "block"),
    }),

    rule(".field.has-addons", {
        D("display", "flex"),
    }),

    rule(".control", {
        D("position", "relative"),
    }),

    rule(".input", {
        D("padding", "0.5rem"),
        D("border", "1px solid #ccc"),
        D("border-radius", "4px"),
    }),

    rule(".button", {
        D("padding", "0.5rem 1rem"),
        D("background-color", "#007bff"),
        D("color", "white"),
        D("border", "none"),
        D("border-radius", "4px"),
        D("cursor", "pointer"),
    }),

    rule(".button:hover", {
        D("background-color", "#0056b3"),
    }),

    comment("Modal styles"),

    rule(".modal", {
        D("display", "none"),
        D("position", "fixed"),
        D("z-index", "1001"),
        D("left", "0"),
        D("top", "0"),
        D("width", "100%"),
        D("height", "100%"),
        D("overflow", "auto"),
        D("background-color", "rgba(0,0,0,0.4)"),
    }),

    rule(".modal-background", {
        D("position", "fixed"),
        D("top", "0"),
        D("left", "0"),
        D("width", "100%"),
        D("height", "100%"),
        D("background-color", "rgba(0,0,0,0.4)"),
    }),

    rule(".modal-content", {
        D("background-color", "#fefefe"),
        D("margin", "15% auto"),
        D("padding", "20px"),
        D("border", "1px solid #888"),
        D("width", "80%"),
        D("max-width", "600px"),
        D("border-radius", "4px"),
    }),

    rule(".modal-close", {
        D("color", "#aaa"),
        D("float", "right"),
        D("font-size", "28px"),
        D("font-weight", "bold"),
        D("cursor", "pointer"),
    }),

    rule(".modal-close:hover,\n.modal-close:focus", {
        D("color", "black"),
    }),

    comment("Layout styles"),

    rule(".tile", {
        D("display", "flex"),
        D("flex-wrap", "wrap"),
    }),

    rule(".tile.is-ancestor", {
        D("margin", "0 -0.75rem"),
    }),

    rule(".tile.is-parent", {
        D("padding", "0.75rem"),
    }),

    rule(".tile.is-2", {
        D("flex", "none"),
        D("width", "16.66667%"),
    }),

    rule(".tile.is-hidden", {
        D("display", "none"),
    }),

    rule(".section", {
        D("padding", "3rem 0"),
    }),

    rule(".container", {
        D("max-width", "1200px"),
        D("margin", "0 auto"),
        D("padding", "0 1rem"),
    }),

    rule(".columns", {
        D("display", "flex"),
        D("flex-wrap", "wrap"),
    }),

    rule(".one-col", {
        D("width", "100%"),
    }),

    comment("Content styles"),

    rule(".page-header", {
        D("text-align", "center"),
        D("padding", "2rem 0"),
    }),

    rule(".page-title", {
        D("font-size", "2.5rem"),
        D("font-weight", "bold"),
        D("margin-bottom", "1rem"),
    }),

    rule(".page-subtitle", {
        D("font-size", "1.2rem"),
        D("color", "#666"),
    }),

    rule(".camelia", {
        D("display", "block"),
        D("margin", "2rem auto"),
        D("max-width", "300px"),
        D("height", "auto"),
    }),

    rule(".raku-h2", {
        D("font-size", "2rem"),
        D("margin", "2rem 0 1rem 0"),
        D("color", "#333"),
    }),

    rule(".raku-anchor", {
        D("text-decoration", "none"),
        D("color", "#007bff"),
        D("margin-left", "0.5rem"),
    }),

    rule(".raku-anchor:hover", {
        D("text-decoration", "underline"),
    }),

    comment("Footer styles"),

    rule(".footer", {
        D("background-color", "#f8f9fa"),
        D("padding", "2rem 0"),
        D("border-top", "1px solid #dee2e6"),
    }),

    rule(".level", {
        D("display", "flex"),
        D("justify-content", "space-between"),
        D("align-items", "center"),
    }),

    rule(".level-left, .level-right", {
        D("display", "flex"),
        D("align-items", "center"),
    }),

    rule(".level-item", {
        D("margin", "0 1rem"),
    }),

    comment("Toggle switches"),

    rule(".chyronToggle, .centreToggle", {
        D("display", "inline-block"),
        D("position", "relative"),
        D("width", "var(--switch-width, 8em)"),
        D("height", "2em"),
        D("background-color", "#ddd"),
        D("border-radius", "1em"),
        D("cursor", "pointer"),
    }),

    rule(".chyronToggle input, .centreToggle input", {
        D("opacity", "0"),
        D("width", "0"),
        D("height", "0"),
    }),

    rule(".chyronToggle .text, .centreToggle .text", {
        D("position", "absolute"),
        D("top", "50%"),
        D("left", "50%"),
        D("transform", "translate(-50%, -50%)"),
        D("font-size", "0.8rem"),
        D("font-weight", "bold"),
        D("color", "#333"),
    }),

    rule(".chyronToggle .on, .chyronToggle .off,\n.centreToggle .on, .centreToggle .off", {
        D("position", "absolute"),
        D("top", "50%"),
        D("transform", "translateY(-50%)"),
        D("font-size", "0.7rem"),
        D("color", "#666"),
    }),

    rule(".chyronToggle .on, .centreToggle .on", {
        D("left", "0.5em"),
    }),

    rule(".chyronToggle .off, .centreToggle .off", {
        D("right", "0.5em"),
    }),

    comment("Search styles"),

    rule(".autoComplete_options", {
        D("position", "relative"),
    }),

    rule(".ss-selected", {
        D("font-weight", "bold"),
        D("color", "#007bff"),
    }),

    rule(".options-search-controls", {
        D("display", "flex"),
        D("flex-direction", "column"),
        D("gap", "1rem"),
    }),

    comment("Edit button"),

    rule(".page-edit", {
        D("position", "absolute"),
        D("top", "1rem"),
        D("right", "1rem"),
        D("z-index", "100"),
    }),

    rule(".page-edit-button", {
        D("background-color", "#007bff"),
        D("color", "white"),
        D("border", "none"),
        D("border-radius", "4px"),
        D("padding", "0.5rem"),
        D("cursor", "pointer"),
        D("text-decoration", "none"),
        D("display", "inline-block"),
    }),

    rule(".page-edit-button:hover", {
        D("background-color", "#0056b3"),
    }),

    rule(".icon", {
        D("display", "inline-block"),
    }),

    comment("Responsive adjustments"),

    media("screen and (max-width: 768px)", {
        rule(".navbar-menu", {
            D("flex-direction", "column"),
        }),
        rule(".navbar-start, .navbar-end", {
            D("flex-direction", "column"),
            D("align-items", "flex-start"),
        }),
        rule(".tile.is-2", {
            D("width", "100%"),
        }),
    }),
}

local function render_document(nodes)
    local parts = {}
    for _, node in ipairs(nodes) do
        parts[#parts + 1] = render_node(node, "")
    end
    return "/* " .. PROVENANCE .. " */\n\n" .. table.concat(parts, "\n\n") .. "\n"
end

local target = (arg and arg[1]) or "language.css"
local fh, err = io.open(target, "w")
if not fh then
    io.stderr:write("Fehler: " .. tostring(err) .. "\n")
    os.exit(1)
end
fh:write(render_document(document))
fh:close()
