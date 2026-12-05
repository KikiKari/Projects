// abstraction-provenance: {"artifact_sha256": "7d73a3f819ba281345a045ab0523b64ca7dc5eb7fe1b146b6126a97811092a32", "source_sha256": "df810e57a80d8d0b364a91ae1da52d5056f614643a835d9891462fe38c86895f", "target_language": "go"}
// 3d_fde092.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_fde092.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

// 3d.html — portiert nach Go
// Quelle: html, Projects@secret-vault-public:public/3d.html
// Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

// Decl ist eine einzelne CSS-Deklaration (Eigenschaft: Wert).
type Decl struct {
	Prop  string
	Value string
}

// Node ist ein Knoten des CSS-Baums.
type Node interface {
	write(sb *strings.Builder, depth int)
}

// Comment ist ein CSS-Kommentar.
type Comment struct {
	Text string
}

func (c Comment) write(sb *strings.Builder, depth int) {
	writeIndent(sb, depth)
	sb.WriteString("/* ")
	sb.WriteString(c.Text)
	sb.WriteString(" */\n")
}

// Rule ist eine Regel aus Selektor und Deklarationsblock.
type Rule struct {
	Selector string
	Decls    []Decl
}

func (r Rule) write(sb *strings.Builder, depth int) {
	writeIndent(sb, depth)
	sb.WriteString(r.Selector)
	sb.WriteString("{\n")
	for _, decl := range r.Decls {
		writeIndent(sb, depth+1)
		sb.WriteString(decl.Prop)
		sb.WriteString(":")
		sb.WriteString(decl.Value)
		sb.WriteString(";\n")
	}
	writeIndent(sb, depth)
	sb.WriteString("}\n")
}

// AtRule ist eine Block-At-Regel wie @media.
type AtRule struct {
	Name     string
	Prelude  string
	Children []Node
}

func (a AtRule) write(sb *strings.Builder, depth int) {
	writeIndent(sb, depth)
	sb.WriteString("@")
	sb.WriteString(a.Name)
	if a.Prelude != "" {
		sb.WriteString(" ")
		sb.WriteString(a.Prelude)
	}
	sb.WriteString("{\n")
	for _, child := range a.Children {
		child.write(sb, depth+1)
	}
	writeIndent(sb, depth)
	sb.WriteString("}\n")
}

// Stylesheet ist die geordnete Folge der obersten CSS-Knoten.
type Stylesheet []Node

// Render erzeugt den CSS-Text aus der Struktur.
func (s Stylesheet) Render() string {
	var sb strings.Builder
	for i, node := range s {
		if i > 0 {
			sb.WriteString("\n")
		}
		node.write(&sb, 0)
	}
	return sb.String()
}

func writeIndent(sb *strings.Builder, depth int) {
	for i := 0; i < depth; i++ {
		sb.WriteString("  ")
	}
}

// d ist eine Kurzschreibweise fuer eine Deklaration.
func d(prop, value string) Decl {
	return Decl{Prop: prop, Value: value}
}

// buildStylesheet baut das Dokument Regel fuer Regel auf.
func buildStylesheet() Stylesheet {
	return Stylesheet{
		Comment{`abstraction-provenance: {"artifact_sha256": "2c65337235b341844036f2debc842aa8b88c77586f8dc3af5acb3a852f0e9057", "source_sha256": "fde0925c6da9f2674781482e5d06631c48818efbac6d63d45e764a139fc3bdf4", "target_language": "css"}`},
		Comment{"3d.html — portiert nach css"},
		Comment{"Quelle: html, Projects@secret-vault-public:public/3d.html"},
		Comment{"Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py"},

		Rule{
			Selector: ":root",
			Decls: []Decl{
				d("--bg", "#fbfaf7"),
				d("--panel", "#fff"),
				d("--line", "#e6e3dc"),
				d("--text", "#16191d"),
				d("--muted", "#5f6773"),
				d("--ac", "#5b5bd6"),
				d("--buehne", "#0e1420"),
				d("--buehne-line", "#1d2739"),
				d("color-scheme", "light"),
			},
		},

		AtRule{
			Name:    "media",
			Prelude: "(prefers-color-scheme: dark)",
			Children: []Node{
				Rule{
					Selector: ":root",
					Decls: []Decl{
						d("--bg", "#0f1115"),
						d("--panel", "#171a21"),
						d("--line", "#262b36"),
						d("--text", "#f2f4f8"),
						d("--muted", "#9aa3b2"),
						d("color-scheme", "dark"),
					},
				},
			},
		},

		Rule{
			Selector: "*",
			Decls: []Decl{
				d("box-sizing", "border-box"),
			},
		},

		Rule{
			Selector: "body",
			Decls: []Decl{
				d("margin", "0"),
				d("background", "var(--bg)"),
				d("color", "var(--text)"),
				d("font", `15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif`),
			},
		},

		Rule{
			Selector: ".wrap",
			Decls: []Decl{
				d("max-width", "1240px"),
				d("margin", "0 auto"),
				d("padding", "34px 22px 60px"),
			},
		},

		Rule{
			Selector: ".technik",
			Decls: []Decl{
				d("font-size", "12px"),
				d("font-weight", "700"),
				d("letter-spacing", ".1em"),
				d("text-transform", "uppercase"),
				d("color", "var(--ac)"),
				d("margin", "0 0 10px"),
			},
		},

		Rule{
			Selector: "h1",
			Decls: []Decl{
				d("font-size", "clamp(30px,5vw,52px)"),
				d("line-height", "1.05"),
				d("margin", "0 0 14px"),
				d("letter-spacing", "-.03em"),
			},
		},

		Rule{
			Selector: ".lede",
			Decls: []Decl{
				d("font-size", "16.5px"),
				d("color", "var(--muted)"),
				d("max-width", "62ch"),
				d("margin", "0 0 26px"),
			},
		},

		Rule{
			Selector: ".raster",
			Decls: []Decl{
				d("display", "grid"),
				d("grid-template-columns", "minmax(0,1fr) 288px"),
				d("gap", "18px"),
				d("align-items", "start"),
			},
		},

		AtRule{
			Name:    "media",
			Prelude: "(max-width:880px)",
			Children: []Node{
				Rule{
					Selector: ".raster",
					Decls: []Decl{
						d("grid-template-columns", "1fr"),
					},
				},
			},
		},

		Rule{
			Selector: ".buehne",
			Decls: []Decl{
				d("position", "relative"),
				d("background", "var(--buehne)"),
				d("border-radius", "14px"),
				d("overflow", "hidden"),
				d("min-height", "520px"),
				d("aspect-ratio", "16/11"),
			},
		},

		Rule{
			Selector: ".buehne canvas",
			Decls: []Decl{
				d("display", "block"),
				d("width", "100%"),
				d("height", "100%"),
			},
		},

		Rule{
			Selector: ".knoepfe",
			Decls: []Decl{
				d("position", "absolute"),
				d("top", "14px"),
				d("right", "14px"),
				d("display", "flex"),
				d("gap", "8px"),
				d("z-index", "2"),
			},
		},

		Rule{
			Selector: "button",
			Decls: []Decl{
				d("font", "inherit"),
				d("font-size", "14px"),
				d("font-weight", "650"),
				d("padding", "9px 14px"),
				d("border-radius", "9px"),
				d("border", "1px solid var(--line)"),
				d("background", "var(--panel)"),
				d("color", "var(--text)"),
				d("cursor", "pointer"),
			},
		},

		Rule{
			Selector: "button:hover",
			Decls: []Decl{
				d("border-color", "var(--ac)"),
			},
		},

		Rule{
			Selector: `button[aria-pressed="true"]`,
			Decls: []Decl{
				d("background", "var(--ac)"),
				d("border-color", "var(--ac)"),
				d("color", "#fff"),
			},
		},

		Rule{
			Selector: ".karte",
			Decls: []Decl{
				d("background", "var(--panel)"),
				d("border", "1px solid var(--line)"),
				d("border-radius", "14px"),
				d("padding", "20px"),
			},
		},

		Rule{
			Selector: ".karte h2",
			Decls: []Decl{
				d("font-size", "11px"),
				d("font-weight", "700"),
				d("letter-spacing", ".09em"),
				d("text-transform", "uppercase"),
				d("color", "var(--muted)"),
				d("margin", "0 0 12px"),
			},
		},

		Rule{
			Selector: ".karte h3",
			Decls: []Decl{
				d("font-size", "23px"),
				d("margin", "0 0 4px"),
				d("letter-spacing", "-.02em"),
			},
		},

		Rule{
			Selector: ".karte .sub",
			Decls: []Decl{
				d("color", "var(--muted)"),
				d("margin", "0 0 18px"),
				d("font-size", "14.5px"),
			},
		},

		Rule{
			Selector: ".feld",
			Decls: []Decl{
				d("border-top", "1px solid var(--line)"),
				d("padding", "12px 0 0"),
				d("margin", "0 0 12px"),
			},
		},

		Rule{
			Selector: ".feld dt",
			Decls: []Decl{
				d("font-size", "11px"),
				d("font-weight", "700"),
				d("letter-spacing", ".08em"),
				d("text-transform", "uppercase"),
				d("color", "var(--muted)"),
				d("margin", "0 0 3px"),
			},
		},

		Rule{
			Selector: ".feld dd",
			Decls: []Decl{
				d("margin", "0"),
				d("font-weight", "650"),
			},
		},

		Rule{
			Selector: ".blaettern",
			Decls: []Decl{
				d("display", "flex"),
				d("gap", "8px"),
				d("margin-top", "16px"),
			},
		},

		Rule{
			Selector: ".blaettern button",
			Decls: []Decl{
				d("flex", "1"),
				d("text-align", "center"),
				d("line-height", "1.25"),
				d("padding", "11px 8px"),
			},
		},

		Rule{
			Selector: ".legende",
			Decls: []Decl{
				d("display", "flex"),
				d("gap", "22px"),
				d("flex-wrap", "wrap"),
				d("margin", "16px 0 0"),
				d("font-size", "13.5px"),
				d("color", "var(--muted)"),
			},
		},

		Rule{
			Selector: ".legende span",
			Decls: []Decl{
				d("display", "inline-flex"),
				d("align-items", "center"),
				d("gap", "9px"),
			},
		},

		Rule{
			Selector: ".strich",
			Decls: []Decl{
				d("width", "30px"),
				d("height", "0"),
				d("border-top-width", "3px"),
				d("border-top-style", "solid"),
				d("display", "inline-block"),
			},
		},

		Rule{
			Selector: ".fuss",
			Decls: []Decl{
				d("margin", "14px 0 0"),
				d("font-size", "13px"),
				d("color", "var(--muted)"),
				d("max-width", "80ch"),
			},
		},

		Rule{
			Selector: ".fehler",
			Decls: []Decl{
				d("padding", "40px"),
				d("text-align", "center"),
				d("color", "var(--muted)"),
			},
		},

		Rule{
			Selector: "a",
			Decls: []Decl{
				d("color", "var(--ac)"),
			},
		},
	}
}

func main() {
	out := flag.String("o", "3d_fde092.css", "Zieldatei fuer das erzeugte CSS")
	flag.Usage = func() {
		fmt.Fprintf(os.Stderr, "Aufruf: %s [-o datei] [datei]\n", os.Args[0])
		flag.PrintDefaults()
	}
	flag.Parse()

	path := *out
	if flag.NArg() > 0 {
		path = flag.Arg(0)
	}

	css := buildStylesheet().Render()
	if err := os.WriteFile(path, []byte(css), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "konnte %s nicht schreiben: %v\n", path, err)
		os.Exit(1)
	}
}
