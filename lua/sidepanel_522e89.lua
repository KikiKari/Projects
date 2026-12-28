#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "89d4fdbc7f5b82697e1a71e9f153e37c14cdcf6496b586ef5d88c072a708ee99", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "lua"}
-- sidepanel.css — portiert nach lua
-- Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
-- Erzeugt: 2026-12-28 durch ABSTRACTIONS_MANAGER.py

local function rule(selector, ...)
    local declarations = { ... }
    assert(#declarations % 2 == 0, "declarations must be property/value pairs")
    return { kind = "rule", selector = selector, declarations = declarations }
end

local function media(query, rules)
    return { kind = "media", query = query, rules = rules }
end

local document = {
    rule(":root",
        "color-scheme", "light dark",
        "font-family", 'Inter, "Segoe UI", system-ui, sans-serif',
        "--accent", "#fe2c55",
        "--accent-dark", "#d91f46",
        "--surface", "color-mix(in srgb, Canvas 94%, CanvasText 6%)",
        "--border", "color-mix(in srgb, CanvasText 18%, transparent)",
        "--muted", "color-mix(in srgb, CanvasText 65%, transparent)",
        "--good", "#147d45",
        "--warn", "#a65f00",
        "--bad", "#b42318"
    ),
    rule("*", "box-sizing", "border-box"),
    rule("body", "margin", "0", "background", "Canvas", "color", "CanvasText", "min-width", "300px"),
    rule("header",
        "padding", "11px 18px",
        "background", "linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas)",
        "border-bottom", "1px solid var(--border)"
    ),
    rule("h2", "margin", "0", "font-size", "15px"),
    rule("main", "padding", "14px", "display", "grid", "grid-template-columns", "minmax(0, 1fr)", "gap", "12px"),
    rule("section",
        "min-width", "0",
        "padding", "14px",
        "background", "var(--surface)",
        "border", "1px solid var(--border)",
        "border-radius", "13px",
        "box-shadow", "0 5px 20px color-mix(in srgb, CanvasText 6%, transparent)"
    ),
    rule(".section-title, .button-row", "display", "flex", "align-items", "center", "justify-content", "space-between", "gap", "8px"),
    rule(".section-title", "min-width", "0", "flex-wrap", "wrap"),
    rule(".title-actions",
        "display", "flex",
        "min-width", "0",
        "max-width", "100%",
        "align-items", "center",
        "justify-content", "flex-end",
        "flex-wrap", "wrap",
        "gap", "6px"
    ),
    rule(".status-led",
        "width", "11px",
        "height", "11px",
        "flex", "0 0 11px",
        "border-radius", "50%",
        "background", "var(--bad)",
        "box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"
    ),
    rule(".status-led.on",
        "background", "var(--good)",
        "box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent)"
    ),
    rule(".status-led.off", "background", "var(--bad)"),
    rule(".button-row", "justify-content", "flex-start", "flex-wrap", "wrap", "margin-top", "10px"),
    rule("button", "border", "0", "border-radius", "9px", "padding", "9px 11px", "font", "inherit", "font-size", "12px", "font-weight", "700", "cursor", "pointer"),
    rule("button:disabled", "cursor", "not-allowed", "opacity", ".55"),
    rule(".compact", "padding", "7px 9px"),
    rule(".settings-button", "min-width", "34px", "font-size", "17px", "line-height", "1"),
    rule(".primary", "color", "white", "background", "var(--accent)"),
    rule(".primary:hover", "background", "var(--accent-dark)"),
    rule(".secondary", "color", "CanvasText", "background", "color-mix(in srgb, CanvasText 9%, Canvas)", "border", "1px solid var(--border)"),
    rule(".ghost", "color", "var(--muted)", "background", "transparent"),
    rule(".danger-outline", "color", "var(--bad)", "border-color", "color-mix(in srgb, var(--bad) 45%, transparent)"),
    rule("#enable-captions", "width", "100%", "margin-top", "11px"),
    rule(".muted", "color", "var(--muted)"),
    rule(".small", "font-size", "12px", "line-height", "1.45"),
    rule("#page-title", "margin", "0", "font-size", "12px", "white-space", "nowrap", "overflow", "hidden", "text-overflow", "ellipsis"),
    rule(".status-grid", "display", "grid", "grid-template-columns", "1fr 1fr", "gap", "7px", "margin-top", "11px"),
    rule(".status", "padding", "9px", "border", "1px solid var(--border)", "border-radius", "9px", "background", "Canvas"),
    rule(".status-label", "display", "block", "color", "var(--muted)", "font-size", "10px", "text-transform", "uppercase", "letter-spacing", ".06em"),
    rule(".status-value", "display", "block", "margin-top", "3px", "font-size", "12px", "font-weight", "750"),
    rule(".good .status-value", "color", "var(--good)"),
    rule(".warn .status-value", "color", "var(--warn)"),
    rule(".bad .status-value", "color", "var(--bad)"),
    rule(".count", "min-width", "25px", "padding", "3px 7px", "border-radius", "999px", "background", "color-mix(in srgb, var(--accent) 15%, Canvas)", "color", "var(--accent)", "text-align", "center", "font-size", "11px", "font-weight", "800"),
    rule(".count-button", "border", "1px solid color-mix(in srgb, var(--accent) 30%, transparent)", "cursor", "pointer"),
    rule(".count-button:hover, .count-button:focus-visible", "background", "color-mix(in srgb, var(--accent) 25%, Canvas)"),
    rule(".live-indicator", "padding", "3px 7px", "border-radius", "999px", "background", "color-mix(in srgb, var(--muted) 15%, Canvas)", "color", "var(--muted)", "font-size", "10px", "font-weight", "800", "text-transform", "uppercase"),
    rule(".live-indicator.active", "background", "color-mix(in srgb, var(--good) 16%, Canvas)", "color", "var(--good)"),
    rule(".stats-grid .status-value", "font-size", "16px", "font-variant-numeric", "tabular-nums"),
    rule(".chat-list", "display", "grid", "gap", "6px", "margin-top", "11px"),
    rule(".chat-list.empty", "color", "var(--muted)", "font-size", "12px"),
    rule(".chat-line", "margin", "0", "padding", "7px 8px", "border-left", "3px solid color-mix(in srgb, var(--accent) 45%, var(--border))", "border-radius", "6px", "background", "Canvas", "font-size", "12px", "line-height", "1.4", "overflow-wrap", "anywhere"),
    rule(".chat-author", "font-weight", "800"),
    rule(".player-controls", "display", "grid", "grid-template-columns", "repeat(2, minmax(0, 1fr))", "gap", "7px", "margin-top", "11px"),
    rule(".player-controls button", "width", "100%"),
    rule(".player-time", "font-size", "13px", "font-weight", "800", "font-variant-numeric", "tabular-nums"),
    rule(".audio-controls", "display", "grid", "gap", "7px", "margin-top", "12px", "padding-top", "11px", "border-top", "1px solid var(--border)"),
    rule(".control-label, .audio-meter-row", "display", "flex", "align-items", "center", "justify-content", "space-between", "gap", "8px", "font-size", "11px"),
    rule(".control-label output, .audio-meter-row strong", "font-variant-numeric", "tabular-nums"),
    rule('input[type="range"]', "width", "100%", "accent-color", "var(--accent)"),
    rule(".settings-grid", "display", "grid", "gap", "7px", "margin-top", "10px"),
    rule(".settings-grid label", "display", "grid", "gap", "4px", "color", "var(--muted)", "font-size", "10px"),
    rule(".settings-grid label[hidden]", "display", "none"),
    rule('input[type="url"], input[type="text"], input[type="password"], input[type="number"], select', "width", "100%", "min-width", "0", "padding", "7px 8px", "border", "1px solid var(--border)", "border-radius", "7px", "background", "Canvas", "color", "CanvasText", "font", "inherit", "font-size", "11px"),
    rule(".top-chatters", "display", "grid", "gap", "6px", "margin-top", "8px"),
    rule(".top-chatters.empty", "color", "var(--muted)", "font-size", "12px"),
    rule(".top-chatters-actions", "display", "flex", "justify-content", "flex-end", "gap", "9px", "margin-top", "7px"),
    rule(".top-chatters-actions[hidden]", "display", "none"),
    rule(".top-chatter-link", "padding", "0", "color", "var(--accent)", "background", "transparent", "border", "0", "border-radius", "0", "font-weight", "700"),
    rule(".top-chatter-link:hover", "text-decoration", "underline"),
    rule(".chatter-row", "display", "grid", "grid-template-columns", "minmax(0, 1fr) auto auto", "align-items", "center", "gap", "7px", "padding", "7px 8px", "border", "1px solid var(--border)", "border-radius", "8px", "background", "Canvas"),
    rule(".chatter-name", "min-width", "0", "overflow", "hidden", "text-overflow", "ellipsis", "white-space", "nowrap", "font-size", "11px", "font-weight", "800"),
    rule(".chatter-metrics", "color", "var(--muted)", "font-size", "10px", "white-space", "nowrap"),
    rule(".mute-toggle", "display", "flex", "align-items", "center", "gap", "4px", "color", "var(--muted)", "font-size", "10px"),
    rule("#recognize-song", "width", "100%", "margin-top", "10px"),
    rule(".song-result", "margin-top", "9px", "padding", "9px", "border", "1px solid var(--border)", "border-radius", "9px", "background", "Canvas", "font-size", "11px", "line-height", "1.45"),
    rule(".song-result strong, .song-result span, .song-result a", "display", "block"),
    rule(".song-result a", "margin-top", "4px", "color", "var(--accent)", "overflow-wrap", "anywhere"),
    rule(".modal-backdrop", "position", "fixed", "inset", "0", "z-index", "100", "padding", "14px", "background", "color-mix(in srgb, CanvasText 42%, transparent)", "overflow", "auto"),
    rule(".modal", "width", "min(520px, 100%)", "max-height", "calc(100vh - 28px)", "margin", "0 auto", "overflow", "auto", "background", "Canvas"),
    rule(".audience-list, .chat-history-list, .recommendation-list", "display", "grid", "gap", "7px", "margin-top", "9px"),
    rule(".chat-history-row", "padding", "8px 9px", "border", "1px solid var(--border)", "border-radius", "9px", "background", "var(--surface)", "font-size", "11px", "line-height", "1.4", "overflow-wrap", "anywhere"),
    rule(".chat-history-meta", "display", "block", "margin-bottom", "3px", "color", "var(--muted)", "font-size", "10px"),
    rule(".audience-row", "display", "grid", "gap", "6px", "padding", "9px", "border", "1px solid var(--border)", "border-radius", "9px", "background", "var(--surface)"),
    rule(".audience-row-head", "display", "flex", "align-items", "center", "justify-content", "space-between", "gap", "8px"),
    rule(".audience-row select", "width", "auto", "max-width", "170px"),
    rule(".audience-metrics", "color", "var(--muted)", "font-size", "10px", "line-height", "1.45"),
    rule(".option-row", "display", "flex", "align-items", "flex-start", "gap", "7px", "margin-top", "8px", "color", "var(--muted)", "font-size", "11px", "line-height", "1.35"),
    rule(".option-row input", "margin", "1px 0 0", "accent-color", "var(--accent)"),
    rule(".auto-chat-refresh", "align-items", "center"),
    rule(".external-speech-trigger-row", "align-items", "center"),
    rule(".external-speech-trigger-row label", "display", "flex", "align-items", "center", "gap", "7px"),
    rule('.external-speech-trigger-row input[type="text"]', "width", "48px", "margin-left", "3px", "padding", "3px 4px", "border", "1px solid var(--border)", "border-radius", "6px", "background", "Canvas", "color", "CanvasText", "font", "inherit", "font-size", "11px"),
    rule('.auto-chat-refresh input[type="number"]', "width", "48px", "margin-left", "3px", "padding", "3px 4px", "border", "1px solid var(--border)", "border-radius", "6px", "background", "Canvas", "color", "CanvasText", "font", "inherit", "font-size", "11px"),
    rule('.quick-recover-setting input[type="number"]', "width", "48px", "margin-left", "3px", "padding", "3px 4px", "border", "1px solid var(--border)", "border-radius", "6px", "background", "Canvas", "color", "CanvasText", "font", "inherit", "font-size", "11px"),
    rule(".audio-note", "margin", "1px 0 0"),
    rule(".profile-info", "display", "grid", "gap", "8px", "margin-top", "11px"),
    rule(".profile-heading", "margin", "0", "font-size", "14px", "font-weight", "800"),
    rule(".profile-handle, .profile-bio", "margin", "0", "color", "var(--muted)", "font-size", "11px", "line-height", "1.45", "white-space", "pre-wrap"),
    rule(".profile-stats", "display", "grid", "grid-template-columns", "repeat(3, minmax(0, 1fr))", "gap", "6px"),
    rule(".profile-stat", "padding", "7px", "border", "1px solid var(--border)", "border-radius", "8px", "background", "Canvas"),
    rule(".profile-stat strong, .profile-stat span", "display", "block"),
    rule(".profile-stat span", "margin-top", "2px", "color", "var(--muted)", "font-size", "9px", "text-transform", "uppercase"),
    rule(".summary-info", "margin-top", "10px", "padding-top", "9px", "border-top", "1px solid var(--border)", "font-size", "11px", "line-height", "1.45"),
    rule(".summary-text", "margin", "6px 0 0", "white-space", "pre-wrap"),
    rule(".recommendation-controls", "display", "grid", "grid-template-columns", "minmax(70px, .7fr) minmax(150px, 1.3fr)", "gap", "8px", "margin-top", "10px"),
    rule(".recommendation-controls label", "display", "grid", "gap", "4px", "color", "var(--muted)", "font-size", "10px"),
    rule(".recommendation-list.empty", "display", "block", "color", "var(--muted)", "font-size", "12px"),
    rule(".recommendation-row", "padding", "9px", "border", "1px solid var(--border)", "border-radius", "9px", "background", "Canvas"),
    rule(".recommendation-head", "display", "flex", "align-items", "flex-start", "justify-content", "space-between", "gap", "8px"),
    rule(".recommendation-name", "min-width", "0", "margin", "0", "font-size", "11px", "font-weight", "800", "overflow-wrap", "anywhere"),
    rule(".recommendation-viewers", "flex", "0 0 auto", "color", "var(--muted)", "font-size", "10px", "font-variant-numeric", "tabular-nums"),
    rule(".recommendation-description", "margin", "5px 0 0", "color", "var(--muted)", "font-size", "10px", "line-height", "1.4", "overflow-wrap", "anywhere"),
    rule(".recommendation-link", "display", "inline-block", "margin-top", "6px", "color", "var(--accent)", "font-size", "11px", "font-weight", "700"),
    rule(".list", "display", "grid", "gap", "8px", "margin-top", "11px", "max-height", "300px", "overflow", "auto"),
    rule(".list.empty", "display", "block", "color", "var(--muted)", "font-size", "12px"),
    rule(".item", "padding", "10px", "border", "1px solid var(--border)", "border-radius", "9px", "background", "Canvas"),
    rule(".item-head", "display", "flex", "align-items", "center", "justify-content", "space-between", "gap", "8px"),
    rule(".item-title", "font-size", "12px", "font-weight", "800"),
    rule(".item-meta, .item-url, .caption-meta", "color", "var(--muted)", "font-size", "10px"),
    rule(".item-url", "margin-top", "6px", "overflow-wrap", "anywhere", "max-height", "42px", "overflow", "hidden"),
    rule(".copy", "flex", "0 0 auto", "padding", "6px 8px"),
    rule(".caption-text", "margin", "5px 0 0", "white-space", "pre-wrap", "font-size", "12px", "line-height", "1.4"),
    rule(".inline-status, .notice", "min-height", "17px", "margin", "9px 0 0", "color", "var(--muted)", "font-size", "11px"),
    rule(".action-status", "line-height", "1.4"),
    rule(".reset-note", "margin", "7px 0 0"),
    rule(".notice", "margin", "0 3px 8px", "color", "var(--bad)"),
    media("(min-width: 430px)", {
        rule(".speech-settings", "grid-template-columns", "1fr 1fr"),
        rule(".speech-settings label:first-child", "grid-column", "1 / -1")
    }),
    media("(prefers-reduced-motion: reduce)", {
        rule("*", "scroll-behavior", "auto !important")
    }),
    { kind = "comment", text = "Header controls remain in one ordered group at the upper right." },
    rule(".section-title.header-controls", "flex-wrap", "nowrap", "align-items", "flex-start"),
    rule(".header-controls > .title-actions", "margin-inline-start", "auto", "flex-wrap", "nowrap", "flex-shrink", "0"),
    rule('.header-controls > .title-actions input[type="checkbox"]', "margin", "0"),
    rule(".connection-status", "display", "flex", "align-items", "center", "gap", "8px")
}

local function render_rule(item, indent, output)
    local prefix = string.rep(" ", indent)
    output[#output + 1] = prefix .. item.selector .. " {"
    for i = 1, #item.declarations, 2 do
        output[#output + 1] = prefix .. "  " .. item.declarations[i] .. ": " .. item.declarations[i + 1] .. ";"
    end
    output[#output + 1] = prefix .. "}"
end

local function render(items)
    local output = {}
    for _, item in ipairs(items) do
        if item.kind == "rule" then
            render_rule(item, 0, output)
        elseif item.kind == "media" then
            output[#output + 1] = "@media " .. item.query .. " {"
            for _, child in ipairs(item.rules) do
                render_rule(child, 2, output)
            end
            output[#output + 1] = "}"
        elseif item.kind == "comment" then
            output[#output + 1] = "/* " .. item.text .. " */"
        end
    end
    return table.concat(output, "\n") .. "\n"
end

local path = arg[1]
assert(path and path ~= "", "usage: lua sidepanel.lua <output-file>")

local file, err = io.open(path, "wb")
assert(file, err)
local ok, write_err = file:write(render(document))
if not ok then
    file:close()
    error(write_err)
end
assert(file:close())
