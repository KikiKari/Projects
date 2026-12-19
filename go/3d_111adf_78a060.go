// abstraction-provenance: {"artifact_sha256": "1c72cd3e8b48b7352469df4938470c29604f34249c1bd5a4dc0178b4c656a618", "source_sha256": "78a0609ef754dbf7d5febd3f84528c99312484c2849efc2a8b8f79ee4a5792e3", "target_language": "go"}
// 3d_111adf.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_111adf.css
// Erzeugt: 2026-12-19 durch ABSTRACTIONS_MANAGER.py

//go:build ignore

// 3d_111adf.css — Erzeuger
// Portiert von CSS nach Go.
// Quelle: html, Projects@Weather-Check:public/3d.html
// Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

// decl ist eine einzelne CSS-Deklaration (Eigenschaft: Wert).
type decl struct {
	prop  string
	value string
}

// rule ist eine Regel mit Selektor und Deklarationsblock.
type rule struct {
	selector string
	decls    []decl
}

// media ist eine @media-Regel, die weitere Regeln umschliesst.
type media struct {
	query string
	rules []rule
}

// node ist alles, was sich als CSS ausgeben laesst.
type node interface {
	writeTo(b *strings.Builder, depth int)
}

func (r rule) writeTo(b *strings.Builder, depth int) {
	ind := strings.Repeat("  ", depth)
	b.WriteString(ind)
	b.WriteString(r.selector)
	b.WriteString(" {\n")
	for _, d := range r.decls {
		b.WriteString(ind)
		b.WriteString("  ")
		b.WriteString(d.prop)
		b.WriteString(": ")
		b.WriteString(d.value)
		b.WriteString(";\n")
	}
	b.WriteString(ind)
	b.WriteString("}\n")
}

func (m media) writeTo(b *strings.Builder, depth int) {
	ind := strings.Repeat("  ", depth)
	b.WriteString(ind)
	b.WriteString("@media ")
	b.WriteString(m.query)
	b.WriteString(" {\n")
	for _, r := range m.rules {
		r.writeTo(b, depth+1)
	}
	b.WriteString(ind)
	b.WriteString("}\n")
}

// kopf enthaelt die Herkunftskommentare des Dokuments.
const kopf = `/* abstraction-provenance: {"artifact_sha256": "2f3de4b836bb7acbce554cafb1872078b7cb29aafb1f6de9aa7764a02f9a2cdd", "source_sha256": "111adf6b9c65ce31302bda7f1c9a87ea50cbd03c92f40bbe5efb205927786223", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@Weather-Check:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */
`

// stylesheet baut die vollstaendige Regelliste des Dokuments auf.
func stylesheet() []node {
	return []node{
		rule{":root", []decl{
			{"--bg", "#fbfaf7"},
			{"--panel", "#fff"},
			{"--line", "#e6e3dc"},
			{"--text", "#16191d"},
			{"--muted", "#5f6773"},
			{"--ac", "#2481cc"},
			{"--buehne", "#0e1420"},
			{"--buehne-line", "#1d2739"},
			{"color-scheme", "light"},
		}},
		media{"(prefers-color-scheme: dark)", []rule{
			{":root", []decl{
				{"--bg", "#0f1115"},
				{"--panel", "#171a21"},
				{"--line", "#262b36"},
				{"--text", "#f2f4f8"},
				{"--muted", "#9aa3b2"},
				{"color-scheme", "dark"},
			}},
		}},
		rule{"*", []decl{
			{"box-sizing", "border-box"},
		}},
		rule{"body", []decl{
			{"margin", "0"},
			{"background", "var(--bg)"},
			{"color", "var(--text)"},
			{"font", `15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif`},
		}},
		rule{".wrap", []decl{
			{"max-width", "1240px"},
			{"margin", "0 auto"},
			{"padding", "34px 22px 60px"},
		}},
		rule{".technik", []decl{
			{"font-size", "12px"},
			{"font-weight", "700"},
			{"letter-spacing", ".1em"},
			{"text-transform", "uppercase"},
			{"color", "var(--ac)"},
			{"margin", "0 0 10px"},
		}},
		rule{"h1", []decl{
			{"font-size", "clamp(30px,5vw,52px)"},
			{"line-height", "1.05"},
			{"margin", "0 0 14px"},
			{"letter-spacing", "-.03em"},
		}},
		rule{".lede", []decl{
			{"font-size", "16.5px"},
			{"color", "var(--muted)"},
			{"max-width", "62ch"},
			{"margin", "0 0 26px"},
		}},
		rule{".raster", []decl{
			{"display", "grid"},
			{"grid-template-columns", "minmax(0,1fr) 288px"},
			{"gap", "18px"},
			{"align-items", "start"},
		}},
		media{"(max-width:880px)", []rule{
			{".raster", []decl{
				{"grid-template-columns", "1fr"},
			}},
		}},
		rule{".buehne", []decl{
			{"position", "relative"},
			{"background", "var(--buehne)"},
			{"border-radius", "14px"},
			{"overflow", "hidden"},
			{"min-height", "520px"},
			{"aspect-ratio", "16/11"},
		}},
		rule{".buehne canvas", []decl{
			{"display", "block"},
			{"width", "100%"},
			{"height", "100%"},
		}},
		rule{".knoepfe", []decl{
			{"position", "absolute"},
			{"top", "14px"},
			{"right", "14px"},
			{"display", "flex"},
			{"gap", "8px"},
			{"z-index", "2"},
		}},
		rule{"button", []decl{
			{"font", "inherit"},
			{"font-size", "14px"},
			{"font-weight", "650"},
			{"padding", "9px 14px"},
			{"border-radius", "9px"},
			{"border", "1px solid var(--line)"},
			{"background", "var(--panel)"},
			{"color", "var(--text)"},
			{"cursor", "pointer"},
		}},
		rule{"button:hover", []decl{
			{"border-color", "var(--ac)"},
		}},
		rule{`button[aria-pressed="true"]`, []decl{
			{"background", "var(--ac)"},
			{"border-color", "var(--ac)"},
			{"color", "#fff"},
		}},
		rule{".karte", []decl{
			{"background", "var(--panel)"},
			{"border", "1px solid var(--line)"},
			{"border-radius", "14px"},
			{"padding", "20px"},
		}},
		rule{".karte h2", []decl{
			{"font-size", "11px"},
			{"font-weight", "700"},
			{"letter-spacing", ".09em"},
			{"text-transform", "uppercase"},
			{"color", "var(--muted)"},
			{"margin", "0 0 12px"},
		}},
		rule{".karte h3", []decl{
			{"font-size", "23px"},
			{"margin", "0 0 4px"},
			{"letter-spacing", "-.02em"},
		}},
		rule{".karte .sub", []decl{
			{"color", "var(--muted)"},
			{"margin", "0 0 18px"},
			{"font-size", "14.5px"},
		}},
		rule{".feld", []decl{
			{"border-top", "1px solid var(--line)"},
			{"padding", "12px 0 0"},
			{"margin", "0 0 12px"},
		}},
		rule{".feld dt", []decl{
			{"font-size", "11px"},
			{"font-weight", "700"},
			{"letter-spacing", ".08em"},
			{"text-transform", "uppercase"},
			{"color", "var(--muted)"},
			{"margin", "0 0 3px"},
		}},
		rule{".feld dd", []decl{
			{"margin", "0"},
			{"font-weight", "650"},
		}},
		rule{".blaettern", []decl{
			{"display", "flex"},
			{"gap", "8px"},
			{"margin-top", "16px"},
		}},
		rule{".blaettern button", []decl{
			{"flex", "1"},
			{"text-align", "center"},
			{"line-height", "1.25"},
			{"padding", "11px 8px"},
		}},
		rule{".legende", []decl{
			{"display", "flex"},
			{"gap", "22px"},
			{"flex-wrap", "wrap"},
			{"margin", "16px 0 0"},
			{"font-size", "13.5px"},
			{"color", "var(--muted)"},
		}},
		rule{".legende span", []decl{
			{"display", "inline-flex"},
			{"align-items", "center"},
			{"gap", "9px"},
		}},
		rule{".strich", []decl{
			{"width", "30px"},
			{"height", "0"},
			{"border-top-width", "3px"},
			{"border-top-style", "solid"},
			{"display", "inline-block"},
		}},
		rule{".fuss", []decl{
			{"margin", "14px 0 0"},
			{"font-size", "13px"},
			{"color", "var(--muted)"},
			{"max-width", "80ch"},
		}},
		rule{".fehler", []decl{
			{"padding", "40px"},
			{"text-align", "center"},
			{"color", "var(--muted)"},
		}},
		rule{"a", []decl{
			{"color", "var(--ac)"},
		}},
	}
}

// render erzeugt den vollstaendigen CSS-Text.
func render() string {
	var b strings.Builder
	b.WriteString(kopf)
	b.WriteString("\n")
	for _, n := range stylesheet() {
		n.writeTo(&b, 0)
	}
	return b.String()
}

func main() {
	ziel := flag.String("o", "", "Pfad der Zieldatei (leer = Standardausgabe)")
	flag.StringVar(ziel, "out", "", "Pfad der Zieldatei (Alias zu -o)")
	flag.Parse()

	pfad := *ziel
	if pfad == "" && flag.NArg() > 0 {
		pfad = flag.Arg(0)
	}

	css := render()

	if pfad == "" {
		fmt.Print(css)
		return
	}

	if err := os.WriteFile(pfad, []byte(css), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Schreiben von %s: %v\n", pfad, err)
		os.Exit(1)
	}
}
