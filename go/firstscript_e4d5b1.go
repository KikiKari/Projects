// abstraction-provenance: {"artifact_sha256": "740ed08cd7aaf27c95d74f2523a86a890e66f77f369bc35bd7762f81d582ac4c", "source_sha256": "e4d5b1fa48d2b5a4217f71d055a55ecd8a55948c9ae0209e4af86e6ed10174f1", "target_language": "go"}
// firstscript.css — portiert nach go
// Quelle: css, Projects@abstractions:css/firstscript.css
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

// Declaration ist eine einzelne CSS-Deklaration (Eigenschaft: Wert).
type Declaration struct {
	Property string
	Value    string
}

// Rule ist eine CSS-Regel mit Selektor und Deklarationen.
type Rule struct {
	Selector     string
	Declarations []Declaration
}

func decl(property, value string) Declaration {
	return Declaration{Property: property, Value: value}
}

func rule(selector string, declarations ...Declaration) Rule {
	return Rule{Selector: selector, Declarations: declarations}
}

// String serialisiert die Regel im ueblichen CSS-Format.
func (r Rule) String() string {
	var b strings.Builder
	b.WriteString(r.Selector)
	b.WriteString(" {\n")
	for _, d := range r.Declarations {
		b.WriteString("  ")
		b.WriteString(d.Property)
		b.WriteString(": ")
		b.WriteString(d.Value)
		b.WriteString(";\n")
	}
	b.WriteString("}\n")
	return b.String()
}

const header = `/* abstraction-provenance: {"artifact_sha256": "96b664068d24498cde08efac2d1c8d644aaa88ad0001ead86722bc09a1e5d1db", "source_sha256": "4f983e18647beafe2b9b2b47b22a387ea65bb995eabb76e5206fc5b0ebb175d2", "target_language": "css"} */
/* firstscript.html — portiert nach css */
/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/eggdrop/firstscript.html */
/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/eggdrop/firstscript.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */`

func buildRules() []Rule {
	return []Rule{
		rule("body",
			decl("margin", "0"),
			decl("padding", "0"),
			decl("font-family", "sans-serif"),
		),
		rule(".header-wrapper",
			decl("role", "banner"),
		),
		rule(".header",
			decl("display", "flex"),
			decl("justify-content", "space-between"),
			decl("align-items", "center"),
			decl("padding", "10px"),
		),
		rule(".headertitle a",
			decl("text-decoration", "none"),
			decl("color", "inherit"),
		),
		rule(".rel",
			decl("role", "navigation"),
			decl("aria-label", "related navigation"),
		),
		rule(".content-wrapper",
			decl("display", "flex"),
		),
		rule(".content",
			decl("display", "flex"),
		),
		rule(".sidebar",
			decl("width", "250px"),
			decl("padding", "20px"),
		),
		rule(".sidebar h3",
			decl("margin-top", "1.5em"),
		),
		rule(".sidebar ul",
			decl("list-style-type", "none"),
			decl("padding-left", "0"),
		),
		rule(".sidebar li",
			decl("margin-bottom", "5px"),
		),
		rule(".sidebar .toctree-l1 a",
			decl("text-decoration", "none"),
		),
		rule(".sidebar .toctree-l1.current a",
			decl("font-weight", "bold"),
		),
		rule(".sidebar .caption",
			decl("role", "heading"),
			decl("font-weight", "bold"),
			decl("margin-top", "20px"),
		),
		rule(".search",
			decl("margin-top", "10px"),
		),
		rule(`.search input[type="text"]`,
			decl("width", "100%"),
			decl("box-sizing", "border-box"),
		),
		rule(".document",
			decl("flex-grow", "1"),
			decl("padding", "20px"),
		),
		rule(".documentwrapper",
			decl("display", "flex"),
		),
		rule(".bodywrapper",
			decl("flex-grow", "1"),
		),
		rule(".body",
			decl("role", "main"),
		),
		rule(".section",
			decl("margin-bottom", "30px"),
		),
		rule(".section h1",
			decl("border-bottom", "1px solid #ccc"),
			decl("padding-bottom", "10px"),
		),
		rule(".highlight-default",
			decl("background-color", "#f5f5f5"),
			decl("padding", "10px"),
			decl("overflow-x", "auto"),
		),
		rule(".highlight pre",
			decl("margin", "0"),
			decl("white-space", "pre"),
		),
		rule(".footer-wrapper",
			decl("clear", "both"),
		),
		rule(".footer",
			decl("display", "flex"),
			decl("justify-content", "space-between"),
			decl("align-items", "center"),
			decl("padding", "10px"),
			decl("border-top", "1px solid #ccc"),
		),
		rule(".footer .left",
			decl("flex", "1"),
		),
		rule(".footer .right",
			decl("flex", "1"),
			decl("text-align", "right"),
		),
		rule(".clearer",
			decl("clear", "both"),
		),
	}
}

func render() string {
	var b strings.Builder
	b.WriteString(header)
	b.WriteString("\n\n")

	rules := buildRules()
	for i, r := range rules {
		if i > 0 {
			b.WriteString("\n")
		}
		b.WriteString(r.String())
	}
	return b.String()
}

func main() {
	out := flag.String("o", "firstscript.css", "Ausgabedatei (oder - fuer stdout)")
	flag.Parse()

	content := render()

	if *out == "-" {
		fmt.Print(content)
		return
	}

	if err := os.WriteFile(*out, []byte(content), 0644); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
