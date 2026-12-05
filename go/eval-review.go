// abstraction-provenance: {"artifact_sha256": "7b5bf34d45e9910bd569bcf6eda5093f9b8a03a8203827a88c4d604630206e5c", "source_sha256": "32c553ff84db01353f38346d4062c20eca53266e73641dd91fab7299527d9d37", "target_language": "go"}
// eval-review.html — portiert nach go
// Quelle: html, Projects@python-hardener:python-hardener/eval-review.html
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

//usr/bin/env go run "$0" "$@"; exit
package main

import (
	"fmt"
	"os"
	"strings"
)

// ---------------------------------------------------------------------------
// HTML-Dokumentmodell
// ---------------------------------------------------------------------------

type NodeType uint8

const (
	ElementNode NodeType = iota // normales Tag mit Attern und Kindern
	TextNode                     // maskierter Text
	RawNode                      // unmaskierter Inhalt (style/script/pre)
	CommentNode                  // HTML-Kommentar
)

type Attr struct{ Key, Val string }

type Node struct {
	Type     NodeType
	Tag      string
	Attrs    []Attr
	Text     string
	Children []*Node
}

func attr(key, val string) Attr   { return Attr{key, val} }
func attrs(pairs ...string) []Attr {
	out := make([]Attr, 0, len(pairs)/2)
	for i := 0; i+1 < len(pairs); i += 2 {
		out = append(out, Attr{pairs[i], pairs[i+1]})
	}
	return out
}

func elem(tag string, as []Attr, children ...*Node) *Node {
	return &Node{Type: ElementNode, Tag: tag, Attrs: as, Children: children}
}

// Shorthand ohne Attribute
func el(tag string, children ...*Node) *Node {
	return elem(tag, nil, children...)
}

func text(s string) *Node    { return &Node{Type: TextNode, Text: s} }
func raw(s string) *Node     { return &Node{Type: RawNode, Text: s} }
func comment(s string) *Node { return &Node{Type: CommentNode, Text: s} }

func id(v string) Attr          { return attr("id", v) }
func class(v string) Attr       { return attr("class", v) }
func style(v string) Attr       { return attr("style", v) }
func onclick(v string) Attr     { return attr("onclick", v) }
func src(v string) Attr         { return attr("src", v) }
func href(v string) Attr       { return attr("href", v) }
func typeAttr(v string) Attr    { return attr("type", v) }
func placeholder(v string) Attr { return attr("placeholder", v) }
func aEmpty(k string) Attr      { return attr(k, "") }

func escapeHTML(s string) string {
	r := strings.NewReplacer("&", "&amp;", "<", "&lt;", ">", "&gt;", `"`, "&#34;", "'", "&#39;")
	return r.Replace(s)
}

func (n *Node) write(w *strings.Builder, depth int) {
	ind := strings.Repeat("  ", depth)
	switch n.Type {
	case TextNode:
		if n.Text != "" {
			w.WriteString(ind + escapeHTML(n.Text) + "\n")
		}
	case RawNode:
		if n.Text != "" {
			w.WriteString(n.Text + "\n")
		}
	case CommentNode:
		w.WriteString(ind + "<!-- " + strings.TrimSpace(n.Text) + " -->\n")
	case ElementNode:
		var b strings.Builder
		b.WriteString(ind + "<" + n.Tag)
		for _, a := range n.Attrs {
			if a.Val != "" {
				fmt.Fprintf(&b, " %s=%q", a.Key, a.Val)
			} else {
				b.WriteString(" " + a.Key)
			}
		}
		// Leere Elemente kompakt schreiben (meta, link, br, ...)
		if len(n.Children) == 0 {
			b.WriteString("></" + n.Tag + ">\n")
			w.WriteString(b.String())
			return
		}
		// Bei reinem Rohinhalt (style/script) kein Einrücken des Körpers
		if len(n.Children) == 1 && n.Children[0].Type == RawNode {
			w.WriteString(b.String() + ">\n")
			w.WriteString(strings.TrimRight(n.Children[0].Text, "\n") + "\n")
			w.WriteString(ind + "</" + n.Tag + ">\n")
			return
		}
		b.WriteString(">\n")
		w.WriteString(b.String())
		for _, c := range n.Children {
			c.write(w, depth+1)
		}
		w.WriteString(ind + "</" + n.Tag + ">\n")
	}
}

func Document(children ...*Node) *string {
	var b strings.Builder
	b.WriteString("<!DOCTYPE html>\n")
	for _, c := range children {
		c.write(&b, 0)
	}
	s := b.String()
	return &s
}
func (d *string) Bytes() []byte { return []byte(*d) }

// ---------------------------------------------------------------------------
// CSS-
