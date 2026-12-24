// abstraction-provenance: {"artifact_sha256": "48ac3c235ef9a2b158630bcb31061c160962efab8d4f3926a1b212ff7a580bbe", "source_sha256": "0a6cf82407246444a7e947e897667ff972bd74f83853e5ad41bf5ab0d9b13d17", "target_language": "go"}
// artifact_template.css — portiert nach go
// Quelle: css, Projects@abstractions:css/artifact_template.css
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

type Block struct {
	Header       string
	Declarations []Declaration
	Children     []Block
}

func d(property, value string) Declaration {
	return Declaration{Property: property, Value: value}
}

func b(header string, declarations ...Declaration) Block {
	return Block{Header: header, Declarations: declarations}
}

func renderBlock(out *strings.Builder, block Block, depth int) {
	indent := strings.Repeat("  ", depth)
	fmt.Fprintf(out, "%s%s{\n", indent, block.Header)

	for _, declaration := range block.Declarations {
		fmt.Fprintf(out, "%s  %s:%s;\n", indent, declaration.Property, declaration.Value)
	}

	for _, child := range block.Children {
		renderBlock(out, child, depth+1)
	}

	fmt.Fprintf(out, "%s}\n", indent)
}

func document() string {
	blocks := []Block{
		b(":root",
			d("--bg", "#ffffff"),
			d("--soft", "#f6f7f9"),
			d("--line", "#e3e6ea"),
			d("--text", "#16191d"),
			d("--muted", "#6b7280"),
			d("--accent", "#2481cc"),
			d("--accent-soft", "#e8f2fb"),
			d("--discord", "#5865f2"),
			d("--discord-soft", "#eceefe"),
			d("--ok", "#15803d"),
			d("--ok-soft", "#e7f6ec"),
			d("--err", "#b91c1c"),
			d("--err-soft", "#fdeceb"),
			d("--warn", "#b45309"),
			d("--warn-soft", "#fdf3e3"),
			d("color-scheme", "light"),
		),
		b("*", d("box-sizing", "border-box")),
		b("body",
			d("margin", "0"),
			d("background", "var(--bg)"),
			d("color", "var(--text)"),
			d("font", `15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif`),
		),
		b(".wrap",
			d("max-width", "940px"),
			d("margin", "0 auto"),
			d("padding", "4px 2px 40px"),
		),
		b("h1",
			d("font-size", "20px"),
			d("margin", "0 0 4px"),
		),
		b("h2",
			d("font-size", "14px"),
			d("margin", "26px 0 10px"),
			d("text-transform", "uppercase"),
			d("letter-spacing", ".05em"),
			d("color", "var(--muted)"),
			d("font-weight", "650"),
		),
		b(".sub",
			d("color", "var(--muted)"),
			d("font-size", "13px"),
			d("margin", "0 0 12px"),
		),
		b(".bar",
			d("display", "flex"),
			d("gap", "8px"),
			d("flex-wrap", "wrap"),
			d("align-items", "center"),
			d("margin", "12px 0 6px"),
		),
		b("select,input",
			d("font", "inherit"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "8px"),
			d("padding", "7px 10px"),
			d("background", "var(--bg)"),
			d("color", "var(--text)"),
		),
		b("button",
			d("font", "inherit"),
			d("font-weight", "600"),
			d("border", "1px solid var(--line)"),
			d("background", "var(--bg)"),
			d("color", "var(--text)"),
			d("border-radius", "8px"),
			d("padding", "7px 13px"),
			d("cursor", "pointer"),
		),
		b("button.primary",
			d("background", "var(--accent)"),
			d("border-color", "var(--accent)"),
			d("color", "#fff"),
		),
		b("button:disabled",
			d("opacity", ".55"),
			d("cursor", "default"),
		),
		b(".live",
			d("display", "inline-flex"),
			d("align-items", "center"),
			d("gap", "7px"),
			d("font-size", "12.5px"),
			d("color", "var(--muted)"),
			d("font-weight", "600"),
		),
		b(".dot",
			d("width", "9px"),
			d("height", "9px"),
			d("border-radius", "50%"),
			d("background", "var(--ok)"),
			d("animation", "pulse 1.8s infinite"),
		),
		b(".dot.paused",
			d("background", "var(--muted)"),
			d("animation", "none"),
		),
		b(".dot.err",
			d("background", "var(--err)"),
			d("animation", "none"),
		),
		{
			Header: "@keyframes pulse",
			Children: []Block{
				b("0%,100%", d("opacity", "1")),
				b("50%", d("opacity", ".3")),
			},
		},
		b(".chips",
			d("display", "flex"),
			d("gap", "6px"),
			d("flex-wrap", "wrap"),
			d("margin", "8px 0 4px"),
		),
		b(".chip",
			d("font-size", "11.5px"),
			d("padding", "3px 9px"),
			d("border-radius", "99px"),
			d("background", "var(--ok-soft)"),
			d("color", "var(--ok)"),
			d("font-weight", "650"),
		),
		b(".chip.off",
			d("background", "var(--soft)"),
			d("color", "var(--muted)"),
		),
		b(".chip.mode",
			d("background", "var(--accent-soft)"),
			d("color", "var(--accent)"),
		),
		b(".chip.warn",
			d("background", "var(--warn-soft)"),
			d("color", "var(--warn)"),
		),
		b(".card",
			d("border", "1px solid var(--line)"),
			d("border-radius", "12px"),
			d("padding", "14px 16px"),
			d("margin-bottom", "10px"),
		),
		b(".head",
			d("display", "flex"),
			d("gap", "11px"),
			d("align-items", "flex-start"),
		),
		b(".avatar",
			d("width", "38px"),
			d("height", "38px"),
			d("border-radius", "50%"),
			d("object-fit", "cover"),
			d("background", "var(--soft)"),
			d("flex", "none"),
		),
		b(".title",
			d("font-weight", "650"),
			d("font-size", "15px"),
			d("display", "flex"),
			d("gap", "7px"),
			d("align-items", "center"),
			d("flex-wrap", "wrap"),
		),
		b(".meta",
			d("color", "var(--muted)"),
			d("font-size", "12.5px"),
			d("margin-top", "2px"),
		),
		b(".desc",
			d("font-size", "13.5px"),
			d("margin-top", "7px"),
			d("white-space", "pre-wrap"),
		),
		b(".tag",
			d("font-size", "11px"),
			d("padding", "2px 7px"),
			d("border-radius", "5px"),
			d("background", "var(--soft)"),
			d("color", "var(--muted)"),
			d("font-weight", "650"),
		),
		b(".tag.tg",
			d("background", "var(--accent-soft)"),
			d("color", "var(--accent)"),
		),
		b(".tag.dc",
			d("background", "var(--discord-soft)"),
			d("color", "var(--discord)"),
		),
		b(".tag.ok",
			d("background", "var(--ok-soft)"),
			d("color", "var(--ok)"),
		),
		b(".tag.no",
			d("background", "var(--err-soft)"),
			d("color", "var(--err)"),
		),
		b(".score",
			d("font-variant-numeric", "tabular-nums"),
			d("font-size", "11.5px"),
			d("color", "var(--muted)"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "5px"),
			d("padding", "1px 6px"),
		),
		b(".stream",
			d("max-height", "430px"),
			d("overflow", "auto"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "10px"),
			d("padding", "4px 12px"),
			d("margin-top", "11px"),
			d("background", "var(--soft)"),
		),
		b(".post",
			d("border-left", "3px solid var(--accent-soft)"),
			d("padding", "6px 0 6px 11px"),
			d("margin", "9px 0"),
			d("background", "var(--bg)"),
			d("border-radius", "0 6px 6px 0"),
			d("padding-right", "8px"),
		),
		b(".post.fresh",
			d("border-left-color", "var(--ok)"),
			d("background", "#f3fbf5"),
		),
		b(".when",
			d("color", "var(--muted)"),
			d("font-size", "12px"),
		),
		b(".txt",
			d("font-size", "13.5px"),
			d("white-space", "pre-wrap"),
			d("margin-top", "3px"),
			d("word-break", "break-word"),
		),
		b(".reac",
			d("font-size", "12px"),
			d("color", "var(--muted)"),
			d("margin-top", "4px"),
		),
		b(".new-badge",
			d("background", "var(--ok)"),
			d("color", "#fff"),
			d("font-size", "10.5px"),
			d("font-weight", "700"),
			d("padding", "1px 6px"),
			d("border-radius", "4px"),
			d("margin-left", "6px"),
		),
		b(".empty",
			d("color", "var(--muted)"),
			d("border", "1px dashed var(--line)"),
			d("border-radius", "10px"),
			d("padding", "16px"),
			d("text-align", "center"),
			d("font-size", "13.5px"),
		),
		b(".errbox",
			d("background", "var(--err-soft)"),
			d("border", "1px solid #f5c6c2"),
			d("color", "var(--err)"),
			d("padding", "9px 12px"),
			d("border-radius", "8px"),
			d("font-size", "13px"),
			d("margin-top", "8px"),
		),
		b(".note",
			d("background", "var(--soft)"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "10px"),
			d("padding", "12px 14px"),
			d("font-size", "13.5px"),
			d("color", "var(--muted)"),
			d("margin-top", "18px"),
		),
		b(".note b", d("color", "var(--text)")),
		b("code",
			d("background", "var(--soft)"),
			d("padding", "1px 5px"),
			d("border-radius", "4px"),
			d("font-size", "12.5px"),
			d("font-family", "ui-monospace,SFMono-Regular,Menlo,monospace"),
		),
		b("a",
			d("color", "var(--accent)"),
			d("text-decoration", "none"),
		),
		b("a:hover", d("text-decoration", "underline")),
		b("details",
			d("margin-top", "20px"),
			d("border", "1px solid var(--line)"),
			d("border-radius", "12px"),
			d("padding", "12px 14px"),
		),
		b("summary",
			d("cursor", "pointer"),
			d("font-weight", "650"),
			d("font-size", "14px"),
		),
	}

	var out strings.Builder
	out.WriteString("/* abstraction-provenance: {\"artifact_sha256\": \"52694610263712b812e8ce2164a3c17c4d0fa74bcef81b8d44f7e17c009197ba\", \"source_sha256\": \"16d4a1cafc71290f848ede42c3da1af3e000b64310ce16ada60b5806acd8f5a0\", \"target_language\": \"css\"} */\n")
	out.WriteString("/* artifact_template.html — portiert nach css */\n")
	out.WriteString("/* Quelle: html, Projects@Telegram-Monitor:web/artifact_template.html */\n")
	out.WriteString("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n")

	for i, block := range blocks {
		renderBlock(&out, block, 0)
		if i != len(blocks)-1 {
			out.WriteByte('\n')
		}
	}

	return out.String()
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "Verwendung: artifact_template <Ausgabedatei>")
		os.Exit(2)
	}

	if err := os.WriteFile(os.Args[1], []byte(document()), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Schreiben von %s: %v\n", os.Args[1], err)
		os.Exit(1)
	}
}
