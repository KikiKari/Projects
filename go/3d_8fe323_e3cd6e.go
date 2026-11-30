// abstraction-provenance: {"artifact_sha256": "49b0073859f3bb5a9bb91684c13ab9a29d61da61deb75909faf85b903c9bf257", "source_sha256": "e3cd6eda561d58e7961cd79f7fcbc220a22dcc852ec0d5e7b4413963a5479e04", "target_language": "go"}
// 3d_8fe323.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_8fe323.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

func main() {
	output := flag.String("output", "", "Ausgabedatei")
	flag.Parse()

	if *output == "" {
		fmt.Fprintln(os.Stderr, "Fehler: Keine Ausgabedatei angegeben.")
		os.Exit(1)
	}

	css := generateCSS()
	err := os.WriteFile(*output, []byte(css), 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Schreiben der Datei: %v\n", err)
		os.Exit(1)
	}
}

func generateCSS() string {
	var b strings.Builder

	b.WriteString("/* abstraction-provenance: {\"artifact_sha256\": \"e5485134ed23cf810a872bf8da533311c9bd907335b7f5e25e27898388884dee\", \"source_sha256\": \"8fe32382ab5ff91202670a922795bed4cbcee9f4b6da871c5fc4f3514f1ae097\", \"target_language\": \"css\"} */\n")
	b.WriteString("/* 3d.html — portiert nach css */\n")
	b.WriteString("/* Quelle: html, Projects@abstractions:public/3d.html */\n")
	b.WriteString("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n")

	b.WriteString(":root{\n")
	b.WriteString("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n")
	b.WriteString("  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;\n")
	b.WriteString("  color-scheme: light;\n")
	b.WriteString("}\n")

	b.WriteString("@media (prefers-color-scheme: dark){\n")
	b.WriteString("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n")
	b.WriteString("         color-scheme: dark; }\n")
	b.WriteString("}\n")

	b.WriteString("*{box-sizing:border-box}\n")

	b.WriteString("body{margin:0;background:var(--bg);color:var(--text);\n")
	b.WriteString("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n")

	b.WriteString(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n")

	b.WriteString(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n")
	b.WriteString("         color:var(--ac);margin:0 0 10px}\n")

	b.WriteString("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n")

	b.WriteString(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n")

	b.WriteString(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n")

	b.WriteString("@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n")

	b.WriteString(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n")
	b.WriteString("        min-height:520px;aspect-ratio:16/11}\n")

	b.WriteString(".buehne canvas{display:block;width:100%;height:100%}\n")

	b.WriteString(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n")

	b.WriteString("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n")
	b.WriteString("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n")

	b.WriteString("button:hover{border-color:var(--ac)}\n")

	b.WriteString("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n")

	b.WriteString(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n")

	b.WriteString(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n")
	b.WriteString("          color:var(--muted);margin:0 0 12px}\n")

	b.WriteString(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n")

	b.WriteString(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n")

	b.WriteString(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n")

	b.WriteString(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n")
	b.WriteString("         color:var(--muted);margin:0 0 3px}\n")

	b.WriteString(".feld dd{margin:0;font-weight:650}\n")

	b.WriteString(".blaettern{display:flex;gap:8px;margin-top:16px}\n")

	b.WriteString(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n")

	b.WriteString(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n")

	b.WriteString(".legende span{display:inline-flex;align-items:center;gap:9px}\n")

	b.WriteString(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n")

	b.WriteString(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n")

	b.WriteString(".fehler{padding:40px;text-align:center;color:var(--muted)}\n")

	b.WriteString("a{color:var(--ac)}\n")

	return b.String()
}
