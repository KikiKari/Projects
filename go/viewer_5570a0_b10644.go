// abstraction-provenance: {"artifact_sha256": "01b76d0dcd455eb2e4db6a3fd3c1d4f5d0bf9a7f3ef818d19382733a6f033e15", "source_sha256": "b106449fde0ed210b069d125fd0b17bb17d8c11ecc40e2a91f92e132ccb39c0a", "target_language": "go"}
// viewer_5570a0.css — portiert nach go
// Quelle: css, Projects@abstractions:css/viewer_5570a0.css
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"strings"
)

// Deklaration innerhalb einer Regel.
type Decl struct {
	Prop string
	Val  string
}

// Knoten im CSS-Baum: Regel, @media oder @keyframes.
type Node struct {
	Kind     string // "rule", "media", "keyframes"
	Selector string
	Decls    []Decl
	Children []Node
}

func d(prop, val string) Decl {
	return Decl{Prop: prop, Val: val}
}

func rule(selector string, decls ...Decl) Node {
	return Node{Kind: "rule", Selector: selector, Decls: decls}
}

func media(query string, children ...Node) Node {
	return Node{Kind: "media", Selector: "@media " + query, Children: children}
}

func keyframes(name string, frames ...Node) Node {
	return Node{Kind: "keyframes", Selector: "@keyframes " + name, Children: frames}
}

// Serialisiert den Baum zu CSS-Text.
func render(nodes []Node, indent string) string {
	var b strings.Builder
	for _, n := range nodes {
		switch n.Kind {
		case "rule":
			b.WriteString(indent + n.Selector + "{\n")
			for _, dd := range n.Decls {
				b.WriteString(indent + "  " + dd.Prop + ":" + dd.Val + ";\n")
			}
			b.WriteString(indent + "}\n")
		case "media", "keyframes":
			b.WriteString(indent + n.Selector + "{\n")
			b.WriteString(render(n.Children, indent + "  "))
			b.WriteString(indent + "}\n")
		}
	}
	return b.String()
}

func buildDocument() string {
	doc := []Node{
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
		media("(prefers-color-scheme: light)",
			rule(":root",
				d("--bg", "#f6f7f9"),
				d("--card", "#fff"),
				d("--line", "#e3e6ea"),
				d("--text", "#16191d"),
				d("--muted", "#6b7280"),
			),
		),
		rule("*",
			d("box-sizing", "border-box"),
		),
		rule("body",
			d("margin", "0"),
			d("background", "var(--bg)"),
			d("color", "var(--text)"),
			d("font", "15px/1.5 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif"),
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
		keyframes("pulse",
			rule("0%,100%",
				d("opacity", "1"),
			),
			rule("50%",
				d("opacity", ".25"),
			),
		),
		rule("input,select,button",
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
			d("grid-template-columns", "minmax(0,2fr) minmax(280px,1fr)"),
			d("gap", "14px"),
		),
		media("(max-width:900px)",
			rule(".grid",
				d("grid-template-columns", "1fr"),
			),
		),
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
			d("background", "rgba(127,127,127,.15)"),
			d("padding", "1px 5px"),
			d("border-radius", "4px"),
			d("font-size", "12.5px"),
			d("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace"),
		),
	}

	var b strings.Builder
	b.WriteString("/* abstraction-provenance: {\"artifact_sha256\": \"c7a24390f749e18a210d8054e6335a7e46f588cf67f40621b9a7d87ee306b320\", \"source_sha256\": \"5570a085b07264d54b79f629da25edf9cfb15064a4cbbe97186e123bc07bcc14\", \"target_language\": \"css\"} */\n")
	b.WriteString("/* viewer.html — portiert nach css */\n")
	b.WriteString("/* Quelle: html, Projects@Telegram-Monitor:public/viewer.html */\n")
	b.WriteString("/* Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py */\n\n")
	b.WriteString(render(doc, ""))
	return b.String()
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: viewer_5570a0 <output.css>")
		os.Exit(1)
	}
	path := os.Args[1]
	css := buildDocument()
	if err := os.WriteFile(path, []byte(css), 0644); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
