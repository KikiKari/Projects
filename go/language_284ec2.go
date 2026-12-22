// abstraction-provenance: {"artifact_sha256": "b6bb568378221811bf4786b2786abde76e928347ace3673d84f05a792e85eac8", "source_sha256": "284ec2c382680f4605fc6954ec4962a60c68e2698a3daa2fc72ac627fbe3a14b", "target_language": "go"}
// language.css — portiert nach go
// Quelle: css, Projects@abstractions:css/language.css
// Erzeugt: 2026-12-22 durch ABSTRACTIONS_MANAGER.py

package main

import (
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
	Selectors []string
	Properties []Property
	MediaQuery string
	Children   []*Rule
}

type Stylesheet struct {
	Rules []*Rule
}

func (p Property) String() string {
	return fmt.Sprintf("%s: %s;", p.Name, p.Value)
}

func (r *Rule) String() string {
	var b strings.Builder
	
	selectorStr := strings.Join(r.Selectors, ", ")
	
	if r.MediaQuery != "" {
		b.WriteString(fmt.Sprintf("@media %s {\n", r.MediaQuery))
	}
	
	b.WriteString(fmt.Sprintf("%s {\n", selectorStr))
	
	for _, prop := range r.Properties {
		b.WriteString(fmt.Sprintf("    %s\n", prop))
	}
	
	for _, child := range r.Children {
		childStr := child.String()
		for _, line := range strings.Split(childStr, "\n") {
			if line != "" {
				b.WriteString("    " + line + "\n")
			}
		}
	}
	
	b.WriteString("}")
	
	if r.MediaQuery != "" {
		b.WriteString("\n}")
	}
	
	return b.String()
}

func (s *Stylesheet) String() string {
	var b strings.Builder
	b.WriteString("/* abstraction-provenance: {\"artifact_sha256\": \"b0a58ce2ef77f0cb611635f6e0b3487157c5206699dab86314850b15197ec634\", \"source_sha256\": \"0f3530ed5a95fa71241e65119ede0362d09d6dbde8fbabfc84d844298613edb6\", \"target_language\": \"css\"} */\n")
	b.WriteString("/* language.html — portiert nach css */\n")
	b.WriteString("/* Quelle: html, OpenClaw@gateway1:skills/scripting-utils/references/raku/language.html */\n")
	b.WriteString("/* auch in: OpenClaw@gateway2:skills/scripting-utils/references/raku/language.html */\n")
	b.WriteString("/* Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py */\n\n")
	
	for i, rule := range s.Rules {
		if i > 0 {
			b.WriteString("\n\n")
		}
		b.WriteString(rule.String())
	}
	b.WriteString("\n")
	return b.String()
}

func prop(name, value string) Property {
	return Property{Name: name, Value: value}
}

func rule(selectors []string, properties []Property, children ...*Rule) *Rule {
	return &Rule{
		Selectors:  selectors,
		Properties: properties,
		Children:   children,
	}
}

func mediaRule(query string, rules ...*Rule) *Rule {
	return &Rule{
		MediaQuery: query,
		Children:   rules,
	}
}

func buildStylesheet() *Stylesheet {
	s := &Stylesheet{}
	
	// Base styles
	s.Rules = append(s.Rules,
		rule([]string{"html"}, []Property{
			prop("scroll-padding-top", "60px"),
		}),
		rule([]string{"body"}, []Property{
			prop("font-family", "Arial, sans-serif"),
			prop("margin", "0"),
			prop("padding", "0"),
			prop("background-color", "#fff"),
			prop("color", "#333"),
		}),
	)
	
	// Navigation styles
	s.Rules = append(s.Rules,
		rule([]string{".navbar"}, []Property{
			prop("position", "fixed"),
			prop("top", "0"),
			prop("width", "100%"),
			prop("background-color", "#333"),
			prop("z-index", "1000"),
			prop("display", "flex"),
			prop("flex-wrap", "wrap"),
			prop("align-items", "center"),
			prop("justify-content", "space-between"),
		}),
		rule([]string{".navbar-item"}, []Property{
			prop("padding", "0.5rem 1rem"),
		}),
		rule([]string{".navbar-logo"}, []Property{
			prop("display", "flex"),
			prop("align-items", "center"),
		}),
		rule([]string{".navbar-logo img"}, []Property{
			prop("height", "38px"),
			prop("width", "52.83px"),
		}),
		rule([]string{".navbar-logo-tm"}, []Property{
			prop("font-size", "0.8rem"),
			prop("margin-left", "0.5rem"),
			prop("color", "#fff"),
		}),
		rule([]string{".navbar-menu"}, []Property{
			prop("display", "flex"),
			prop("flex-grow", "1"),
			prop("justify-content", "space-between"),
		}),
		rule([]string{".navbar-start", ".navbar-end"}, []Property{
			prop("display", "flex"),
			prop("align-items", "center"),
		}),
		rule([]string{".navbar-dropdown"}, []Property{
			prop("background-color", "#333"),
			prop("border-radius", "4px"),
			prop("display", "none"),
			prop("min-width", "160px"),
			prop("position", "absolute"),
			prop("z-index", "1"),
		}),
		rule([]string{".navbar-dropdown.is-right"}, []Property{
			prop("right", "0"),
		}),
		rule([]string{".navbar-dropdown.is-rounded"}, []Property{
			prop("border-radius", "4px"),
		}),
		rule([]string{".navbar-link:hover + .navbar-dropdown", ".navbar-dropdown:hover"}, []Property{
			prop("display", "block"),
		}),
		rule([]string{".navbar-divider"}, []Property{
			prop("background-color", "#666"),
			prop("border", "none"),
			prop("height", "1px"),
			prop("margin", "0.5rem 0"),
		}),
		rule([]string{".navbar-item.has-dropdown"}, []Property{
			prop("position", "relative"),
		}),
		rule([]string{".navbar-item.has-dropdown:hover .navbar-dropdown"}, []Property{
			prop("display", "block"),
		}),
		rule([]string{".field.has-addons"}, []Property{
			prop("display", "flex"),
		}),
		rule([]string{".control"}, []Property{
			prop("position", "relative"),
		}),
		rule([]string{".input"}, []Property{
			prop("padding", "0.5rem"),
			prop("border", "1px solid #ccc"),
			prop("border-radius", "4px"),
		}),
		rule([]string{".button"}, []Property{
			prop("padding", "0.5rem 1rem"),
			prop("background-color", "#007bff"),
			prop("color", "white"),
			prop("border", "none"),
			prop("border-radius", "4px"),
			prop("cursor", "pointer"),
		}),
		rule([]string{".button:hover"}, []Property{
			prop("background-color", "#0056b3"),
		}),
	)
	
	// Modal styles
	s.Rules = append(s.Rules,
		rule([]string{".modal"}, []Property{
			prop("display", "none"),
			prop("position", "fixed"),
			prop("z-index", "1001"),
			prop("left", "0"),
			prop("top", "0"),
			prop("width", "100%"),
			prop("height", "100%"),
			prop("overflow", "auto"),
			prop("background-color", "rgba(0,0,0,0.4)"),
		}),
		rule([]string{".modal-background"}, []Property{
			prop("position", "fixed"),
			prop("top", "0"),
			prop("left", "0"),
			prop("width", "100%"),
			prop("height", "100%"),
			prop("background-color", "rgba(0,0,0,0.4)"),
		}),
		rule([]string{".modal-content"}, []Property{
			prop("background-color", "#fefefe"),
			prop("margin", "15% auto"),
			prop("padding", "20px"),
			prop("border", "1px solid #888"),
			prop("width", "80%"),
			prop("max-width", "600px"),
			prop("border-radius", "4px"),
		}),
		rule([]string{".modal-close"}, []Property{
			prop("color", "#aaa"),
			prop("float", "right"),
			prop("font-size", "28px"),
			prop("font-weight", "bold"),
			prop("cursor", "pointer"),
		}),
		rule([]string{".modal-close:hover", ".modal-close:focus"}, []Property{
			prop("color", "black"),
		}),
	)
	
	// Layout styles
	s.Rules = append(s.Rules,
		rule([]string{".tile"}, []Property{
			prop("display", "flex"),
			prop("flex-wrap", "wrap"),
		}),
		rule([]string{".tile.is-ancestor"}, []Property{
			prop("margin", "0 -0.75rem"),
		}),
		rule([]string{".tile.is-parent"}, []Property{
			prop("padding", "0.75rem"),
		}),
		rule([]string{".tile.is-2"}, []Property{
			prop("flex", "none"),
			prop("width", "16.66667%"),
		}),
		rule([]string{".tile.is-hidden"}, []Property{
			prop("display", "none"),
		}),
		rule([]string{".section"}, []Property{
			prop("padding", "3rem 0"),
		}),
		rule([]string{".container"}, []Property{
			prop("max-width", "1200px"),
			prop("margin", "0 auto"),
			prop("padding", "0 1rem"),
		}),
		rule([]string{".columns"}, []Property{
			prop("display", "flex"),
			prop("flex-wrap", "wrap"),
		}),
		rule([]string{".one-col"}, []Property{
			prop("width", "100%"),
		}),
	)
	
	// Content styles
	s.Rules = append(s.Rules,
		rule([]string{".page-header"}, []Property{
			prop("text-align", "center"),
			prop("padding", "2rem 0"),
		}),
		rule([]string{".page-title"}, []Property{
			prop("font-size", "2.5rem"),
			prop("font-weight", "bold"),
			prop("margin-bottom", "1rem"),
		}),
		rule([]string{".page-subtitle"}, []Property{
			prop("font-size", "1.2rem"),
			prop("color", "#666"),
		}),
		rule([]string{".camelia"}, []Property{
			prop("display", "block"),
			prop("margin", "2rem auto"),
			prop("max-width", "300px"),
			prop("height", "auto"),
		}),
		rule([]string{".raku-h2"}, []Property{
			prop("font-size", "2rem"),
			prop("margin", "2rem 0 1rem 0"),
			prop("color", "#333"),
		}),
		rule([]string{".raku-anchor"}, []Property{
			prop("text-decoration", "none"),
			prop("color", "#007bff"),
			prop("margin-left", "0.5rem"),
		}),
		rule([]string{".raku-anchor:hover"}, []Property{
			prop("text-decoration", "underline"),
		}),
	)
	
	// Footer styles
	s.Rules = append(s.Rules,
		rule([]string{".footer"}, []Property{
			prop("background-color", "#f8f9fa"),
			prop("padding", "2rem 0"),
			prop("border-top", "1px solid #dee2e6"),
		}),
		rule([]string{".level"}, []Property{
			prop("display", "flex"),
			prop("justify-content", "space-between"),
			prop("align-items", "center"),
		}),
		rule([]string{".level-left", ".level-right"}, []Property{
			prop("display", "flex"),
			prop("align-items", "center"),
		}),
		rule([]string{".level-item"}, []Property{
			prop("margin", "0 1rem"),
		}),
	)
	
	// Toggle switches
	s.Rules = append(s.Rules,
		rule([]string{".chyronToggle", ".centreToggle"}, []Property{
			prop("display", "inline-block"),
			prop("position", "relative"),
			prop("width", "var(--switch-width, 8em)"),
			prop("height", "2em"),
			prop("background-color", "#ddd"),
			prop("border-radius", "1em"),
			prop("cursor", "pointer"),
		}),
		rule([]string{".chyronToggle input", ".centreToggle input"}, []Property{
			prop("opacity", "0"),
			prop("width", "0"),
			prop("height", "0"),
		}),
		rule([]string{".chyronToggle .text", ".centreToggle .text"}, []Property{
			prop("position", "absolute"),
			prop("top", "50%"),
			prop("left", "50%"),
			prop("transform", "translate(-50%, -50%)"),
			prop("font-size", "0.8rem"),
			prop("font-weight", "bold"),
			prop("color", "#333"),
		}),
		rule([]string{".chyronToggle .on", ".chyronToggle .off", ".centreToggle .on", ".centreToggle .off"}, []Property{
			prop("position", "absolute"),
			prop("top", "50%"),
			prop("transform", "translateY(-50%)"),
			prop("font-size", "0.7rem"),
			prop("color", "#666"),
		}),
		rule([]string{".chyronToggle .on", ".centreToggle .on"}, []Property{
			prop("left", "0.5em"),
		}),
		rule([]string{".chyronToggle .off", ".centreToggle .off"}, []Property{
			prop("right", "0.5em"),
		}),
	)
	
	// Search styles
	s.Rules = append(s.Rules,
		rule([]string{".autoComplete_options"}, []Property{
			prop("position", "relative"),
		}),
		rule([]string{".ss-selected"}, []Property{
			prop("font-weight", "bold"),
			prop("color", "#007bff"),
		}),
		rule([]string{".options-search-controls"}, []Property{
			prop("display", "flex"),
			prop("flex-direction", "column"),
			prop("gap", "1rem"),
		}),
	)
	
	// Edit button
	s.Rules = append(s.Rules,
		rule([]string{".page-edit"}, []Property{
			prop("position", "absolute"),
			prop("top", "1rem"),
			prop("right", "1rem"),
			prop("z-index", "100"),
		}),
		rule([]string{".page-edit-button"}, []Property{
			prop("background-color", "#007bff"),
			prop("color", "white"),
			prop("border", "none"),
			prop("border-radius", "4px"),
			prop("padding", "0.5rem"),
			prop("cursor", "pointer"),
			prop("text-decoration", "none"),
			prop("display", "inline-block"),
		}),
		rule([]string{".page-edit-button:hover"}, []Property{
			prop("background-color", "#0056b3"),
		}),
		rule([]string{".icon"}, []Property{
			prop("display", "inline-block"),
		}),
	)
	
	// Responsive adjustments
	s.Rules = append(s.Rules,
		mediaRule("screen and (max-width: 768px)",
			rule([]string{".navbar-menu"}, []Property{
				prop("flex-direction", "column"),
			}),
			rule([]string{".navbar-start", ".navbar-end"}, []Property{
				prop("flex-direction", "column"),
				prop("align-items", "flex-start"),
			}),
			rule([]string{".tile.is-2"}, []Property{
				prop("width", "100%"),
			}),
		),
	)
	
	return s
}

func main() {
	outputPath := flag.String("o", "", "Output file path (required)")
	flag.Parse()
	
	if *outputPath == "" {
		fmt.Fprintln(os.Stderr, "Usage: go run main.go -o <output.css>")
		os.Exit(1)
	}
	
	stylesheet := buildStylesheet()
	css := stylesheet.String()
	
	err := os.WriteFile(*outputPath, []byte(css), 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error writing file: %v\n", err)
		os.Exit(1)
	}
	
	fmt.Printf("CSS written to %s\n", *outputPath)
}
