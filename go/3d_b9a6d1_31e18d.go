// abstraction-provenance: {"artifact_sha256": "8b86b07df2c421988d6bb8ab831a041b08668f87e2fb7bcbb26941e360256137", "source_sha256": "31e18d74b1c462bda9c33e8e845a4b3444fae636e3200b1b12adf681df11bd18", "target_language": "go"}
// 3d_b9a6d1.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_b9a6d1.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

func main() {
	outputFile := flag.String("output", "", "Ausgabedatei")
	flag.Parse()

	if *outputFile == "" {
		fmt.Println("Fehler: Bitte geben Sie eine Ausgabedatei mit -output an")
		os.Exit(1)
	}

	cssContent := generateCSS()
	
	err := os.WriteFile(*outputFile, []byte(cssContent), 0644)
	if err != nil {
		fmt.Printf("Fehler beim Schreiben der Datei: %v\n", err)
		os.Exit(1)
	}
	
	fmt.Printf("CSS erfolgreich in %s geschrieben\n", *outputFile)
}

func generateCSS() string {
	var css strings.Builder
	
	css.WriteString("/* abstraction-provenance: {\"artifact_sha256\": \"44e2d260cc90870f3783fdd002b8a4ced896aaee3cc52fb4795053270dbe842a\", \"source_sha256\": \"b9a6d1d4d9783116bef70521da8501c55e460dc5bd8fb1efea805da22633ddc3\", \"target_language\": \"css\"} */\n")
	css.WriteString("/* 3d.html — portiert nach css */\n")
	css.WriteString("/* Quelle: html, Projects@clawhub:public/3d.html */\n")
	css.WriteString("/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */\n\n")
	
	css.WriteString(":root{\n")
	css.WriteString("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n")
	css.WriteString("  --ac:#f5654a; --buehne:#0e1420; --buehne-line:#1d2739;\n")
	css.WriteString("  color-scheme: light;\n")
	css.WriteString("}\n\n")
	
	css.WriteString("@media (prefers-color-scheme: dark){\n")
	css.WriteString("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n")
	css.WriteString("         color-scheme: dark; }\n")
	css.WriteString("}\n\n")
	
	css.WriteString("*{box-sizing:border-box}\n\n")
	
	css.WriteString("body{margin:0;background:var(--bg);color:var(--text);\n")
	css.WriteString("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n\n")
	
	css.WriteString(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n\n")
	
	css.WriteString(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n")
	css.WriteString("         color:var(--ac);margin:0 0 10px}\n\n")
	
	css.WriteString("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n\n")
	
	css.WriteString(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n\n")
	
	css.WriteString(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n\n")
	
	css.WriteString("@media (max-width:880px){ \n")
	css.WriteString("  .raster{grid-template-columns:1fr} \n")
	css.WriteString("}\n\n")
	
	css.WriteString(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n")
	css.WriteString("        min-height:520px;aspect-ratio:16/11}\n\n")
	
	css.WriteString(".buehne canvas{display:block;width:100%;height:100%}\n\n")
	
	css.WriteString(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n\n")
	
	css.WriteString("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n")
	css.WriteString("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n\n")
	
	css.WriteString("button:hover{border-color:var(--ac)}\n\n")
	
	css.WriteString("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n\n")
	
	css.WriteString(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n\n")
	
	css.WriteString(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n")
	css.WriteString("          color:var(--muted);margin:0 0 12px}\n\n")
	
	css.WriteString(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n\n")
	
	css.WriteString(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n\n")
	
	css.WriteString(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n\n")
	
	css.WriteString(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n")
	css.WriteString("         color:var(--muted);margin:0 0 3px}\n\n")
	
	css.WriteString(".feld dd{margin:0;font-weight:650}\n\n")
	
	css.WriteString(".blaettern{display:flex;gap:8px;margin-top:16px}\n\n")
	
	css.WriteString(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n\n")
	
	css.WriteString(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n\n")
	
	css.WriteString(".legende span{display:inline-flex;align-items:center;gap:9px}\n\n")
	
	css.WriteString(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n\n")
	
	css.WriteString(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n\n")
	
	css.WriteString(".fehler{padding:40px;text-align:center;color:var(--muted)}\n\n")
	
	css.WriteString("a{color:var(--ac)}\n")
	
	return css.String()
}
