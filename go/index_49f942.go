// abstraction-provenance: {"artifact_sha256": "d2feb06da0709995af8601460813f3b13c303e3037f44047166f32c2d23f7643", "source_sha256": "49f942abddb1df4e923554c343f9c6877c3c84aabf71de1a47bfcd8ed67dfc1b", "target_language": "go"}
// index.css — portiert nach go
// Quelle: css, Projects@abstractions:css/index.css
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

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
}

type Block struct {
	Comments []string
	Rule     *Rule
	Media    *Media
}

type Media struct {
	Query string
	Rules []Rule
}

func rule(selector string, declarations ...Declaration) Rule {
	return Rule{Selector: selector, Declarations: declarations}
}

func d(property, value string) Declaration {
	return Declaration{Property: property, Value: value}
}

func renderRule(builder *strings.Builder, r Rule, depth int) {
	indent := strings.Repeat("  ", depth)
	builder.WriteString(indent)
	builder.WriteString(r.Selector)
	builder.WriteString(" {\n")

	for _, declaration := range r.Declarations {
		builder.WriteString(indent)
		builder.WriteString("  ")
		builder.WriteString(declaration.Property)
		builder.WriteString(": ")
		builder.WriteString(declaration.Value)
		builder.WriteString(";\n")
	}

	builder.WriteString(indent)
	builder.WriteString("}")
}

func renderBlock(builder *strings.Builder, block Block) {
	for _, comment := range block.Comments {
		builder.WriteString(comment)
		builder.WriteByte('\n')
	}

	switch {
	case block.Rule != nil:
		renderRule(builder, *block.Rule, 0)
	case block.Media != nil:
		builder.WriteString("@media ")
		builder.WriteString(block.Media.Query)
		builder.WriteString(" {\n")
		for i, r := range block.Media.Rules {
			renderRule(builder, r, 1)
			if i < len(block.Media.Rules)-1 {
				builder.WriteByte('\n')
			}
		}
		builder.WriteString("\n}")
	}
}

func cssDocument() string {
	blocks := []Block{
		{
			Comments: []string{
				`/* abstraction-provenance: {"artifact_sha256": "1729785feaf162a0c4cbc6bf76db94be642bdb0c07ac621eac1a1ce283deb257", "source_sha256": "e48c1623d8fdce193daf72caa7d76d4da5acf28c8842186c21c07f8cfddb5613", "target_language": "css"} */`,
				`/* index.html — portiert nach css */`,
				`/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/index.html */`,
				`/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/index.html */`,
				`/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */`,
				"",
				`/* Allgemeine Stilrichtlinien */`,
			},
			Rule: rule("body",
				d("font-family", "Arial, sans-serif"),
				d("margin", "0"),
				d("padding", "0"),
				d("background-color", "#f8f8f8"),
				d("color", "#333"),
			),
		},
		{
			Comments: []string{`/* Header-Bereich */`},
			Rule: rule(".header-wrapper",
				d("background-color", "#333"),
				d("color", "white"),
				d("padding", "10px 20px"),
				d("box-shadow", "0 2px 4px rgba(0,0,0,0.1)"),
			),
		},
		{
			Rule: &Rule{
				Selector: ".header",
				Declarations: []Declaration{
					d("display", "flex"),
					d("justify-content", "space-between"),
					d("align-items", "center"),
					d("max-width", "1200px"),
					d("margin", "0 auto"),
				},
			},
		},
		{
			Rule: ptrRule(rule(".headertitle a",
				d("color", "white"),
				d("text-decoration", "none"),
				d("font-size", "1.5em"),
				d("font-weight", "bold"),
			)),
		},
		{
			Rule: ptrRule(rule(".rel a",
				d("color", "white"),
				d("text-decoration", "none"),
				d("padding", "5px 10px"),
				d("border", "1px solid #555"),
				d("border-radius", "3px"),
				d("transition", "background-color 0.3s"),
			)),
		},
		{
			Rule: ptrRule(rule(".rel a:hover", d("background-color", "#555"))),
		},
		{
			Comments: []string{`/* Hauptinhalt */`},
			Rule: ptrRule(rule(".content-wrapper",
				d("max-width", "1200px"),
				d("margin", "20px auto"),
				d("padding", "0 20px"),
				d("display", "flex"),
				d("gap", "20px"),
			)),
		},
		{
			Comments: []string{`/* Sidebar */`},
			Rule: ptrRule(rule(".sidebar",
				d("width", "250px"),
				d("background-color", "#fff"),
				d("padding", "15px"),
				d("border-radius", "5px"),
				d("box-shadow", "0 1px 3px rgba(0,0,0,0.1)"),
				d("height", "fit-content"),
			)),
		},
		{
			Rule: ptrRule(rule(".sidebar h3",
				d("margin-top", "0"),
				d("color", "#333"),
				d("border-bottom", "1px solid #eee"),
				d("padding-bottom", "5px"),
			)),
		},
		{
			Rule: ptrRule(rule(".sidebar ul",
				d("list-style-type", "none"),
				d("padding-left", "0"),
			)),
		},
		{
			Rule: ptrRule(rule(".sidebar li", d("margin", "5px 0"))),
		},
		{
			Rule: ptrRule(rule(".sidebar a",
				d("text-decoration", "none"),
				d("color", "#0066cc"),
			)),
		},
		{
			Rule: ptrRule(rule(".sidebar a:hover", d("text-decoration", "underline"))),
		},
		{
			Rule: ptrRule(rule(".sidebar .caption",
				d("font-weight", "bold"),
				d("margin-top", "20px"),
			)),
		},
		{
			Comments: []string{`/* Dokumentenbereich */`},
			Rule: ptrRule(rule(".document",
				d("flex", "1"),
				d("background-color", "#fff"),
				d("padding", "20px"),
				d("border-radius", "5px"),
				d("box-shadow", "0 1px 3px rgba(0,0,0,0.1)"),
			)),
		},
		{
			Rule: ptrRule(rule(".document h1, .document h2, .document h3", d("color", "#333"))),
		},
		{
			Rule: ptrRule(rule(".document p", d("line-height", "1.6"))),
		},
		{
			Rule: ptrRule(rule(".document ul", d("line-height", "1.6"))),
		},
		{
			Rule: ptrRule(rule(".document a",
				d("color", "#0066cc"),
				d("text-decoration", "none"),
			)),
		},
		{
			Rule: ptrRule(rule(".document a:hover", d("text-decoration", "underline"))),
		},
		{
			Rule: ptrRule(rule(".document .headerlink",
				d("visibility", "hidden"),
				d("font-size", "0.8em"),
				d("margin-left", "5px"),
			)),
		},
		{
			Rule: ptrRule(rule(".document h1:hover .headerlink,\n.document h2:hover .headerlink,\n.document h3:hover .headerlink",
				d("visibility", "visible"),
			)),
		},
		{
			Comments: []string{`/* Suchbereich in der Sidebar */`},
			Rule: ptrRule(rule(".sidebar .search", d("margin-top", "20px"))),
		},
		{
			Rule: ptrRule(rule(`.sidebar .search input[type="text"]`,
				d("width", "100%"),
				d("padding", "8px"),
				d("margin-top", "5px"),
				d("box-sizing", "border-box"),
				d("border", "1px solid #ccc"),
				d("border-radius", "3px"),
			)),
		},
		{
			Rule: ptrRule(rule(`.sidebar .search input[type="submit"]`,
				d("width", "100%"),
				d("padding", "8px"),
				d("margin-top", "10px"),
				d("background-color", "#0066cc"),
				d("color", "white"),
				d("border", "none"),
				d("border-radius", "3px"),
				d("cursor", "pointer"),
			)),
		},
		{
			Rule: ptrRule(rule(`.sidebar .search input[type="submit"]:hover`, d("background-color", "#0052a3"))),
		},
		{
			Comments: []string{`/* Footer-Bereich */`},
			Rule: ptrRule(rule(".footer-wrapper",
				d("background-color", "#333"),
				d("color", "white"),
				d("padding", "20px 0"),
				d("margin-top", "40px"),
			)),
		},
		{
			Rule: ptrRule(rule(".footer",
				d("max-width", "1200px"),
				d("margin", "0 auto"),
				d("padding", "0 20px"),
				d("display", "flex"),
				d("justify-content", "space-between"),
				d("align-items", "center"),
			)),
		},
		{
			Rule: ptrRule(rule(".footer a",
				d("color", "white"),
				d("text-decoration", "none"),
			)),
		},
		{
			Rule: ptrRule(rule(".footer a:hover", d("text-decoration", "underline"))),
		},
		{
			Comments: []string{`/* Responsive Design */`},
			Media: &Media{
				Query: " (max-width: 768px)",
				Rules: []Rule{
					rule(".content-wrapper", d("flex-direction", "column")),
					rule(".sidebar", d("width", "100%")),
					rule(".header",
						d("flex-direction", "column"),
						d("text-align", "center"),
					),
					rule(".rel", d("margin-top", "10px")),
				},
			},
		},
	}

	var builder strings.Builder
	for i, block := range blocks {
		if i > 0 {
			builder.WriteString("\n\n")
		}
		renderBlock(&builder, block)
	}
	builder.WriteByte('\n')
	return builder.String()
}

func ptrRule(r Rule) *Rule {
	return &r
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: index-css <output-file>")
		os.Exit(2)
	}

	if err := os.WriteFile(os.Args[1], []byte(cssDocument()), 0644); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
