// abstraction-provenance: {"artifact_sha256": "b97c19dea78a07cd3f97cdecb950ecb981c4bf002834a56e1ea4b43a935f3398", "source_sha256": "16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0", "target_language": "go"}
// artifact_template.html — portiert nach go
// Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

//usr/bin/env go run "$0" "$@"; exit

// Telegram Monitor - Live: erzeugt die Ausgabeansicht artifact_template.html.
// Das Dokument wird hier strukturiert zusammengesetzt (Kopf, CSS-Regeln,
// Rumpf, Skript) und in die als Parameter uebergebene Datei geschrieben.

package main

import (
	"fmt"
	"os"
	"strings"
)

/* ---------------------------------------------------------- HTML-Baukasten --- */

// attr ist ein einzelnes Attribut. Leerer Wert bedeutetBoolesches
// Attribut ohne Wertangabe (z. B. selected).
type attr struct{ name, value string }

// node ist ein Element-, Text- oder Rohknoten des Dokuments.
type node struct {
	tag   string // leer bei Text-/Rohinhalt
	attrs []attr
	text  string // Inhalt bei Text-/Rohknoten
	raw   bool   // true: Inhalt unmaskiert uebernehmen (script/style)
	kids  []*node
}

// elem beginnt einen Elementknoten mit Attributen.
func elem(tag string, attrs ...attr) *node {
	return &node{tag: tag, attrs: attrs}
}

// el baut einen Elementknoten mit reinem Textinhalt.
func el(tag, text string, attrs ...attr) *node {
	n := elem(tag, attrs...)
	n.kids = []*node{{text: text}}
	return n
}

// textn baut einen maskierten Textknoten fuer gemischten Inline-Inhalt.
func textn(s string) *node { return &node{text: s} }

// rawEl baut ein Element, dessen Inhalt unmaskiert uebernommen wird.
func rawEl(tag, content string, attrs ...attr) *node {
	n := elem(tag, attrs...)
	n.kids = []*node{{text: content, raw: true}}
	return n
}

// add haengt Kinder an und liefert das Element zurueck.
func (n *node) add(kids ...*node) *node {
	n.kids = append(n.kids, kids...)
	return n
}

// voidTags sind Elemente ohne Schliessungs-Tag.
var voidTags = map[string]bool{
	"meta": true, "input": true, "img": true, "br": true,
	"hr": true, "link": true, "source": true, "area": true,
}

func escapeText(s string) string {
	return strings.NewReplacer("&", "&amp;", "<", "&lt;", ">", "&gt;").Replace(s)
}

func escapeAttr(s string) string {
	return strings.NewReplacer("&", "&amp;", "<", "&lt;", ">", "&gt;", `"`, "&quot;").Replace(s)
}

// render schreibt den Knoten mit Einzug ab der Tiefe depth.
func (n *node) render(b *strings.Builder, depth int) {
	if n.tag == "" { // Text- oder Rohinhalt
		if n.raw {
			b.WriteString(n.text)
		} else {
			b.WriteString(escapeText(n.text))
		}
		return
	}
	indent := strings.Repeat("  ", depth)
	b.WriteString(indent)
	b.WriteByte('<')
	b.WriteString(n.tag)
	for _, a := range n.attrs {
		if a.value == "" {
			b.WriteString(" " + a.name) // boolesches Attribut
		} else {
			b.WriteString(" " + a.name + `="` + escapeAttr(a.value) + `"`)
		}
	}
	if voidTags[n.tag] {
		b.WriteByte('>')
		return
	}
	if len(n.kids) == 0 {
		b.WriteString("></" + n.tag + ">")
		return
	}
	inline := true // nur Textinhalt -> einzeilig bleiben
	for _, k := range n.kids {
		if k.tag != "" {
			inline = false
			break
		}
	}
	b.WriteByte('>')
	if inline {
		for _, k := range n.kids {
			k.render(b, 0)
		}
	} else {
		for _, k := range n.kids {
			b.WriteByte('\n')
			k.render(b, depth+1)
		}
		b.WriteByte('\n')
		b.WriteString(indent)
	}
	b.WriteString("</" + n.tag + ">")
}

func (n *node) String() string {
	var b strings.Builder
	n.render(&b, 0)
	return b.String()
}

/* --------------------------------------------------------------- CSS-Teil --- */

// cssRule ist eine Regel mit Selektor und Deklarationsblock.
type cssRule struct{ sel, decls string }

// cssRules ents
