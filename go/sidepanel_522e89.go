// abstraction-provenance: {"artifact_sha256": "f99ff1e209776606c68d9e1071b3a9ff88829603014bcdfe94ec933d457dce8a", "source_sha256": "522e893aa1dff47ecf88bed2bac45610a2aba1dac61214545a4d1c336a763055", "target_language": "go"}
// sidepanel.css — portiert nach go
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/sidepanel.css
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

// sidepanel.go - Generates sidepanel.css structurally
package main

import (
	"bufio"
	"flag"
	"fmt"
	"os"
	"strings"
)

type Property struct {
	Name  string
	Value string
}

type Rule struct {
	Selector string
	Props    []Property
}

type MediaQuery struct {
	Condition string
	Rules     []Rule
}

type Stylesheet struct {
	RootVars   []Property
	Rules      []Rule
	MediaRules []MediaQuery
	Comments   []string
}

func main() {
	outputPath := flag.String("o", "sidepanel.css", "Output CSS file path")
	flag.Parse()

	ss := buildStylesheet()
	css := ss.Render()

	if err := os.WriteFile(*outputPath, []byte(css), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "Error writing file: %v\n", err)
		os.Exit(1)
	}
	fmt.Printf("Generated %s\n", *outputPath)
}

func buildStylesheet() *Stylesheet {
	ss := &Stylesheet{}

	// :root variables
	ss.RootVars = []Property{
		{"color-scheme", "light dark"},
		{"font-family", `Inter, "Segoe UI", system-ui, sans-serif`},
		{"--accent", "#fe2c55"},
		{"--accent-dark", "#d91f46"},
		{"--surface", "color-mix(in srgb, Canvas 94%, CanvasText 6%)"},
		{"--border", "color-mix(in srgb, CanvasText 18%, transparent)"},
		{"--muted", "color-mix(in srgb, CanvasText 65%, transparent)"},
		{"--good", "#147d45"},
		{"--warn", "#a65f00"},
		{"--bad", "#b42318"},
	}

	// Base rules
	ss.Rules = []Rule{
		{Selector: "*", Props: []Property{{"box-sizing", "border-box"}}},
		{Selector: "body", Props: []Property{
			{"margin", "0"},
			{"background", "Canvas"},
			{"color", "CanvasText"},
			{"min-width", "300px"},
		}},
		{Selector: "header", Props: []Property{
			{"padding", "11px 18px"},
			{"background", "linear-gradient(135deg, color-mix(in srgb, var(--accent) 18%, Canvas), Canvas)"},
			{"border-bottom", "1px solid var(--border)"},
		}},
		{Selector: "h2", Props: []Property{
			{"margin", "0"},
			{"font-size", "15px"},
		}},
		{Selector: "main", Props: []Property{
			{"padding", "14px"},
			{"display", "grid"},
			{"grid-template-columns", "minmax(0, 1fr)"},
			{"gap", "12px"},
		}},
		{Selector: "section", Props: []Property{
			{"min-width", "0"},
			{"padding", "14px"},
			{"background", "var(--surface)"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "13px"},
			{"box-shadow", "0 5px 20px color-mix(in srgb, CanvasText 6%, transparent)"},
		}},
		{Selector: ".section-title, .button-row", Props: []Property{
			{"display", "flex"},
			{"align-items", "center"},
			{"justify-content", "space-between"},
			{"gap", "8px"},
		}},
		{Selector: ".section-title", Props: []Property{
			{"min-width", "0"},
			{"flex-wrap", "wrap"},
		}},
		{Selector: ".title-actions", Props: []Property{
			{"display", "flex"},
			{"min-width", "0"},
			{"max-width", "100%"},
			{"align-items", "center"},
			{"justify-content", "flex-end"},
			{"flex-wrap", "wrap"},
			{"gap", "6px"},
		}},
		{Selector: ".status-led", Props: []Property{
			{"width", "11px"},
			{"height", "11px"},
			{"flex", "0 0 11px"},
			{"border-radius", "50%"},
			{"background", "var(--bad)"},
			{"box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"},
		}},
		{Selector: ".status-led.on", Props: []Property{
			{"background", "var(--good)"},
			{"box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 17%, transparent)"},
		}},
		{Selector: ".status-led.off", Props: []Property{
			{"background", "var(--bad)"},
		}},
		{Selector: ".button-row", Props: []Property{
			{"justify-content", "flex-start"},
			{"flex-wrap", "wrap"},
			{"margin-top", "10px"},
		}},
		{Selector: "button", Props: []Property{
			{"border", "0"},
			{"border-radius", "9px"},
			{"padding", "9px 11px"},
			{"font", "inherit"},
			{"font-size", "12px"},
			{"font-weight", "700"},
			{"cursor", "pointer"},
		}},
		{Selector: "button:disabled", Props: []Property{
			{"cursor", "not-allowed"},
			{"opacity", ".55"},
		}},
		{Selector: ".compact", Props: []Property{{"padding", "7px 9px"}}},
		{Selector: ".settings-button", Props: []Property{
			{"min-width", "34px"},
			{"font-size", "17px"},
			{"line-height", "1"},
		}},
		{Selector: ".primary", Props: []Property{
			{"color", "white"},
			{"background", "var(--accent)"},
		}},
		{Selector: ".primary:hover", Props: []Property{{"background", "var(--accent-dark)"}}},
		{Selector: ".secondary", Props: []Property{
			{"color", "CanvasText"},
			{"background", "color-mix(in srgb, CanvasText 9%, Canvas)"},
			{"border", "1px solid var(--border)"},
		}},
		{Selector: ".ghost", Props: []Property{
			{"color", "var(--muted)"},
			{"background", "transparent"},
		}},
		{Selector: ".danger-outline", Props: []Property{
			{"color", "var(--bad)"},
			{"border-color", "color-mix(in srgb, var(--bad) 45%, transparent)"},
		}},
		{Selector: "#enable-captions", Props: []Property{
			{"width", "100%"},
			{"margin-top", "11px"},
		}},
		{Selector: ".muted", Props: []Property{{"color", "var(--muted)"}}},
		{Selector: ".small", Props: []Property{
			{"font-size", "12px"},
			{"line-height", "1.45"},
		}},
		{Selector: "#page-title", Props: []Property{
			{"margin", "0"},
			{"font-size", "12px"},
			{"white-space", "nowrap"},
			{"overflow", "hidden"},
			{"text-overflow", "ellipsis"},
		}},
		{Selector: ".status-grid", Props: []Property{
			{"display", "grid"},
			{"grid-template-columns", "1fr 1fr"},
			{"gap", "7px"},
			{"margin-top", "11px"},
		}},
		{Selector: ".status", Props: []Property{
			{"padding", "9px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "9px"},
			{"background", "Canvas"},
		}},
		{Selector: ".status-label", Props: []Property{
			{"display", "block"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
			{"text-transform", "uppercase"},
			{"letter-spacing", ".06em"},
		}},
		{Selector: ".status-value", Props: []Property{
			{"display", "block"},
			{"margin-top", "3px"},
			{"font-size", "12px"},
			{"font-weight", "750"},
		}},
		{Selector: ".good .status-value", Props: []Property{{"color", "var(--good)"}}},
		{Selector: ".warn .status-value", Props: []Property{{"color", "var(--warn)"}}},
		{Selector: ".bad .status-value", Props: []Property{{"color", "var(--bad)"}}},
		{Selector: ".count", Props: []Property{
			{"min-width", "25px"},
			{"padding", "3px 7px"},
			{"border-radius", "999px"},
			{"background", "color-mix(in srgb, var(--accent) 15%, Canvas)"},
			{"color", "var(--accent)"},
			{"text-align", "center"},
			{"font-size", "11px"},
			{"font-weight", "800"},
		}},
		{Selector: ".count-button", Props: []Property{
			{"border", "1px solid color-mix(in srgb, var(--accent) 30%, transparent)"},
			{"cursor", "pointer"},
		}},
		{Selector: ".count-button:hover, .count-button:focus-visible", Props: []Property{
			{"background", "color-mix(in srgb, var(--accent) 25%, Canvas)"},
		}},
		{Selector: ".live-indicator", Props: []Property{
			{"padding", "3px 7px"},
			{"border-radius", "999px"},
			{"background", "color-mix(in srgb, var(--muted) 15%, Canvas)"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
			{"font-weight", "800"},
			{"text-transform", "uppercase"},
		}},
		{Selector: ".live-indicator.active", Props: []Property{
			{"background", "color-mix(in srgb, var(--good) 16%, Canvas)"},
			{"color", "var(--good)"},
		}},
		{Selector: ".stats-grid .status-value", Props: []Property{
			{"font-size", "16px"},
			{"font-variant-numeric", "tabular-nums"},
		}},
		{Selector: ".chat-list", Props: []Property{
			{"display", "grid"},
			{"gap", "6px"},
			{"margin-top", "11px"},
		}},
		{Selector: ".chat-list.empty", Props: []Property{
			{"color", "var(--muted)"},
			{"font-size", "12px"},
		}},
		{Selector: ".chat-line", Props: []Property{
			{"margin", "0"},
			{"padding", "7px 8px"},
			{"border-left", "3px solid color-mix(in srgb, var(--accent) 45%, var(--border))"},
			{"border-radius", "6px"},
			{"background", "Canvas"},
			{"font-size", "12px"},
			{"line-height", "1.4"},
			{"overflow-wrap", "anywhere"},
		}},
		{Selector: ".chat-author", Props: []Property{{"font-weight", "800"}}},
		{Selector: ".player-controls", Props: []Property{
			{"display", "grid"},
			{"grid-template-columns", "repeat(2, minmax(0, 1fr))"},
			{"gap", "7px"},
			{"margin-top", "11px"},
		}},
		{Selector: ".player-controls button", Props: []Property{{"width", "100%"}}},
		{Selector: ".player-time", Props: []Property{
			{"font-size", "13px"},
			{"font-weight", "800"},
			{"font-variant-numeric", "tabular-nums"},
		}},
		{Selector: ".audio-controls", Props: []Property{
			{"display", "grid"},
			{"gap", "7px"},
			{"margin-top", "12px"},
			{"padding-top", "11px"},
			{"border-top", "1px solid var(--border)"},
		}},
		{Selector: ".control-label, .audio-meter-row", Props: []Property{
			{"display", "flex"},
			{"align-items", "center"},
			{"justify-content", "space-between"},
			{"gap", "8px"},
			{"font-size", "11px"},
		}},
		{Selector: ".control-label output, .audio-meter-row strong", Props: []Property{
			{"font-variant-numeric", "tabular-nums"},
		}},
		{Selector: `input[type="range"]`, Props: []Property{
			{"width", "100%"},
			{"accent-color", "var(--accent)"},
		}},
		{Selector: ".settings-grid", Props: []Property{
			{"display", "grid"},
			{"gap", "7px"},
			{"margin-top", "10px"},
		}},
		{Selector: ".settings-grid label", Props: []Property{
			{"display", "grid"},
			{"gap", "4px"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
		}},
		{Selector: ".settings-grid label[hidden]", Props: []Property{{"display", "none"}}},
		{Selector: `input[type="url"], input[type="text"], input[type="password"], input[type="number"], select`, Props: []Property{
			{"width", "100%"},
			{"min-width", "0"},
			{"padding", "7px 8px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "7px"},
			{"background", "Canvas"},
			{"color", "CanvasText"},
			{"font", "inherit"},
			{"font-size", "11px"},
		}},
		{Selector: ".top-chatters", Props: []Property{
			{"display", "grid"},
			{"gap", "6px"},
			{"margin-top", "8px"},
		}},
		{Selector: ".top-chatters.empty", Props: []Property{
			{"color", "var(--muted)"},
			{"font-size", "12px"},
		}},
		{Selector: ".top-chatters-actions", Props: []Property{
			{"display", "flex"},
			{"justify-content", "flex-end"},
			{"gap", "9px"},
			{"margin-top", "7px"},
		}},
		{Selector: ".top-chatters-actions[hidden]", Props: []Property{{"display", "none"}}},
		{Selector: ".top-chatter-link", Props: []Property{
			{"padding", "0"},
			{"color", "var(--accent)"},
			{"background", "transparent"},
			{"border", "0"},
			{"border-radius", "0"},
			{"font-weight", "700"},
		}},
		{Selector: ".top-chatter-link:hover", Props: []Property{{"text-decoration", "underline"}}},
		{Selector: ".chatter-row", Props: []Property{
			{"display", "grid"},
			{"grid-template-columns", "minmax(0, 1fr) auto auto"},
			{"align-items", "center"},
			{"gap", "7px"},
			{"padding", "7px 8px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "8px"},
			{"background", "Canvas"},
		}},
		{Selector: ".chatter-name", Props: []Property{
			{"min-width", "0"},
			{"overflow", "hidden"},
			{"text-overflow", "ellipsis"},
			{"white-space", "nowrap"},
			{"font-size", "11px"},
			{"font-weight", "800"},
		}},
		{Selector: ".chatter-metrics", Props: []Property{
			{"color", "var(--muted)"},
			{"font-size", "10px"},
			{"white-space", "nowrap"},
		}},
		{Selector: ".mute-toggle", Props: []Property{
			{"display", "flex"},
			{"align-items", "center"},
			{"gap", "4px"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
		}},
		{Selector: "#recognize-song", Props: []Property{
			{"width", "100%"},
			{"margin-top", "10px"},
		}},
		{Selector: ".song-result", Props: []Property{
			{"margin-top", "9px"},
			{"padding", "9px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "9px"},
			{"background", "Canvas"},
			{"font-size", "11px"},
			{"line-height", "1.45"},
		}},
		{Selector: ".song-result strong, .song-result span, .song-result a", Props: []Property{{"display", "block"}}},
		{Selector: ".song-result a", Props: []Property{
			{"margin-top", "4px"},
			{"color", "var(--accent)"},
			{"overflow-wrap", "anywhere"},
		}},
		{Selector: ".modal-backdrop", Props: []Property{
			{"position", "fixed"},
			{"inset", "0"},
			{"z-index", "100"},
			{"padding", "14px"},
			{"background", "color-mix(in srgb, CanvasText 42%, transparent)"},
			{"overflow", "auto"},
		}},
		{Selector: ".modal", Props: []Property{
			{"width", "min(520px, 100%)"},
			{"max-height", "calc(100vh - 28px)"},
			{"margin", "0 auto"},
			{"overflow", "auto"},
			{"background", "Canvas"},
		}},
		{Selector: ".audience-list, .chat-history-list, .recommendation-list", Props: []Property{
			{"display", "grid"},
			{"gap", "7px"},
			{"margin-top", "9px"},
		}},
		{Selector: ".chat-history-row", Props: []Property{
			{"padding", "8px 9px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "9px"},
			{"background", "var(--surface)"},
			{"font-size", "11px"},
			{"line-height", "1.4"},
			{"overflow-wrap", "anywhere"},
		}},
		{Selector: ".chat-history-meta", Props: []Property{
			{"display", "block"},
			{"margin-bottom", "3px"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
		}},
		{Selector: ".audience-row", Props: []Property{
			{"display", "grid"},
			{"gap", "6px"},
			{"padding", "9px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "9px"},
			{"background", "var(--surface)"},
		}},
		{Selector: ".audience-row-head", Props: []Property{
			{"display", "flex"},
			{"align-items", "center"},
			{"justify-content", "space-between"},
			{"gap", "8px"},
		}},
		{Selector: ".audience-row select", Props: []Property{
			{"width", "auto"},
			{"max-width", "170px"},
		}},
		{Selector: ".audience-metrics", Props: []Property{
			{"color", "var(--muted)"},
			{"font-size", "10px"},
			{"line-height", "1.45"},
		}},
		{Selector: ".option-row", Props: []Property{
			{"display", "flex"},
			{"align-items", "flex-start"},
			{"gap", "7px"},
			{"margin-top", "8px"},
			{"color", "var(--muted)"},
			{"font-size", "11px"},
			{"line-height", "1.35"},
		}},
		{Selector: ".option-row input", Props: []Property{
			{"margin", "1px 0 0"},
			{"accent-color", "var(--accent)"},
		}},
		{Selector: ".auto-chat-refresh", Props: []Property{{"align-items", "center"}}},
		{Selector: ".external-speech-trigger-row", Props: []Property{{"align-items", "center"}}},
		{Selector: ".external-speech-trigger-row label", Props: []Property{
			{"display", "flex"},
			{"align-items", "center"},
			{"gap", "7px"},
		}},
		{Selector: `.external-speech-trigger-row input[type="text"]`, Props: []Property{
			{"width", "48px"},
			{"margin-left", "3px"},
			{"padding", "3px 4px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "6px"},
			{"background", "Canvas"},
			{"color", "CanvasText"},
			{"font", "inherit"},
			{"font-size", "11px"},
		}},
		{Selector: `.auto-chat-refresh input[type="number"]`, Props: []Property{
			{"width", "48px"},
			{"margin-left", "3px"},
			{"padding", "3px 4px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "6px"},
			{"background", "Canvas"},
			{"color", "CanvasText"},
			{"font", "inherit"},
			{"font-size", "11px"},
		}},
		{Selector: `.quick-recover-setting input[type="number"]`, Props: []Property{
			{"width", "48px"},
			{"margin-left", "3px"},
			{"padding", "3px 4px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "6px"},
			{"background", "Canvas"},
			{"color", "CanvasText"},
			{"font", "inherit"},
			{"font-size", "11px"},
		}},
		{Selector: ".audio-note", Props: []Property{{"margin", "1px 0 0"}}},
		{Selector: ".profile-info", Props: []Property{
			{"display", "grid"},
			{"gap", "8px"},
			{"margin-top", "11px"},
		}},
		{Selector: ".profile-heading", Props: []Property{
			{"margin", "0"},
			{"font-size", "14px"},
			{"font-weight", "800"},
		}},
		{Selector: ".profile-handle, .profile-bio", Props: []Property{
			{"margin", "0"},
			{"color", "var(--muted)"},
			{"font-size", "11px"},
			{"line-height", "1.45"},
			{"white-space", "pre-wrap"},
		}},
		{Selector: ".profile-stats", Props: []Property{
			{"display", "grid"},
			{"grid-template-columns", "repeat(3, minmax(0, 1fr))"},
			{"gap", "6px"},
		}},
		{Selector: ".profile-stat", Props: []Property{
			{"padding", "7px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "8px"},
			{"background", "Canvas"},
		}},
		{Selector: ".profile-stat strong, .profile-stat span", Props: []Property{{"display", "block"}}},
		{Selector: ".profile-stat span", Props: []Property{
			{"margin-top", "2px"},
			{"color", "var(--muted)"},
			{"font-size", "9px"},
			{"text-transform", "uppercase"},
		}},
		{Selector: ".summary-info", Props: []Property{
			{"margin-top", "10px"},
			{"padding-top", "9px"},
			{"border-top", "1px solid var(--border)"},
			{"font-size", "11px"},
			{"line-height", "1.45"},
		}},
		{Selector: ".summary-text", Props: []Property{
			{"margin", "6px 0 0"},
			{"white-space", "pre-wrap"},
		}},
		{Selector: ".recommendation-controls", Props: []Property{
			{"display", "grid"},
			{"grid-template-columns", "minmax(70px, .7fr) minmax(150px, 1.3fr)"},
			{"gap", "8px"},
			{"margin-top", "10px"},
		}},
		{Selector: ".recommendation-controls label", Props: []Property{
			{"display", "grid"},
			{"gap", "4px"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
		}},
		{Selector: ".recommendation-list.empty", Props: []Property{
			{"display", "block"},
			{"color", "var(--muted)"},
			{"font-size", "12px"},
		}},
		{Selector: ".recommendation-row", Props: []Property{
			{"padding", "9px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "9px"},
			{"background", "Canvas"},
		}},
		{Selector: ".recommendation-head", Props: []Property{
			{"display", "flex"},
			{"align-items", "flex-start"},
			{"justify-content", "space-between"},
			{"gap", "8px"},
		}},
		{Selector: ".recommendation-name", Props: []Property{
			{"min-width", "0"},
			{"margin", "0"},
			{"font-size", "11px"},
			{"font-weight", "800"},
			{"overflow-wrap", "anywhere"},
		}},
		{Selector: ".recommendation-viewers", Props: []Property{
			{"flex", "0 0 auto"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
			{"font-variant-numeric", "tabular-nums"},
		}},
		{Selector: ".recommendation-description", Props: []Property{
			{"margin", "5px 0 0"},
			{"color", "var(--muted)"},
			{"font-size", "10px"},
			{"line-height", "1.4"},
			{"overflow-wrap", "anywhere"},
		}},
		{Selector: ".recommendation-link", Props: []Property{
			{"display", "inline-block"},
			{"margin-top", "6px"},
			{"color", "var(--accent)"},
			{"font-size", "11px"},
			{"font-weight", "700"},
		}},
		{Selector: ".list", Props: []Property{
			{"display", "grid"},
			{"gap", "8px"},
			{"margin-top", "11px"},
			{"max-height", "300px"},
			{"overflow", "auto"},
		}},
		{Selector: ".list.empty", Props: []Property{
			{"display", "block"},
			{"color", "var(--muted)"},
			{"font-size", "12px"},
		}},
		{Selector: ".item", Props: []Property{
			{"padding", "10px"},
			{"border", "1px solid var(--border)"},
			{"border-radius", "9px"},
			{"background", "Canvas"},
		}},
		{Selector: ".item-head", Props: []Property{
			{"display", "flex"},
			{"align-items", "center"},
			{"justify-content", "space-between"},
			{"gap", "8px"},
		}},
		{Selector: ".item-title", Props: []Property{
			{"font-size", "12px"},
			{"font-weight", "800"},
		}},
		{Selector: ".item-meta, .item-url, .caption-meta", Props: []Property{
			{"color", "var(--muted)"},
			{"font-size", "10px"},
		}},
		{Selector: ".item-url", Props: []Property{
			{"margin-top", "6px"},
			{"overflow-wrap", "anywhere"},
			{"max-height", "42px"},
			{"overflow", "hidden"},
		}},
		{Selector: ".copy", Props: []Property{
			{"flex", "0 0 auto"},
			{"padding", "6px 8px"},
		}},
		{Selector: ".caption-text", Props: []Property{
			{"margin", "5px 0 0"},
			{"white-space", "pre-wrap"},
			{"font-size", "12px"},
			{"line-height", "1.4"},
		}},
		{Selector: ".inline-status, .notice", Props: []Property{
			{"min-height", "17px"},
			{"margin", "9px 0 0"},
			{"color", "var(--muted)"},
			{"font-size", "11px"},
		}},
		{Selector: ".action-status", Props: []Property{{"line-height", "1.4"}}},
		{Selector: ".reset-note", Props: []Property{{"margin", "7px 0 0"}}},
		{Selector: ".notice", Props: []Property{
			{"margin", "0 3px 8px"},
			{"color", "var(--bad)"},
		}},
		{Selector: ".section-title.header-controls", Props: []Property{
			{"flex-wrap", "nowrap"},
			{"align-items", "flex-start"},
		}},
		{Selector: ".header-controls > .title-actions", Props: []Property{
			{"margin-inline-start", "auto"},
			{"flex-wrap", "nowrap"},
			{"flex-shrink", "0"},
		}},
		{Selector: ".header-controls > .title-actions input[type=\"checkbox\"]", Props: []Property{{"margin", "0"}}},
		{Selector: ".connection-status", Props: []Property{
			{"display", "flex"},
			{"align-items", "center"},
			{"gap", "8px"},
		}},
	}

	// Media queries
	ss.MediaRules = []MediaQuery{
		{
			Condition: "(min-width: 430px)",
			Rules: []Rule{
				{Selector: ".speech-settings", Props: []Property{{"grid-template-columns", "1fr 1fr"}}},
				{Selector: ".speech-settings label:first-child", Props: []Property{{"grid-column", "1 / -1"}}},
			},
		},
		{
			Condition: "(prefers-reduced-motion: reduce)",
			Rules: []Rule{
				{Selector: "*", Props: []Property{{"scroll-behavior", "auto !important"}}},
			},
		},
	}

	// Comments
	ss.Comments = []string{
		"Header controls remain in one ordered group at the upper right.",
	}

	return ss
}

func (ss *Stylesheet) Render() string {
	var b strings.Builder
	w := bufio.NewWriter(&b)

	// Write comments first
	for _, c := range ss.Comments {
		fmt.Fprintf(w, "/* %s */\n", c)
	}
	if len(ss.Comments) > 0 {
		fmt.Fprintln(w)
	}

	// :root block
	fmt.Fprintln(w, ":root {")
	for _, p := range ss.RootVars {
		fmt.Fprintf(w, "  %s: %s;\n", p.Name, p.Value)
	}
	fmt.Fprintln(w, "}")
	fmt.Fprintln(w)

	// Regular rules
	for _, rule := range ss.Rules {
		writeRule(w, rule)
		fmt.Fprintln(w)
	}

	// Media queries
	for _, mq := range ss.MediaRules {
		fmt.Fprintf(w, "@media %s {\n", mq.Condition)
		for _, rule := range mq.Rules {
			writeRule(w, rule)
			fmt.Fprintln(w)
		}
		fmt.Fprintln(w, "}")
		fmt.Fprintln(w)
	}

	w.Flush()
	return strings.TrimRight(b.String(), "\n") + "\n"
}

func writeRule(w *bufio.Writer, rule Rule) {
	fmt.Fprintf(w, "%s {\n", rule.Selector)
	for _, p := range rule.Props {
		fmt.Fprintf(w, "  %s: %s;\n", p.Name, p.Value)
	}
	fmt.Fprint(w, "}")
}
