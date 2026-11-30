// abstraction-provenance: {"artifact_sha256": "f02fcc85a9ba32fa3c8bced98003d4655b4bd86d6ac33d6f7d017019f366eb53", "source_sha256": "ae224b864df513a46a769f0fe19abfb7c73476d216d27f3ee58eb775c3ea7e22", "target_language": "go"}
// 3d_6d5dca.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_6d5dca.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"os"
	"strings"
)

func main() {
	if len(os.Args) != 2 {
		fmt.Println("Usage: go run script.go <output-file>")
		os.Exit(1)
	}

	filename := os.Args[1]
	
	css := generateCSS()
	
	err := os.WriteFile(filename, []byte(css), 0644)
	if err != nil {
		fmt.Printf("Error writing file: %v\n", err)
		os.Exit(1)
	}
	
	fmt.Printf("CSS written to %s\n", filename)
}

func generateCSS() string {
	var builder strings.Builder
	
	// Root variables
	builder.WriteString(":root{\n")
	builder.WriteString("  --bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;\n")
	builder.WriteString("  --ac:#fe2c55; --buehne:#0e1420; --buehne-line:#1d2739;\n")
	builder.WriteString("  color-scheme: light;\n")
	builder.WriteString("}\n")
	
	// Dark mode media query
	builder.WriteString("@media (prefers-color-scheme: dark){\n")
	builder.WriteString("  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;\n")
	builder.WriteString("         color-scheme: dark; }\n")
	builder.WriteString("}\n")
	
	// Universal selector
	builder.WriteString("*{box-sizing:border-box}\n")
	
	// Body styles
	builder.WriteString("body{margin:0;background:var(--bg);color:var(--text);\n")
	builder.WriteString("     font:15px/1.55 -apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif}\n")
	
	// Wrap container
	builder.WriteString(".wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}\n")
	
	// Technik heading
	builder.WriteString(".technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;\n")
	builder.WriteString("         color:var(--ac);margin:0 0 10px}\n")
	
	// Main heading
	builder.WriteString("h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}\n")
	
	// Lede text
	builder.WriteString(".lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}\n")
	
	// Raster grid layout
	builder.WriteString(".raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}\n")
	
	// Responsive raster adjustment
	builder.WriteString("@media (max-width:880px){ .raster{grid-template-columns:1fr} }\n")
	
	// Stage area
	builder.WriteString(".buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;\n")
	builder.WriteString("        min-height:520px;aspect-ratio:16/11}\n")
	
	// Canvas in stage
	builder.WriteString(".buehne canvas{display:block;width:100%;height:100%}\n")
	
	// Control buttons container
	builder.WriteString(".knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}\n")
	
	// Button styles
	builder.WriteString("button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;\n")
	builder.WriteString("       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}\n")
	
	// Hover state for buttons
	builder.WriteString("button:hover{border-color:var(--ac)}\n")
	
	// Active state for buttons
	builder.WriteString("button[aria-pressed=\"true\"]{background:var(--ac);border-color:var(--ac);color:#fff}\n")
	
	// Card container
	builder.WriteString(".karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}\n")
	
	// Card headings
	builder.WriteString(".karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;\n")
	builder.WriteString("          color:var(--muted);margin:0 0 12px}\n")
	
	// Card subheadings
	builder.WriteString(".karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}\n")
	
	// Card subtitle
	builder.WriteString(".karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}\n")
	
	// Field definition list items
	builder.WriteString(".feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}\n")
	
	// Definition term
	builder.WriteString(".feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;\n")
	builder.WriteString("         color:var(--muted);margin:0 0 3px}\n")
	
	// Definition description
	builder.WriteString(".feld dd{margin:0;font-weight:650}\n")
	
	// Pagination controls
	builder.WriteString(".blaettern{display:flex;gap:8px;margin-top:16px}\n")
	
	// Pagination buttons
	builder.WriteString(".blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}\n")
	
	// Legend container
	builder.WriteString(".legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}\n")
	
	// Legend items
	builder.WriteString(".legende span{display:inline-flex;align-items:center;gap:9px}\n")
	
	// Line indicator in legend
	builder.WriteString(".strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}\n")
	
	// Footer text
	builder.WriteString(".fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}\n")
	
	// Error message
	builder.WriteString(".fehler{padding:40px;text-align:center;color:var(--muted)}\n")
	
	// Link styling
	builder.WriteString("a{color:var(--ac)}\n")
	
	return builder.String()
}
