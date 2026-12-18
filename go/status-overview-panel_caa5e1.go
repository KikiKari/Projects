// abstraction-provenance: {"artifact_sha256": "9e95773a7275432c477bb59b291ca8bc2d722c82f3f58feec07cac3ec6297fbb", "source_sha256": "caa5e1eb5eafa12d27e2f5598f79ab28ec8331bd8906b06077fb360657f28245", "target_language": "go"}
// status-overview-panel.css — portiert nach go
// Quelle: css, Projects@TikTok-Live-Companion:plugin-source/browser-extension/status-overview-panel.css
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"strings"
)

type Declaration struct {
	Property string
	Value    string
}

type Rule struct {
	Selector     string
	Declarations []Declaration
	BlankBefore  bool
}

func (r Rule) String() string {
	var b strings.Builder
	b.WriteString(r.Selector)
	b.WriteString(" { ")
	for i, d := range r.Declarations {
		if i > 0 {
			b.WriteString(" ")
		}
		b.WriteString(d.Property)
		b.WriteString(":")
		b.WriteString(d.Value)
		b.WriteString(";")
	}
	b.WriteString(" }")
	return b.String()
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: status-overview-panel <output.css>")
		os.Exit(1)
	}
	outPath := os.Args[1]

	rules := []Rule{
		{
			Selector: ".overview-row",
			Declarations: []Declaration{
				{"display", "grid"},
				{"grid-template-columns", "24px minmax(0,1fr) 11px 22px auto"},
				{"gap", "7px"},
				{"align-items", "center"},
				{"margin", "6px 0"},
			},
		},
		{
			Selector: ".overview-row input",
			Declarations: []Declaration{
				{"min-width", "0"},
				{"width", "100%"},
			},
		},
		{
			Selector: ".overview-state",
			Declarations: []Declaration{
				{"width", "11px"},
				{"height", "11px"},
				{"border-radius", "50%"},
				{"background", "#888"},
			},
		},
		{
			Selector: ".overview-state.online",
			Declarations: []Declaration{
				{"background", "var(--good)"},
				{"box-shadow", "0 0 0 3px color-mix(in srgb, var(--good) 15%, transparent)"},
			},
		},
		{
			Selector: ".overview-state.offline",
			Declarations: []Declaration{
				{"background", "var(--bad)"},
				{"box-shadow", "0 0 0 3px color-mix(in srgb, var(--bad) 15%, transparent)"},
			},
		},
		{
			Selector: ".overview-state.checking",
			Declarations: []Declaration{
				{"background", "var(--warn)"},
			},
		},
		{
			Selector: ".overview-state.error",
			Declarations: []Declaration{
				{"background", "#e6c200"},
			},
		},
		{
			Selector: ".overview-count",
			Declarations: []Declaration{
				{"font-size", "11px"},
				{"text-align", "center"},
				{"font-variant-numeric", "tabular-nums"},
			},
		},
		{
			Selector: ".overview-actions",
			Declarations: []Declaration{
				{"display", "grid"},
				{"grid-template-columns", "44px repeat(2,minmax(0,1fr))"},
				{"gap", "6px"},
				{"align-items", "stretch"},
			},
		},
		{
			Selector: ".overview-actions button",
			Declarations: []Declaration{
				{"min-width", "0"},
				{"padding", "8px 2px"},
				{"font-size", "11px"},
				{"white-space", "nowrap"},
			},
		},
		{
			Selector:    "#overview-rows",
			BlankBefore: true,
			Declarations: []Declaration{
				{"display", "flex"},
				{"flex-direction", "column"},
			},
		},
		{
			Selector: ".monitor-settings > label:not(.option-row)",
			Declarations: []Declaration{
				{"display", "block"},
				{"margin", "12px 0"},
			},
		},
		{
			Selector: ".monitor-settings .option-row input",
			Declarations: []Declaration{
				{"appearance", "auto"},
				{"width", "13px"},
				{"height", "13px"},
				{"min-width", "13px"},
				{"background", "none"},
			},
		},
		{
			Selector: ".overview-link",
			Declarations: []Declaration{
				{"padding", "8px 0"},
				{"border-bottom", "1px solid #bbb"},
				{"overflow-wrap", "anywhere"},
			},
		},
		{
			Selector: ".overview-link p",
			Declarations: []Declaration{
				{"margin", "4px 0"},
			},
		},
		{
			Selector:    ".overview-row .overview-retry",
			BlankBefore: true,
			Declarations: []Declaration{
				{"width", "24px"},
				{"min-width", "24px"},
				{"height", "26px"},
				{"min-height", "26px"},
				{"padding", "0"},
				{"background-image", "var(--icon-reset)"},
				{"background-size", "20px"},
				{"background-position", "center"},
				{"background-repeat", "no-repeat"},
			},
		},
		{
			Selector:    ".top-setting input",
			BlankBefore: true,
			Declarations: []Declaration{
				{"appearance", "auto"},
				{"-webkit-appearance", "checkbox"},
				{"width", "13px"},
				{"height", "13px"},
				{"min-width", "13px"},
				{"background", "none"},
			},
		},
		{
			Selector:    ".overview-visually-hidden",
			BlankBefore: true,
			Declarations: []Declaration{
				{"position", "absolute"},
				{"width", "1px"},
				{"height", "1px"},
				{"padding", "0"},
				{"margin", "-1px"},
				{"overflow", "hidden"},
				{"clip", "rect(0,0,0,0)"},
				{"white-space", "nowrap"},
				{"border", "0"},
			},
		},
		{
			Selector: ".overview-row[hidden]",
			Declarations: []Declaration{
				{"display", "none"},
			},
		},
	}

	var b strings.Builder
	for i, r := range rules {
		if r.BlankBefore && i > 0 {
			b.WriteString("\n")
		}
		b.WriteString(r.String())
		b.WriteString("\n")
	}

	if err := os.WriteFile(outPath, []byte(b.String()), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "error writing %s: %v\n", outPath, err)
		os.Exit(1)
	}
}
