// abstraction-provenance: {"artifact_sha256": "d471c161025c6a8a4af5e40b7bd5d3a8a80062cf28a320b6a4259e8276759e4b", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "fsharp"}
// sidepanel.css — portiert nach fsharp
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

namespace SidePanelGenerator

module Styles =
    open System

    type CssRule = {
        Selector: string
        Properties: (string * string) list
    }

    type CssDocument = {
        Variables: (string * string) list
        Rules: CssRule list
    }

    let private escapeSelector (s: string) = s

    let private formatProperties (props: (string * string) list) =
        props
        |> List.map (fun (k, v) -> sprintf "  %s: %s;" k v)
        |> String.concat Environment.NewLine

    let private formatRule (rule: CssRule) =
        sprintf "%s {%s%s}" (escapeSelector rule.Selector) Environment.NewLine (formatProperties rule.Properties)

    let private formatVariables (vars: (string * string) list) =
        if List.isEmpty vars then ""
        else
            ":root {" + Environment.NewLine +
            formatProperties vars +
            "}" + Environment.NewLine + Environment.NewLine

    let private formatDocument (doc: CssDocument) =
        let varsPart = formatVariables doc.Variables
        let rulesPart = doc.Rules |> List.map formatRule |> String.concat Environment.NewLine
        varsPart + rulesPart

    let private cssVar name = sprintf "--%s" name

    let private colorMix (space: string) (c1: string) (p1: string) (c2: string) (p2: string) =
        sprintf "color-mix(in %s, %s %s, %s %s)" space c1 p1 c2 p2

    let private colorMixInSrgb (c1: string) (p1: string) (c2: string) (p2: string) =
        colorMix "srgb" c1 p1 c2 p2

    let private colorMixInSrgbPercent (c1: string) (p1: int) (c2: string) =
        colorMixInSrgb c1 (string p1 + "%") c2 (string (100 - p1) + "%")

    let private colorMixInSrgbPercent2 (c1: string) (p1: int) (c2: string) (p2: int) =
        colorMixInSrgb c1 (string p1 + "%") c2 (string p2 + "%")

    let generateSidePanelCss () : string =
        let variables =
            [ "--accent", "#fe2c55"
              "--accent-dark", "#d91f46"
              "--surface", colorMixInSrgbPercent "Canvas" 94 "CanvasText"
              "--border", colorMixInSrgbPercent "CanvasText" 18 "transparent"
              "--muted", colorMixInSrgbPercent "CanvasText" 65 "transparent"
              "--good", "#147d45"
              "--warn", "#a65f00"
              "--bad", "#b42318" ]

        let rules =
            [ { Selector = "*"
                Properties = [ "box-sizing", "border-box" ] }
              { Selector = "body"
                Properties =
                    [ "margin", "0"
                      "background", "Canvas"
                      "color", "CanvasText"
                      "min-width", "300px" ] }
              { Selector = "header"
                Properties =
                    [ "padding", "11px 18px"
                      "background", "linear-gradient(135deg, " + colorMixInSrgbPercent "var(--accent)" 18 "Canvas" + ", Canvas)"
                      "border-bottom", "1px solid var(--border)" ] }
              { Selector = "h2"
                Properties = [ "margin", "0"; "font-size", "15px" ] }
              { Selector = "main"
                Properties =
                    [ "padding", "14px"
                      "display", "grid"
                      "grid-template-columns", "minmax(0, 1fr)"
                      "gap", "12px" ] }
              { Selector = "section"
                Properties =
                    [ "min-width", "0"
                      "padding", "14px"
                      "background", "var(--surface)"
                      "border", "1px solid var(--border)"
                      "border-radius", "13px"
                      "box-shadow", "0 5px 20px " + colorMixInSrgbPercent "CanvasText" 6 "transparent" ] }
              { Selector = ".section-title, .button-row"
                Properties =
                    [ "display", "flex"
                      "align-items", "center"
                      "justify-content", "space-between"
                      "gap", "8px" ] }
              { Selector = ".section-title"
                Properties =
                    [ "min-width", "0"
                      "flex-wrap", "wrap" ] }
              { Selector = ".title-actions"
                Properties =
                    [ "display", "flex"
                      "min-width", "0"
                      "max-width", "100%"
                      "align-items", "center"
                      "justify-content", "flex-end"
                      "flex-wrap", "wrap"
                      "gap", "6px" ] }
              { Selector = ".status-led"
                Properties =
                    [ "width", "11px"
                      "height", "11px"
                      "flex", "0 0 11px"
                      "border-radius", "50%"
                      "background", "var(--bad)"
                      "box-shadow", "0 0 0 3px " + colorMixInSrgbPercent "var(--bad)" 15 "transparent" ] }
              { Selector = ".status-led.on"
                Properties =
                    [ "background", "var(--good)"
                      "box-shadow", "0 0 0 3px " + colorMixInSrgbPercent "var(--good)" 17 "transparent" ] }
              { Selector = ".status-led.off"
                Properties = [ "background", "var(--bad)" ] }
              { Selector = ".button-row"
                Properties =
                    [ "justify-content", "flex-start"
                      "flex-wrap", "wrap"
                      "margin-top", "10px" ] }
              { Selector = "button"
                Properties =
                    [ "border", "0"
                      "border-radius", "9px"
                      "padding", "9px 11px"
                      "font", "inherit"
                      "font-size", "12px"
                      "font-weight", "700"
                      "cursor", "pointer" ] }
              { Selector = "button:disabled"
                Properties = [ "cursor", "not-allowed"; "opacity", ".55" ] }
              { Selector = ".compact"
                Properties = [ "padding", "7px 9px" ] }
              { Selector = ".settings-button"
                Properties =
                    [ "min-width", "34px"
                      "font-size", "17px"
                      "line-height", "1" ] }
              { Selector = ".primary"
                Properties =
                    [ "color", "white"
                      "background", "var(--accent)" ] }
              { Selector = ".primary:hover"
                Properties = [ "background", "var(--accent-dark)" ] }
              { Selector = ".secondary"
                Properties =
                    [ "color", "CanvasText"
                      "background", colorMixInSrgbPercent "CanvasText" 9 "Canvas"
                      "border", "1px solid var(--border)" ] }
              { Selector = ".ghost"
                Properties =
                    [ "color", "var(--muted)"
                      "background", "transparent" ] }
              { Selector = ".danger-outline"
                Properties =
                    [ "color", "var(--bad)"
                      "border-color", colorMixInSrgbPercent "var(--bad)" 45 "transparent" ] }
              { Selector = "#enable-captions"
                Properties = [ "width", "100%"; "margin-top", "11px" ] }
              { Selector = ".muted"
                Properties = [ "color", "var(--muted)" ] }
              { Selector = ".small"
                Properties = [ "font-size", "12px"; "line-height", "1.45" ] }
              { Selector = "#page-title"
                Properties =
                    [ "margin", "0"
                      "font-size", "12px"
                      "white-space", "nowrap"
                      "overflow", "hidden"
                      "text-overflow", "ellipsis" ] }
              { Selector = ".status-grid"
                Properties =
                    [ "display", "grid"
                      "grid-template-columns", "1fr 1fr"
                      "gap", "7px"
                      "margin-top", "11px" ] }
              { Selector = ".status"
                Properties =
                    [ "padding", "9px"
                      "border", "1px solid var(--border)"
                      "border-radius", "9px"
                      "background", "Canvas" ] }
              { Selector = ".status-label"
                Properties =
                    [ "display", "block"
                      "color", "var(--muted)"
                      "font-size", "10px"
                      "text-transform", "uppercase"
                      "letter-spacing", ".06em" ] }
              { Selector = ".status-value"
                Properties =
                    [ "display", "block"
                      "margin-top", "3px"
                      "font-size", "12px"
                      "font-weight", "750" ] }
              { Selector = ".good .status-value"
                Properties = [ "color", "var(--good)" ] }
              { Selector = ".warn .status-value"
                Properties = [ "color", "var(--warn)" ] }
              { Selector = ".bad .status-value"
                Properties = [ "color", "var(--bad)" ] }
              { Selector = ".count"
                Properties =
                    [ "min-width", "25px"
                      "padding", "3px 7px"
                      "border-radius", "999px"
                      "background", colorMixInSrgbPercent "var(--accent)" 15 "Canvas"
                      "color", "var(--accent)"
                      "text-align", "center"
                      "font-size", "11px"
                      "font-weight", "800" ] }
              { Selector = ".count-button"
                Properties =
                    [ "border", "1px solid " + colorMixInSrgbPercent "var(--accent)" 30 "transparent"
                      "cursor", "pointer" ] }
              { Selector = ".count-button:hover, .count-button:focus-visible"
                Properties = [ "background", colorMixInSrgbPercent "var(--accent)" 25 "Canvas" ] }
              { Selector = ".live-indicator"
                Properties =
                    [ "padding", "3px 7px"
                      "border-radius", "999px"
                      "background", colorMixInSrgbPercent "var(--muted)" 15 "Canvas"
                      "color", "var(--muted)"
                      "font-size", "10px"
                      "font-weight", "800"
                      "text-transform", "uppercase" ] }
              { Selector = ".live-indicator.active"
                Properties =
                    [ "background", colorMixInSrgbPercent "var(--good)" 16 "Canvas"
                      "color", "var(--good)" ] }
              { Selector = ".stats-grid .status-value"
                Properties =
                    [ "font-size", "16px"
                      "font-variant-numeric", "tabular-nums" ] }
              { Selector = ".chat-list"
                Properties =
                    [ "display", "grid"
                      "gap", "6px"
                      "margin-top", "11px" ] }
              { Selector = ".chat-list.empty"
                Properties = [ "color", "var(--muted)"; "font-size", "12px" ] }
              { Selector = ".chat-line"
                Properties =
                    [ "margin", "0"
                      "padding", "7px 8px"
                      "border-left", "3px solid " + colorMixInSrgbPercent "var(--accent)" 45 "var(--border)"
                      "border-radius", "6px"
                      "background", "Canvas"
                      "font-size", "12px"
                      "line-height", "1.4"
                      "overflow-wrap", "anywhere" ] }
              { Selector = ".chat-author"
                Properties = [ "font-weight", "800" ] }
              { Selector = ".player-controls"
                Properties =
                    [ "display", "grid"
                      "grid-template-columns", "repeat(2, minmax(0, 1fr))"
                      "gap", "7px"
                      "margin-top", "11px" ] }
              { Selector = ".player-controls button"
                Properties = [ "width", "100%" ] }
              { Selector = ".player-time"
                Properties =
                    [ "font-size", "13px"
                      "font-weight", "800"
                      "font-variant-numeric", "tabular-nums" ] }
              { Selector = ".audio-controls"
                Properties =
                    [ "display", "grid"
                      "gap", "7px"
                      "margin-top", "12px"
                      "padding-top", "11px"
                      "border-top", "1px solid var(--border)" ] }
              { Selector = ".control-label, .audio-meter-row"
                Properties =
                    [ "display", "flex"
                      "align-items", "center"
                      "justify-content", "space-between"
                      "gap", "8px"
                      "font-size", "11px" ] }
              { Selector = ".control-label output, .audio-meter-row strong"
                Properties = [ "font-variant-numeric", "tabular-nums" ] }
              { Selector = "input[type=\"range\"]"
                Properties = [ "width", "100%"; "accent-color", "var(--accent)" ] }
              { Selector = ".settings-grid"
                Properties =
                    [ "display", "grid"
                      "gap", "7px"
                      "margin-top", "10px" ] }
              { Selector = ".settings-grid label"
                Properties =
                    [ "display", "grid"
                      "gap", "4px"
                      "color", "var(--muted)"
                      "font-size", "10px" ] }
              { Selector = ".settings-grid label[hidden]"
                Properties = [ "display", "none" ] }
              { Selector = "input[type=\"url\"], input[type=\"text\"], input[type=\"password\"], input[type=\"number\"], select"
                Properties =
                    [ "width", "100%"
                      "min-width", "0"
                      "padding", "7px 8px"
                      "border", "1px solid var(--border)"
                      "border-radius", "7px"
                      "background", "Canvas"
                      "color", "CanvasText"
                      "font", "inherit"
                      "font-size", "11px" ] }
              { Selector = ".top-chatters"
                Properties =
                    [ "display", "grid"
                      "gap", "6px"
                      "margin-top", "8px" ] }
              { Selector = ".top-chatters.empty"
                Properties = [ "color", "var(--muted)"; "font-size", "12px" ] }
              { Selector = ".top-chatters-actions"
                Properties =
                    [ "display", "flex"
                      "justify-content", "flex-end"
                      "gap", "9px"
                      "margin-top", "7px" ] }
              { Selector = ".top-chatters-actions[hidden]"
                Properties = [ "display", "none" ] }
              { Selector = ".top-chatter-link"
                Properties =
                    [ "padding", "0"
                      "color", "var(--accent)"
                      "background", "transparent"
                      "border", "0"
                      "border-radius", "0"
                      "font-weight", "700" ] }
              { Selector = ".top-chatter-link:hover"
                Properties = [ "text-decoration", "underline" ] }
              { Selector = ".chatter-row"
                Properties =
                    [ "display", "grid"
                      "grid-template-columns", "minmax(0, 1fr) auto auto"
                      "align-items", "center"
                      "gap", "7px"
                      "padding", "7px 8px"
                      "border", "1px solid var(--border)"
                      "border-radius", "8px"
                      "background", "Canvas" ] }
              { Selector = ".chatter-name"
                Properties =
                    [ "min-width", "0"
                      "overflow", "hidden"
                      "text-overflow", "ellipsis"
                      "white-space", "nowrap"
                      "font-size", "11px"
                      "font-weight", "800" ] }
              { Selector = ".chatter-metrics"
                Properties =
                    [ "color", "var(--muted)"
                      "font-size", "10px"
                      "white-space", "nowrap" ] }
              { Selector = ".mute-toggle"
                Properties =
                    [ "display", "flex"
                      "align-items", "center"
                      "gap", "4px"
                      "color", "var(--muted)"
                      "font-size", "10px" ] }
              { Selector = "#recognize-song"
                Properties = [ "width", "100%"; "margin-top", "10px" ] }
              { Selector = ".song-result"
                Properties =
                    [ "margin-top", "9px"
                      "padding", "9px"
                      "border", "1px solid var(--border)"
                      "border-radius", "9px"
                      "background", "Canvas"
                      "font-size", "11px"
                      "line-height", "1.45" ] }
              { Selector = ".song-result strong, .song-result span, .song-result a"
                Properties = [ "display", "block" ] }
              { Selector = ".song-result a"
                Properties =
                    [ "margin-top", "4px"
                      "color", "var(--accent)"
                      "overflow-wrap", "anywhere" ] }
              { Selector = ".modal-backdrop"
                Properties =
                    [ "position", "fixed"
                      "inset", "0"
                      "z-index", "100"
                      "padding", "14px"
                      "background", colorMixInSrgbPercent "CanvasText" 42 "transparent"
                      "overflow", "auto" ] }
              { Selector = ".modal"
                Properties =
                    [ "width", "min(520px, 100%)"
                      "max-height", "calc(100vh - 28px)"
                      "margin", "0 auto"
                      "overflow", "auto"
                      "background", "Canvas" ] }
              { Selector = ".audience-list, .chat-history-list, .recommendation-list"
                Properties =
                    [ "display", "grid"
                      "gap", "7px"
                      "margin-top", "9px" ] }
              { Selector = ".chat-history-row"
                Properties =
                    [ "padding", "8px 9px"
                      "border", "1px solid var(--border)"
                      "border-radius", "9px"
                      "background", "var(--surface)"
                      "font-size", "11px"
                      "line-height", "1.4"
                      "overflow-wrap", "anywhere" ] }
              { Selector = ".chat-history-meta"
                Properties =
                    [ "display", "block"
                      "margin-bottom", "3px"
                      "color", "var(--muted)"
                      "font-size", "10px" ] }
              { Selector = ".audience-row"
                Properties =
                    [ "display", "grid"
                      "gap", "6px"
                      "padding", "9px"
                      "border", "1px solid var(--border)"
                      "border-radius", "9px"
                      "background", "var(--surface)" ] }
              { Selector = ".audience-row-head"
                Properties =
                    [ "display", "flex"
                      "align-items", "center"
                      "justify-content", "space-between"
                      "gap", "8px" ] }
              { Selector = ".audience-row select"
                Properties = [ "width", "auto"; "max-width", "170px" ] }
              { Selector = ".audience-metrics"
                Properties =
                    [ "color", "var(--muted)"
                      "font-size", "10px"
                      "line-height", "1.45" ] }
              { Selector = ".option-row"
                Properties =
                    [ "display", "flex"
                      "align-items", "flex-start"
                      "gap", "7px"
                      "margin-top", "8px"
                      "color", "var(--muted)"
                      "font-size", "11px"
                      "line-height", "1.35" ] }
              { Selector = ".option-row input"
                Properties = [ "margin", "1px 0 0"; "accent-color", "var(--accent)" ] }
              { Selector = ".auto-chat-refresh"
                Properties = [ "align-items", "center" ] }
              { Selector = ".external-speech-trigger-row"
                Properties = [ "align-items", "center" ] }
              { Selector = ".external-speech-trigger-row label"
                Properties =
                    [ "display", "flex"
                      "align-items", "center"
                      "gap", "7px" ] }
              { Selector = ".external-speech-trigger-row input[type=\"text\"]"
                Properties =
                    [ "width", "48px"
                      "margin-left", "3px"
                      "padding", "3px 4px"
                      "border", "1px solid var(--border)"
                      "border-radius", "6px"
                      "background", "Canvas"
                      "color", "CanvasText"
                      "font", "inherit"
                      "font-size", "11px" ] }
              { Selector = ".auto-chat-refresh input[type=\"number\"]"
                Properties =
                    [ "width", "48px"
                      "margin-left", "3px"
                      "padding", "3px 4px"
                      "border", "1px solid var(--border)"
                      "border-radius", "6px"
                      "background", "Canvas"
                      "color", "CanvasText"
                      "font", "inherit"
                      "font-size", "11px" ] }
              { Selector = ".quick-recover-setting input[type=\"number\"]"
                Properties =
                    [ "width", "48px"
                      "margin-left", "3px"
                      "padding", "3px 4px"
                      "border", "1px solid var(--border)"
                      "border-radius", "6px"
                      "background", "Canvas"
                      "color", "CanvasText"
                      "font", "inherit"
                      "font-size", "11px" ] }
              { Selector = ".audio-note"
                Properties = [ "margin", "1px 0 0" ] }
              { Selector = ".profile-info"
                Properties =
                    [ "display", "grid"
                      "gap", "8px"
                      "margin-top", "11px" ] }
              { Selector = ".profile-heading"
                Properties = [ "margin", "0"; "font-size", "14px"; "font-weight", "800" ] }
              { Selector = ".profile-handle, .profile-bio"
                Properties =
                    [ "margin", "0"
                      "color", "var(--muted)"
                      "font-size", "11px"
                      "line-height", "1.45"
                      "white-space", "pre-wrap" ] }
              { Selector = ".profile-stats"
                Properties =
                    [ "display", "grid"
                      "grid-template-columns", "repeat(3, minmax(0, 1fr))"
                      "gap", "6px" ] }
              { Selector = ".profile-stat"
                Properties =
                    [ "padding", "7px"
                      "border", "1px solid var(--border)"
                      "border-radius", "8px"
                      "background", "Canvas" ] }
              { Selector = ".profile-stat strong, .profile-stat span"
                Properties = [ "display", "block" ] }
              { Selector = ".profile-stat span"
                Properties =
                    [ "margin-top", "2px"
                      "color", "var(--muted)"
                      "font-size", "9px"
                      "text-transform", "uppercase" ] }
              { Selector = ".summary-info"
                Properties =
                    [ "margin-top", "10px"
                      "padding-top", "9px"
                      "border-top", "1px solid var(--border)"
                      "font-size", "11px"
                      "line-height", "1.45" ] }
              { Selector = ".summary-text"
                Properties = [ "margin", "6px 0 0"; "white-space", "pre-wrap" ] }
              { Selector = ".recommendation-controls"
                Properties =
                    [ "display", "grid"
                      "grid-template-columns", "minmax(70px, .7fr) minmax(150px, 1.3fr)"
                      "gap", "8px"
                      "margin-top", "10px" ] }
              { Selector = ".recommendation-controls label"
                Properties =
                    [ "display", "grid"
                      "gap", "4px"
                      "color", "var(--muted)"
                      "font-size", "10px" ] }
              { Selector = ".recommendation-list.empty"
                Properties = [ "display", "block"; "color", "var(--muted)"; "font-size", "12px" ] }
              { Selector = ".recommendation-row"
                Properties =
                    [ "padding", "9px"
                      "border", "1px solid var(--border)"
                      "border-radius", "9px"
                      "background", "Canvas" ] }
              { Selector = ".recommendation-head"
                Properties =
                    [ "display", "flex"
                      "align-items", "flex-start"
                      "justify-content", "space-between"
                      "gap", "8px" ] }
              { Selector = ".recommendation-name"
                Properties =
                    [ "min-width", "0"
                      "margin", "0"
                      "font-size", "11px"
                      "font-weight", "800"
                      "overflow-wrap", "anywhere" ] }
              { Selector = ".recommendation-viewers"
                Properties =
                    [ "flex", "0 0 auto"
                      "color", "var(--muted)"
                      "font-size", "10px"
                      "font-variant-numeric", "tabular-nums" ] }
              { Selector = ".recommendation-description"
                Properties =
                    [ "margin", "5px 0 0"
                      "color", "var(--muted)"
                      "font-size", "10px"
                      "line-height", "1.4"
                      "overflow-wrap", "anywhere" ] }
              { Selector = ".recommendation-link"
                Properties =
                    [ "display", "inline-block"
                      "margin-top", "6px"
                      "color", "var(--accent)"
                      "font-size", "11px"
                      "font-weight", "700" ] }
              { Selector = ".list"
                Properties =
                    [ "display", "grid"
                      "gap", "8px"
                      "margin-top", "11px"
                      "max-height", "300px"
                      "overflow", "auto" ] }
              { Selector = ".list.empty"
                Properties = [ "display", "block"; "color", "var(--muted)"; "font-size", "12px" ] }
              { Selector = ".item"
                Properties =
                    [ "padding", "10px"
                      "border", "1px solid var(--border)"
                      "border-radius", "9px"
                      "background", "Canvas" ] }
              { Selector = ".item-head"
                Properties =
                    [ "display", "flex"
                      "align-items", "center"
                      "justify-content", "space-between"
                      "gap", "8px" ] }
              { Selector = ".item-title"
                Properties = [ "font-size", "12px"; "font-weight", "800" ] }
              { Selector = ".item-meta, .item-url, .caption-meta"
                Properties = [ "color", "var(--muted)"; "font-size", "10px" ] }
              { Selector = ".item-url"
                Properties =
                    [ "margin-top", "6px"
                      "overflow-wrap", "anywhere"
                      "max-height", "42px"
                      "overflow", "hidden" ] }
              { Selector = ".copy"
                Properties = [ "flex", "0 0 auto"; "padding", "6px 8px" ] }
              { Selector = ".caption-text"
                Properties =
                    [ "margin", "5px 0 0"
                      "white-space", "pre-wrap"
                      "font-size", "12px"
                      "line-height", "1.4" ] }
              { Selector = ".inline-status, .notice"
                Properties =
                    [ "min-height", "17px"
                      "margin", "9px 0 0"
                      "color", "var(--muted)"
                      "font-size", "11px" ] }
              { Selector = ".action-status"
                Properties = [ "line-height", "1.4" ] }
              { Selector = ".reset-note"
                Properties = [ "margin", "7px 0 0" ] }
              { Selector = ".notice"
                Properties =
                    [ "margin", "0 3px 8px"
                      "color", "var(--bad)" ] }
              { Selector = "@media (min-width: 430px)"
                Properties =
                    [ ".speech-settings", "grid-template-columns: 1fr 1fr;"
                      ".speech-settings label:first-child", "grid-column: 1 / -1;" ] }
              { Selector = "@media (prefers-reduced-motion: reduce)"
                Properties =
                    [ "*", "scroll-behavior: auto !important;" ] }
              { Selector = ".section-title.header-controls"
                Properties =
                    [ "flex-wrap", "nowrap"
                      "align-items", "flex-start" ] }
              { Selector = ".header-controls > .title-actions"
                Properties =
                    [ "margin-inline-start", "auto"
                      "flex-wrap", "nowrap"
                      "flex-shrink", "0" ] }
              { Selector = ".header-controls > .title-actions input[type=\"checkbox\"]"
                Properties = [ "margin", "0" ] }
              { Selector = ".connection-status"
                Properties =
                    [ "display", "flex"
                      "align-items", "center"
                      "gap", "8px" ] } ]

        let doc = { Variables = variables; Rules = rules }
        formatDocument doc

module Program =
    open System
    open System.IO

    [<EntryPoint>]
    let main args =
        if args.Length <> 1 then
            eprintfn "Usage: SidePanelGenerator <output-file.css>"
            1
        else
            let outputPath = args.[0]
            try
                let cssContent = Styles.generateSidePanelCss()
                File.WriteAllText(outputPath, cssContent)
                printfn "CSS file successfully generated at: %s" outputPath
                0
            with ex ->
                eprintfn "Error writing file: %s" ex.Message
                1
