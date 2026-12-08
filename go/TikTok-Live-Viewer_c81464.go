// abstraction-provenance: {"artifact_sha256": "b38da1a4a59f7370314cc5f5558e424a04f4e22320fbf2f0d402103656933547", "source_sha256": "c8146438182107f57b481d4784efc2cba13328547606f19be59622815ceec21d", "target_language": "go"}
// TikTok-Live-Viewer.css — portiert nach go
// Quelle: css, Projects@abstractions:css/TikTok-Live-Viewer.css
// Erzeugt: 2026-12-08 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

// Node ist ein Knoten im CSS-Dokumentbaum.
type Node interface {
	Render(b *strings.Builder, indent int)
}

// Decl ist eine einzelne Deklaration (Eigenschaft: Wert).
type Decl struct {
	Prop  string
	Value string
}

func (d Decl) Render(b *strings.Builder, indent int) {
	b.WriteString(strings.Repeat("  ", indent))
	b.WriteString(d.Prop)
	b.WriteString(": ")
	b.WriteString(d.Value)
	b.WriteString(";\n")
}

// Rule ist ein Regelblock mit Selektor und Deklarationen.
type Rule struct {
	Selector string
	Decls    []Decl
}

func (r Rule) Render(b *strings.Builder, indent int) {
	pad := strings.Repeat("  ", indent)
	b.WriteString(pad)
	b.WriteString(r.Selector)
	b.WriteString(" {\n")
	for _, d := range r.Decls {
		d.Render(b, indent+1)
	}
	b.WriteString(pad)
	b.WriteString("}\n")
}

// Media ist eine @media-Regel, die weitere Regeln enthaelt.
type Media struct {
	Query string
	Rules []Node
}

func (m Media) Render(b *strings.Builder, indent int) {
	pad := strings.Repeat("  ", indent)
	b.WriteString(pad)
	b.WriteString("@media ")
	b.WriteString(m.Query)
	b.WriteString(" {\n")
	for _, n := range m.Rules {
		n.Render(b, indent+1)
	}
	b.WriteString(pad)
	b.WriteString("}\n")
}

// KeyframeStep ist ein Einzelschritt innerhalb von @keyframes.
type KeyframeStep struct {
	Selector string
	Decls    []Decl
}

// Keyframes ist eine @keyframes-Regel.
type Keyframes struct {
	Name  string
	Steps []KeyframeStep
}

func (k Keyframes) Render(b *strings.Builder, indent int) {
	pad := strings.Repeat("  ", indent)
	b.WriteString(pad)
	b.WriteString("@keyframes ")
	b.WriteString(k.Name)
	b.WriteString(" {\n")
	for _, s := range k.Steps {
		spad := strings.Repeat("  ", indent+1)
		b.WriteString(spad)
		b.WriteString(s.Selector)
		b.WriteString(" {\n")
		for _, d := range s.Decls {
			d.Render(b, indent+2)
		}
		b.WriteString(spad)
		b.WriteString("}\n")
	}
	b.WriteString(pad)
	b.WriteString("}\n")
}

// Comment ist ein CSS-Kommentar.
type Comment struct {
	Text string
}

func (c Comment) Render(b *strings.Builder, indent int) {
	b.WriteString(strings.Repeat("  ", indent))
	b.WriteString("/* ")
	b.WriteString(c.Text)
	b.WriteString(" */\n")
}

// d ist eine Kurzschreibweise fuer eine Deklaration.
func d(prop, value string) Decl {
	return Decl{Prop: prop, Value: value}
}

// rule ist eine Kurzschreibweise fuer einen Regelblock.
func rule(selector string, decls ...Decl) Rule {
	return Rule{Selector: selector, Decls: decls}
}

// buildStylesheet baut den vollstaendigen CSS-Dokumentbaum auf.
func buildStylesheet() []Node {
	return []Node{
		Comment{`abstraction-provenance: {"artifact_sha256": "70da82c58cd957e20868d93eb2a9bffbef173e362c08f2b66b14fcd8932e1daf", "source_sha256": "83117e76f05b08bc4554d3f4feb0f928c62429bbccc6f556ec336643a33b2a1a", "target_language": "css"}`},
		Comment{"TikTok-Live-Viewer.html — portiert nach css"},
		Comment{"Quelle: html, Projects@Telegram-Monitor:TikTok-Live-Viewer.html"},
		Comment{"Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"},

		rule(":root",
			d("--bg", "#0f1115"),
			d("--card", "#171a21"),
			d("--line", "#262b36"),
			d("--text", "#f2f4f8"),
			d("--muted", "#9aa3b2"),
			d("--tt", "#fe2c55"),
			d("--ok", "#22c55e"),
			d("--warn", "#f59e0b"),
			d("color-scheme", "dark"),
		),

		Media{
			Query: "(prefers-color-scheme: light)",
			Rules: []Node{
				rule(":root",
					d("--bg", "#f6f7f9"),
					d("--card", "#fff"),
					d("--line", "#e3e6ea"),
					d("--text", "#16191d"),
					d("--muted", "#6b7280"),
				),
			},
		},

		rule("*",
			d("box-sizing", "border-box"),
		),

		rule("body",
			d("margin", "0"),
			d("background", "var(--bg)"),
			d("color", "var(--text)"),
			d("font", `15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif`),
		),

		rule(".wrap",
			d("max-width", "1180px"),
			d("margin", "0 auto"),
			d("padding", "16px"),
		),

		rule("header",
			d("display", "flex"),
			d("gap", "12px"),
			d("align-items", "center"),
			d("flex-wrap", "wrap"),
			d("margin-bottom", "12px"),
		),

		rule("h1",
			d("font-size", "17px"),
			d("margin", "0"),
			d("font-weight", "650"),
		),

		rule(".badge",
			d("display", "inline-flex"),
			d("align-items", "center"),
			d("gap", "6px"),
			d("font-size", "11.5px"),
			d("font-weight", "700"),
			d("padding", "3px 10px"),
			d("border-radius", "99px"),
			d("background", "#2a2f3a"),
			d("color", "var(--muted)"),
		),

		rule(".badge.live",
			d("background", "var(--tt)"),
			d("color", "#fff"),
		),

		rule(".badge .dot",
			d("width", "6px"),
			d("height", "6px"),
			d("border-radius", "50%"),
			d("background", "currentColor"),
		),

		rule(".badge.live .dot",
			d("animation", "pulse 1.6s infinite"),
		),

		Keyframes{
			Name: "pulse",
			Steps: []KeyframeStep{
				{
					Selector: "0%, 100%",
					Decls:    []Decl{d("opacity", "1")},
				},
				{
					Selector: "50%",
					Decls:    []Decl{d("opacity", ".25")},
				},
			},
		},

		rule("input, select, button",
			d("font", "inherit"),
			d("border-radius", "8px"),
			d("border", "1px solid var(--line)"),
			d("background", "var(--card)"),
			d("color", "var(--text)"),
			d("padding", "9px 12px"),
		),

		rule("input",
			d("min-width", "220px"),
		),

		rule("button",
			d("cursor", "pointer"),
			d("font-weight", "600"),
		),

		rule("button.primary",
			d("background", "var(--tt)"),
			d("border-color", "var(--tt)"),
			d("color", "#fff"),
		),

		rule(".row",
			d("display", "flex"),
			d("gap", "8px"),
			d("flex-wrap", "wrap"),
			d("align-items", "center"),
			d("margin-bottom", "10px"),
		),

		rule(".grid",
			d("display", "grid"),
			d("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)"),
			d("gap", "14px"),
		),

		Media{
			Query: "(max-width: 900px)",
			Rules: []Node{
				rule(".grid",
					d("grid-template-columns", "1fr"),
				),
			},
		},

		rule(".card",
			d("background", "var(--card)"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "12px"),
			d("padding", "14px"),
		),

		rule(".player",
			d("position", "relative"),
			d("width", "100%"),
			d("aspect-ratio", "9/16"),
			d("max-height", "80vh"),
			d("background", "#000"),
			d("border-radius", "12px"),
			d("overflow", "hidden"),
			d("border", "1px solid var(--line)"),
		),

		rule(".player iframe",
			d("position", "absolute"),
			d("inset", "0"),
			d("width", "100%"),
			d("height", "100%"),
			d("border", "0"),
		),

		rule(".ph",
			d("position", "absolute"),
			d("inset", "0"),
			d("display", "flex"),
			d("flex-direction", "column"),
			d("gap", "10px"),
			d("align-items", "center"),
			d("justify-content", "center"),
			d("color", "var(--muted)"),
			d("text-align", "center"),
			d("padding", "26px"),
		),

		rule("h2",
			d("font-size", "11.5px"),
			d("text-transform", "uppercase"),
			d("letter-spacing", ".05em"),
			d("color", "var(--muted)"),
			d("margin", "0 0 8px"),
			d("font-weight", "650"),
		),

		rule(".meta",
			d("color", "var(--muted)"),
			d("font-size", "13px"),
		),

		rule(".strong",
			d("color", "var(--text)"),
			d("font-weight", "600"),
		),

		rule(".stream",
			d("display", "flex"),
			d("gap", "10px"),
			d("padding", "6px 0"),
			d("border-bottom", "1px solid var(--line)"),
			d("font-size", "13px"),
		),

		rule(".stream:last-child",
			d("border-bottom", "0"),
		),

		rule(".stream .when",
			d("color", "var(--muted)"),
			d("white-space", "nowrap"),
			d("font-variant-numeric", "tabular-nums"),
		),

		rule(".stream .t",
			d("flex", "1"),
			d("min-width", "0"),
			d("overflow", "hidden"),
			d("text-overflow", "ellipsis"),
			d("white-space", "nowrap"),
		),

		rule(".stream.now",
			d("color", "var(--tt)"),
			d("font-weight", "650"),
		),

		rule(".hint",
			d("font-size", "12.5px"),
			d("color", "var(--muted)"),
			d("line-height", "1.45"),
			d("margin-top", "10px"),
		),

		rule("a",
			d("color", "var(--tt)"),
		),

		rule("a:hover",
			d("text-decoration", "underline"),
		),

		rule("code",
			d("background", "rgba(127, 127, 127, .15)"),
			d("padding", "1px 5px"),
			d("border-radius", "4px"),
			d("font-size", "12.5px"),
			d("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"),
		),
	}
}

func main() {
	out := flag.String("o", "TikTok-Live-Viewer.css", "Pfad der zu schreibenden CSS-Datei")
	flag.Parse()

	nodes := buildStylesheet()

	var b strings.Builder
	for i, n := range nodes {
		if i > 0 {
			_, prevIsComment := nodes[i-1].(Comment)
			_, curIsComment := n.(Comment)
			// Aufeinanderfolgende Kommentarzeilen bleiben ohne Leerzeile.
			if !(prevIsComment && curIsComment) {
				b.WriteString("\n")
			}
		}
		n.Render(&b, 0)
	}

	if err := os.WriteFile(*out, []byte(b.String()), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Schreiben von %s: %v\n", *out, err)
		os.Exit(1)
	}
}
