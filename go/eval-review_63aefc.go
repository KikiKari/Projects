// abstraction-provenance: {"artifact_sha256": "24df49fb6b567672722312d35c0c4c74635f8ecc0b1d66ea1dd5560beae88426", "source_sha256": "63aefcaed5736baa675c1711ca9e943a6a6ab62c564c553403bbd1cca8a84a8a", "target_language": "go"}
// eval-review.css — portiert nach go
// Quelle: css, Projects@abstractions:css/eval-review.css
// Erzeugt: 2026-12-10 durch ABSTRACTIONS_MANAGER.py

//usr/bin/env go run "$0" "$@"; exit $?
// eval-review.go — Go-Program, das eval-review.css strukturiert erzeugt.
// Quelle: css, eval-review.css (portiert nach html).

package main

import (
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

// ---------------------------------------------------------------------------
// CSS-Struktur
// ---------------------------------------------------------------------------

// decl ist eine einzelne CSS-Deklaration (property: value).
type decl struct {
	prop  string
	value string
}

// d erzeugt eine einzelne Deklaration.
func d(prop, value string) decl {
	return decl{prop: prop, value: value}
}

// rule ist ein CSS-Regelblock mit einem oder mehreren Selektoren.
type rule struct {
	selectors []string
	decls     []decl
}

// newRule erzeugt einen Regelblock; mehrere Selektoren werden per Komma
// uebergeben (z. B. "table td, table th").
func newRule(selectors string, decls ...decl) rule {
	parts := strings.Split(selectors, ",")
	for i := range parts {
		parts[i] = strings.TrimSpace(parts[i])
	}
	return rule{selectors: parts, decls: decls}
}

// node ist ein Element des Stylesheets: entweder ein Kommentar oder eine Regel.
type node interface {
	render(sb *strings.Builder)
}

// comment ist eine Kommentarzeile der Form "/* ... */".
type comment string

func (c comment) render(sb *strings.Builder) {
	fmt.Fprintf(sb, "/* %s */\n", string(c))
}

// sectionComment ist ein Abschnitts-Kommentar der Form "/* ---- X ---- */".
type sectionComment string

func (c sectionComment) render(sb *strings.Builder) {
	fmt.Fprintf(sb, "/* ---- %s ---- */\n", string(c))
}

func (ru rule) render(sb *strings.Builder) {
	sb.WriteString(strings.Join(ru.selectors, ",\n"))
	sb.WriteString(" {\n")
	for _, de := range ru.decls {
		fmt.Fprintf(sb, "  %s: %s;\n", de.prop, de.value)
	}
	sb.WriteString("}\n")
}

// stylesheet fuegt Knoten zu einem Dokument zusammen und haelt dabei die
// Original-Formatierung bei (Leerzeile zwischen allen Knoten).
type stylesheet struct {
	nodes []node
}

func (s *stylesheet) add(nodes ...node) {
	s.nodes = append(s.nodes, nodes...)
}

func (s *stylesheet) addRule(selectors string, decls ...decl) {
	s.add(newRule(selectors, decls...))
}

// String serialisiert das Stylesheet.
func (s *stylesheet) String() string {
	var sb strings.Builder
	for i, n := range s.nodes {
		if i > 0 {
			sb.WriteString("\n")
		}
		n.render(&sb)
	}
	return sb.String()
}

// ---------------------------------------------------------------------------
// Design-Tokens (Custom Properties des :root-Blocks)
// ---------------------------------------------------------------------------

var designTokens = map[string]string{
	"--bg":          "#faf9f5",
	"--surface":     "#ffffff",
	"--border":      "#e8e6dc",
	"--text":        "#141413",
	"--text-muted":  "#b0aea5",
	"--accent":      "#d97757",
	"--accent-hover": "#c4613f",
	"--green":       "#788c5d",
	"--green-bg":    "#eef2e8",
	"--red":         "#c44",
	"--red-bg":      "#fceaea",
	"--header-bg":   "#141413",
	"--header-text": "#faf9f5",
	"--radius":      "6px",
}

// rootRule baut den :root-Block aus den Design-Tokens.
func rootRule(tokens map[string]string) rule {
	order := []string{
		"--bg", "--surface", "--border", "--text", "--text-muted",
		"--accent", "--accent-hover", "--green", "--green-bg",
		"--red", "--red-bg", "--header-bg", "--header-text", "--radius",
	}
	decls := make([]decl, 0, len(order))
	for _, name := range order {
		value, ok := tokens[name]
		if !ok {
			panic("unbekanntes Design-Token: " + name)
		}
		decls = append(decls, d(name, value))
	}
	return rule{selectors: []string{":root"}, decls: decls}
}

// ---------------------------------------------------------------------------
// Aufbau des Dokuments
// ---------------------------------------------------------------------------

// buildStylesheet erzeugt die vollstaendige Struktur von
