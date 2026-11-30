// abstraction-provenance: {"artifact_sha256": "a53adaf4628fa97e45742afa967845aed4b8ce8b37fd40b807f559e368566d1a", "source_sha256": "0a544f696fa6adcfd2abc921a34651e3da8c00330caa5cc5c57bf5db23a967c0", "target_language": "go"}
// 3d_948857.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_948857.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"os"
	"text/template"
)

type CSSVariables struct {
	Bg          string
	Panel       string
	Line        string
	Text        string
	Muted       string
	Ac          string
	Buehne      string
	BuehneLine  string
	ColorScheme string
}

type MediaQueryVariables struct {
	Bg          string
	Panel       string
	Line        string
	Text        string
	Muted       string
	ColorScheme string
}

func main() {
	if len(os.Args) != 2 {
		fmt.Println("Usage: go run 3d_948857.go <output-file>")
		os.Exit(1)
	}

	outputFile := os.Args[1]
	
	// Define CSS variables for light mode
	lightVars := CSSVariables{
		Bg:          "#fbfaf7",
		Panel:       "#fff",
		Line:        "#e6e3dc",
		Text:        "#16191d",
		Muted:       "#5f6773",
		Ac:          "#fe2c55",
		Buehne:      "#0e1420",
		BuehneLine:  "#1d2739",
		ColorScheme: "light",
	}

	// Define CSS variables for dark mode
	darkVars := MediaQueryVariables{
		Bg:          "#0f1115",
		Panel:       "#171a21",
		Line:        "#262b36",
		Text:        "#f2f4f8",
		Muted:       "#9aa3b2",
		ColorScheme: "dark",
	}

	// CSS template
	cssTemplate := `/* abstraction-provenance: {"artifact_sha256": "53a49e111e71471caba88613b8b30aa7d1b36d0e3a85061120424c4596cfd917", "source_sha256": "94885729e4ba377ddf2cb9714fce69ca5f9b052fac60946fde97fad90b92060b", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@tiktok-monitor:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

:root{
  --bg:{{.Light.Bg}}; --panel:{{.Light.Panel}}; --line:{{.Light.Line}}; --text:{{.Light.Text}}; --muted:{{.Light.Muted}};
  --ac:{{.Light.Ac}}; --buehne:{{.Light.Buehne}}; --buehne-line:{{.Light.BuehneLine}};
  color-scheme: {{.Light.ColorScheme}};
}
@media (prefers-color-scheme: dark){
  :root{ --bg:{{.Dark.Bg}}; --panel:{{.Dark.Panel}}; --line:{{.Dark.Line}}; --text:{{.Dark.Text}}; --muted:{{.Dark.Muted}};
         color-scheme: {{.Dark.ColorScheme}}; }
}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--text);
     font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
.wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}
.technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;
         color:var(--ac);margin:0 0 10px}
h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}
.lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}
.raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}
@media (max-width:880px){ .raster{grid-template-columns:1fr} }
.buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;
        min-height:520px;aspect-ratio:16/11}
.buehne canvas{display:block;width:100%;height:100%}
.knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}
button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;
       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}
button:hover{border-color:var(--ac)}
button[aria-pressed="true"]{background:var(--ac);border-color:var(--ac);color:#fff}
.karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}
.karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;
          color:var(--muted);margin:0 0 12px}
.karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}
.karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}
.feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}
.feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;
         color:var(--muted);margin:0 0 3px}
.feld dd{margin:0;font-weight:650}
.blaettern{display:flex;gap:8px;margin-top:16px}
.blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}
.legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}
.legende span{display:inline-flex;align-items:center;gap:9px}
.strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}
.fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}
.fehler{padding:40px;text-align:center;color:var(--muted)}
a{color:var(--ac)}`
	
	// Parse the template
	tmpl, err := template.New("css").Parse(cssTemplate)
	if err != nil {
		fmt.Printf("Error parsing template: %v\n", err)
		os.Exit(1)
	}

	// Create the output file
	file, err := os.Create(outputFile)
	if err != nil {
		fmt.Printf("Error creating file: %v\n", err)
		os.Exit(1)
	}
	defer file.Close()

	// Data structure for template
	data := struct {
		Light CSSVariables
		Dark  MediaQueryVariables
	}{
		Light: lightVars,
		Dark:  darkVars,
	}

	// Execute the template and write to file
	err = tmpl.Execute(file, data)
	if err != nil {
		fmt.Printf("Error executing template: %v\n", err)
		os.Exit(1)
	}

	fmt.Printf("CSS file generated successfully: %s\n", outputFile)
}
