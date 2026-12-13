// abstraction-provenance: {"artifact_sha256": "d6807d3b3c98e62e2132ff573c60c1b664306ffd4e8d6e4d7813a61b09f74de4", "source_sha256": "607cdbdcbfce529b9b5521717b1d53c64435592f99b51a89a84a23011a8372f2", "target_language": "go"}
// viewer.css — portiert nach go
// Quelle: css, Projects@abstractions:css/viewer.css
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"strings"
)

// decl ist eine einzelne CSS-Deklaration (Eigenschaft: Wert).
type decl struct {
	prop  string
	value string
}

// rule ist eine CSS-Regel mit Selektor und Deklarationen.
type rule struct {
	selector string
	decls    []decl
}

// atRule ist eine At-Regel wie @media oder @keyframes.
type atRule struct {
	name    string
	prelude string
	rules   []rule
}

// item ist ein Element der obersten Ebene: Kommentar, Regel oder At-Regel.
type item struct {
	comment string
	rule    *rule
	at      *atRule
}

func d(prop, value string) decl { return decl{prop: prop, value: value} }

func r(selector string, decls ...decl) rule {
	return rule{selector: selector, decls: decls}
}

func ruleItem(rl rule) item { return item{rule: &rl} }

func atItem(a atRule) item { return item{at: &a} }

func commentItem(text string) item { return item{comment: text} }

// document baut das CSS-Dokument als Baum aus Kommentaren, Regeln und At-Regeln.
func document() []item {
	return []item{
		commentItem(`abstraction-provenance: {"artifact_sha256": "3c2fee3368ace6d652cb25bc5a27912f14e20bd5dc8724195332d807e4e8cc45", "source_sha256": "0d4119d7df35dd4a61190d476a433ff5e11177ce59bdd9a723ae667a8580611d", "target_language": "css"}`),
		commentItem("viewer.html — portiert nach css"),
		commentItem("Quelle: html, Projects@Telegram-Monitor:plugin/extension/viewer.html"),
		commentItem("Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py"),

		ruleItem(r(":root",
			d("--bg", "#0f1115"),
			d("--card", "#171a21"),
			d("--line", "#262b36"),
			d("--text", "#f2f4f8"),
			d("--muted", "#9aa3b2"),
			d("--tt", "#fe2c55"),
			d("--ok", "#22c55e"),
			d("--warn", "#f59e0b"),
			d("color-scheme", "dark"),
		)),

		atItem(atRule{
			name:    "media",
			prelude: "(prefers-color-scheme: light)",
			rules: []rule{
				r(":root",
					d("--bg", "#f6f7f9"),
					d("--card", "#fff"),
					d("--line", "#e3e6ea"),
					d("--text", "#16191d"),
					d("--muted", "#6b7280"),
				),
			},
		}),

		ruleItem(r("*",
			d("box-sizing", "border-box"),
		)),

		ruleItem(r("body",
			d("margin", "0"),
			d("background", "var(--bg)"),
			d("color", "var(--text)"),
			d("font", `15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif`),
		)),

		ruleItem(r(".wrap",
			d("max-width", "1180px"),
			d("margin", "0 auto"),
			d("padding", "16px"),
		)),

		ruleItem(r("header",
			d("display", "flex"),
			d("gap", "12px"),
			d("align-items", "center"),
			d("flex-wrap", "wrap"),
			d("margin-bottom", "12px"),
		)),

		ruleItem(r("h1",
			d("font-size", "17px"),
			d("margin", "0"),
			d("font-weight", "650"),
		)),

		ruleItem(r(".badge",
			d("display", "inline-flex"),
			d("align-items", "center"),
			d("gap", "6px"),
			d("font-size", "11.5px"),
			d("font-weight", "700"),
			d("padding", "3px 10px"),
			d("border-radius", "99px"),
			d("background", "#2a2f3a"),
			d("color", "var(--muted)"),
		)),

		ruleItem(r(".badge.live",
			d("background", "var(--tt)"),
			d("color", "#fff"),
		)),

		ruleItem(r(".badge .dot",
			d("width", "6px"),
			d("height", "6px"),
			d("border-radius", "50%"),
			d("background", "currentColor"),
		)),

		ruleItem(r(".badge.live .dot",
			d("animation", "pulse 1.6s infinite"),
		)),

		atItem(atRule{
			name:    "keyframes",
			prelude: "pulse",
			rules: []rule{
				r("0%, 100%",
					d("opacity", "1"),
				),
				r("50%",
					d("opacity", ".25"),
				),
			},
		}),

		ruleItem(r("input, select, button",
			d("font", "inherit"),
			d("border-radius", "8px"),
			d("border", "1px solid var(--line)"),
			d("background", "var(--card)"),
			d("color", "var(--text)"),
			d("padding", "9px 12px"),
		)),

		ruleItem(r("input",
			d("min-width", "220px"),
		)),

		ruleItem(r("button",
			d("cursor", "pointer"),
			d("font-weight", "600"),
		)),

		ruleItem(r("button.primary",
			d("background", "var(--tt)"),
			d("border-color", "var(--tt)"),
			d("color", "#fff"),
		)),

		ruleItem(r(".row",
			d("display", "flex"),
			d("gap", "8px"),
			d("flex-wrap", "wrap"),
			d("align-items", "center"),
			d("margin-bottom", "10px"),
		)),

		ruleItem(r(".grid",
			d("display", "grid"),
			d("grid-template-columns", "minmax(0, 2fr) minmax(280px, 1fr)"),
			d("gap", "14px"),
		)),

		atItem(atRule{
			name:    "media",
			prelude: "(max-width: 900px)",
			rules: []rule{
				r(".grid",
					d("grid-template-columns", "1fr"),
				),
			},
		}),

		ruleItem(r(".card",
			d("background", "var(--card)"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "12px"),
			d("padding", "14px"),
		)),

		ruleItem(r(".player",
			d("position", "relative"),
			d("width", "100%"),
			d("aspect-ratio", "9/16"),
			d("max-height", "80vh"),
			d("background", "#000"),
			d("border-radius", "12px"),
			d("overflow", "hidden"),
			d("border", "1px solid var(--line)"),
		)),

		ruleItem(r(".player iframe",
			d("position", "absolute"),
			d("inset", "0"),
			d("width", "100%"),
			d("height", "100%"),
			d("border", "0"),
		)),

		ruleItem(r(".ph",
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
		)),

		ruleItem(r("h2",
			d("font-size", "11.5px"),
			d("text-transform", "uppercase"),
			d("letter-spacing", ".05em"),
			d("color", "var(--muted)"),
			d("margin", "0 0 8px"),
			d("font-weight", "650"),
		)),

		ruleItem(r(".meta",
			d("color", "var(--muted)"),
			d("font-size", "13px"),
		)),

		ruleItem(r(".strong",
			d("color", "var(--text)"),
			d("font-weight", "600"),
		)),

		ruleItem(r(".stream",
			d("display", "flex"),
			d("gap", "10px"),
			d("padding", "6px 0"),
			d("border-bottom", "1px solid var(--line)"),
			d("font-size", "13px"),
		)),

		ruleItem(r(".stream:last-child",
			d("border-bottom", "0"),
		)),

		ruleItem(r(".stream .when",
			d("color", "var(--muted)"),
			d("white-space", "nowrap"),
			d("font-variant-numeric", "tabular-nums"),
		)),

		ruleItem(r(".stream .t",
			d("flex", "1"),
			d("min-width", "0"),
			d("overflow", "hidden"),
			d("text-overflow", "ellipsis"),
			d("white-space", "nowrap"),
		)),

		ruleItem(r(".stream.now",
			d("color", "var(--tt)"),
			d("font-weight", "650"),
		)),

		ruleItem(r(".hint",
			d("font-size", "12.5px"),
			d("color", "var(--muted)"),
			d("line-height", "1.45"),
			d("margin-top", "10px"),
		)),

		ruleItem(r("a",
			d("color", "var(--tt)"),
		)),

		ruleItem(r("a:hover",
			d("text-decoration", "underline"),
		)),

		ruleItem(r("code",
			d("background", "rgba(127, 127, 127, .15)"),
			d("padding", "1px 5px"),
			d("border-radius", "4px"),
			d("font-size", "12.5px"),
			d("font-family", "ui-monospace, SFMono-Regular, Menlo, monospace"),
		)),
	}
}

// writeRule schreibt eine Regel mit Einrueckung.
func writeRule(b *strings.Builder, rl rule, indent string) {
	b.WriteString(indent)
	b.WriteString(rl.selector)
	b.WriteString(" {\n")
	for _, dec := range rl.decls {
		b.WriteString(indent)
		b.WriteString("  ")
		b.WriteString(dec.prop)
		b.WriteString(": ")
		b.WriteString(dec.value)
		b.WriteString(";\n")
	}
	b.WriteString(indent)
	b.WriteString("}\n")
}

// writeAt schreibt eine At-Regel samt verschachtelter Regeln.
func writeAt(b *strings.Builder, a atRule, indent string) {
	b.WriteString(indent)
	b.WriteString("@")
	b.WriteString(a.name)
	if a.prelude != "" {
		b.WriteString(" ")
		b.WriteString(a.prelude)
	}
	b.WriteString(" {\n")
	for _, rl := range a.rules {
		writeRule(b, rl, indent+"  ")
	}
	b.WriteString(indent)
	b.WriteString("}\n")
}

// render serialisiert den Dokumentbaum zu CSS-Text.
func render(items []item) string {
	var b strings.Builder
	for i, it := range items {
		if i > 0 {
			b.WriteString("\n")
		}
		switch {
		case it.comment != "":
			b.WriteString("/* ")
			b.WriteString(it.comment)
			b.WriteString(" */\n")
		case it.rule != nil:
			writeRule(&b, *it.rule, "")
		case it.at != nil:
			writeAt(&b, *it.at, "")
		}
	}
	return b.String()
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "Aufruf: viewer <ausgabe.css>")
		os.Exit(2)
	}
	if err := os.WriteFile(os.Args[1], []byte(render(document())), 0o644); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
