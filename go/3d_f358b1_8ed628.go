// abstraction-provenance: {"artifact_sha256": "dec02c26ec6bb389321501de7c64cd9615c16256d17138b5fd40e82c935c692e", "source_sha256": "8ed6289e8d1c0fa01f8cf209f2340371d958291a22699623bc6eaab25b8994fc", "target_language": "go"}
// 3d_f358b1.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_f358b1.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

// decl ist eine einzelne CSS-Deklaration der Form "eigenschaft:wert".
type decl struct {
	prop  string
	value string
}

// rule ist ein Regelblock aus Selektor und Deklarationen.
type rule struct {
	selector string
	decls    []decl
}

// media ist eine @media-Umgebung, die ihrerseits Regelbloecke enthaelt.
type media struct {
	query string
	rules []rule
}

// comment ist ein CSS-Kommentar.
type comment struct {
	text string
}

// node ist alles, was sich in ein Stylesheet rendern laesst.
type node interface {
	render(b *strings.Builder, indent int)
}

// d ist eine Kurzschreibweise zum Erzeugen einer Deklaration.
func d(prop, value string) decl { return decl{prop: prop, value: value} }

// r ist eine Kurzschreibweise zum Erzeugen eines Regelblocks.
func r(selector string, decls ...decl) rule { return rule{selector: selector, decls: decls} }

func (x rule) render(b *strings.Builder, indent int) {
	pad := strings.Repeat("  ", indent)
	b.WriteString(pad)
	b.WriteString(x.selector)
	b.WriteString("{\n")
	for _, dd := range x.decls {
		b.WriteString(pad)
		b.WriteString("  ")
		b.WriteString(dd.prop)
		b.WriteString(":")
		b.WriteString(dd.value)
		b.WriteString(";\n")
	}
	b.WriteString(pad)
	b.WriteString("}\n")
}

func (m media) render(b *strings.Builder, indent int) {
	pad := strings.Repeat("  ", indent)
	b.WriteString(pad)
	b.WriteString("@media ")
	b.WriteString(m.query)
	b.WriteString("{\n")
	for _, rr := range m.rules {
		rr.render(b, indent+1)
	}
	b.WriteString(pad)
	b.WriteString("}\n")
}

func (c comment) render(b *strings.Builder, indent int) {
	pad := strings.Repeat("  ", indent)
	b.WriteString(pad)
	b.WriteString("/* ")
	b.WriteString(c.text)
	b.WriteString(" */\n")
}

// stylesheet ist die geordnete Sammlung aller Knoten des Dokuments.
type stylesheet struct {
	items []node
}

func (s stylesheet) String() string {
	var b strings.Builder
	for i, it := range s.items {
		it.render(&b, 0)
		if i < len(s.items)-1 {
			b.WriteString("\n")
		}
	}
	return b.String()
}

// build erzeugt die Struktur des Stylesheets 3d_f358b1.css.
func build() stylesheet {
	return stylesheet{items: []node{
		comment{`abstraction-provenance: {"artifact_sha256": "b5fed5a8788a1a0f2f20874eb7e1ad11fcaeac7a72fb5d0b60c5da8f093ebea6", "source_sha256": "f358b11a77df0b448606016b4bebe36f1bbeb63039d30369ebe5c1689f0faff9", "target_language": "css"}`},
		comment{"3d.html — portiert nach css"},
		comment{"Quelle: html, Projects@Telegram-Monitor:public/3d.html"},
		comment{"Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"},

		// Farbvariablen fuer den hellen Modus.
		r(":root",
			d("--bg", "#fbfaf7"),
			d("--panel", "#fff"),
			d("--line", "#e6e3dc"),
			d("--text", "#16191d"),
			d("--muted", "#5f6773"),
			d("--ac", "#2481cc"),
			d("--buehne", "#0e1420"),
			d("--buehne-line", "#1d2739"),
			d("color-scheme", "light"),
		),

		// Farbvariablen fuer den dunklen Modus.
		media{query: "(prefers-color-scheme: dark)", rules: []rule{
			r(":root",
				d("--bg", "#0f1115"),
				d("--panel", "#171a21"),
				d("--line", "#262b36"),
				d("--text", "#f2f4f8"),
				d("--muted", "#9aa3b2"),
				d("color-scheme", "dark"),
			),
		}},

		r("*",
			d("box-sizing", "border-box"),
		),

		r("body",
			d("margin", "0"),
			d("background", "var(--bg)"),
			d("color", "var(--text)"),
			d("font", `15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif`),
		),

		r(".wrap",
			d("max-width", "1240px"),
			d("margin", "0 auto"),
			d("padding", "34px 22px 60px"),
		),

		r(".technik",
			d("font-size", "12px"),
			d("font-weight", "700"),
			d("letter-spacing", ".1em"),
			d("text-transform", "uppercase"),
			d("color", "var(--ac)"),
			d("margin", "0 0 10px"),
		),

		r("h1",
			d("font-size", "clamp(30px,5vw,52px)"),
			d("line-height", "1.05"),
			d("margin", "0 0 14px"),
			d("letter-spacing", "-.03em"),
		),

		r(".lede",
			d("font-size", "16.5px"),
			d("color", "var(--muted)"),
			d("max-width", "62ch"),
			d("margin", "0 0 26px"),
		),

		r(".raster",
			d("display", "grid"),
			d("grid-template-columns", "minmax(0,1fr) 288px"),
			d("gap", "18px"),
			d("align-items", "start"),
		),

		// Einspaltiges Layout auf schmalen Bildschirmen.
		media{query: "(max-width:880px)", rules: []rule{
			r(".raster",
				d("grid-template-columns", "1fr"),
			),
		}},

		r(".buehne",
			d("position", "relative"),
			d("background", "var(--buehne)"),
			d("border-radius", "14px"),
			d("overflow", "hidden"),
			d("min-height", "520px"),
			d("aspect-ratio", "16/11"),
		),

		r(".buehne canvas",
			d("display", "block"),
			d("width", "100%"),
			d("height", "100%"),
		),

		r(".knoepfe",
			d("position", "absolute"),
			d("top", "14px"),
			d("right", "14px"),
			d("display", "flex"),
			d("gap", "8px"),
			d("z-index", "2"),
		),

		r("button",
			d("font", "inherit"),
			d("font-size", "14px"),
			d("font-weight", "650"),
			d("padding", "9px 14px"),
			d("border-radius", "9px"),
			d("border", "1px solid var(--line)"),
			d("background", "var(--panel)"),
			d("color", "var(--text)"),
			d("cursor", "pointer"),
		),

		r("button:hover",
			d("border-color", "var(--ac)"),
		),

		r(`button[aria-pressed="true"]`,
			d("background", "var(--ac)"),
			d("border-color", "var(--ac)"),
			d("color", "#fff"),
		),

		r(".karte",
			d("background", "var(--panel)"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "14px"),
			d("padding", "20px"),
		),

		r(".karte h2",
			d("font-size", "11px"),
			d("font-weight", "700"),
			d("letter-spacing", ".09em"),
			d("text-transform", "uppercase"),
			d("color", "var(--muted)"),
			d("margin", "0 0 12px"),
		),

		r(".karte h3",
			d("font-size", "23px"),
			d("margin", "0 0 4px"),
			d("letter-spacing", "-.02em"),
		),

		r(".karte .sub",
			d("color", "var(--muted)"),
			d("margin", "0 0 18px"),
			d("font-size", "14.5px"),
		),

		r(".feld",
			d("border-top", "1px solid var(--line)"),
			d("padding", "12px 0 0"),
			d("margin", "0 0 12px"),
		),

		r(".feld dt",
			d("font-size", "11px"),
			d("font-weight", "700"),
			d("letter-spacing", ".08em"),
			d("text-transform", "uppercase"),
			d("color", "var(--muted)"),
			d("margin", "0 0 3px"),
		),

		r(".feld dd",
			d("margin", "0"),
			d("font-weight", "650"),
		),

		r(".blaettern",
			d("display", "flex"),
			d("gap", "8px"),
			d("margin-top", "16px"),
		),

		r(".blaettern button",
			d("flex", "1"),
			d("text-align", "center"),
			d("line-height", "1.25"),
			d("padding", "11px 8px"),
		),

		r(".legende",
			d("display", "flex"),
			d("gap", "22px"),
			d("flex-wrap", "wrap"),
			d("margin", "16px 0 0"),
			d("font-size", "13.5px"),
			d("color", "var(--muted)"),
		),

		r(".legende span",
			d("display", "inline-flex"),
			d("align-items", "center"),
			d("gap", "9px"),
		),

		r(".strich",
			d("width", "30px"),
			d("height", "0"),
			d("border-top-width", "3px"),
			d("border-top-style", "solid"),
			d("display", "inline-block"),
		),

		r(".fuss",
			d("margin", "14px 0 0"),
			d("font-size", "13px"),
			d("color", "var(--muted)"),
			d("max-width", "80ch"),
		),

		r(".fehler",
			d("padding", "40px"),
			d("text-align", "center"),
			d("color", "var(--muted)"),
		),

		r("a",
			d("color", "var(--ac)"),
		),
	}}
}

func main() {
	out := flag.String("o", "3d_f358b1.css", `Pfad der Zieldatei ("-" schreibt nach stdout)`)
	flag.Parse()

	path := *out
	if flag.NArg() > 0 && path == "3d_f358b1.css" {
		path = flag.Arg(0)
	}

	css := build().String()

	if path == "-" {
		fmt.Print(css)
		return
	}

	if err := os.WriteFile(path, []byte(css), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Schreiben von %s: %v\n", path, err)
		os.Exit(1)
	}
}
