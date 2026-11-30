// abstraction-provenance: {"artifact_sha256": "820af64952eca3022e8dfeb18e3c89c9bc90262ae21e2e0eca81ca6163c8f108", "source_sha256": "6a75c99c60db4154a2a0f765da8126d4f34bba61eb74e6beb379994d505544fd", "target_language": "go"}
// 3d_44b946.css — portiert nach go
// Quelle: css, Projects@abstractions:css/3d_44b946.css
// Erzeugt: 2026-11-30 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"os"
	"text/template"
)

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintf(os.Stderr, "Usage: %s <output-file>\n", os.Args[0])
		os.Exit(1)
	}

	outputFile := os.Args[1]
	
	cssContent := struct {
		RootVars string
		DarkMode string
		BaseStyles string
		WrapStyles string
		TechnikStyles string
		H1Styles string
		LedeStyles string
		RasterStyles string
		RasterMediaQuery string
		BuehneStyles string
		KnoepfeStyles string
		ButtonStyles string
		KarteStyles string
		FeldStyles string
		BlaetternStyles string
		LegendeStyles string
		FussStyles string
		FehlerStyles string
		LinkStyles string
	}{
		RootVars: `--bg:#fbfaf7; --panel:#fff; --line:#e6e3dc; --text:#16191d; --muted:#5f6773;
  --ac:#0f766e; --buehne:#0e1420; --buehne-line:#1d2739;
  color-scheme: light;`,
		DarkMode: `  :root{ --bg:#0f1115; --panel:#171a21; --line:#262b36; --text:#f2f4f8; --muted:#9aa3b2;
         color-scheme: dark; }`,
		BaseStyles: `*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--text);
     font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}`,
		WrapStyles: `.wrap{max-width:1240px;margin:0 auto;padding:34px 22px 60px}`,
		TechnikStyles: `.technik{font-size:12px;font-weight:700;letter-spacing:.1em;text-transform:uppercase;
         color:var(--ac);margin:0 0 10px}`,
		H1Styles: `h1{font-size:clamp(30px,5vw,52px);line-height:1.05;margin:0 0 14px;letter-spacing:-.03em}`,
		LedeStyles: `.lede{font-size:16.5px;color:var(--muted);max-width:62ch;margin:0 0 26px}`,
		RasterStyles: `.raster{display:grid;grid-template-columns:minmax(0,1fr) 288px;gap:18px;align-items:start}`,
		RasterMediaQuery: `  .raster{grid-template-columns:1fr} `,
		BuehneStyles: `.buehne{position:relative;background:var(--buehne);border-radius:14px;overflow:hidden;
        min-height:520px;aspect-ratio:16/11}
.buehne canvas{display:block;width:100%;height:100%}`,
		KnoepfeStyles: `.knoepfe{position:absolute;top:14px;right:14px;display:flex;gap:8px;z-index:2}`,
		ButtonStyles: `button{font:inherit;font-size:14px;font-weight:650;padding:9px 14px;border-radius:9px;
       border:1px solid var(--line);background:var(--panel);color:var(--text);cursor:pointer}
button:hover{border-color:var(--ac)}
button[aria-pressed="true"]{background:var(--ac);border-color:var(--ac);color:#fff}`,
		KarteStyles: `.karte{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:20px}
.karte h2{font-size:11px;font-weight:700;letter-spacing:.09em;text-transform:uppercase;
          color:var(--muted);margin:0 0 12px}
.karte h3{font-size:23px;margin:0 0 4px;letter-spacing:-.02em}
.karte .sub{color:var(--muted);margin:0 0 18px;font-size:14.5px}`,
		FeldStyles: `.feld{border-top:1px solid var(--line);padding:12px 0 0;margin:0 0 12px}
.feld dt{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;
         color:var(--muted);margin:0 0 3px}
.feld dd{margin:0;font-weight:650}`,
		BlaetternStyles: `.blaettern{display:flex;gap:8px;margin-top:16px}
.blaettern button{flex:1;text-align:center;line-height:1.25;padding:11px 8px}`,
		LegendeStyles: `.legende{display:flex;gap:22px;flex-wrap:wrap;margin:16px 0 0;font-size:13.5px;color:var(--muted)}
.legende span{display:inline-flex;align-items:center;gap:9px}
.strich{width:30px;height:0;border-top-width:3px;border-top-style:solid;display:inline-block}`,
		FussStyles: `.fuss{margin:14px 0 0;font-size:13px;color:var(--muted);max-width:80ch}`,
		FehlerStyles: `.fehler{padding:40px;text-align:center;color:var(--muted)}`,
		LinkStyles: `a{color:var(--ac)}`,
	}

	tmpl := `/* abstraction-provenance: {"artifact_sha256": "1f978e8c21c98d37fe72bb3120cfa483a0ba69f101e4593c56df63ddf36cdebf", "source_sha256": "44b94693f002cdbf68dac4e3bb32cff2600b7ff9320fbd036ebc07aa0df7f30a", "target_language": "css"} */
/* 3d.html — portiert nach css */
/* Quelle: html, Projects@Vision-Check:public/3d.html */
/* Erzeugt: 2026-11-26 durch ABSTRACTIONS_MANAGER.py */

:root{
  {{.RootVars}}
}
@media (prefers-color-scheme: dark){
{{.DarkMode}}
}
{{.BaseStyles}}
{{.WrapStyles}}
{{.TechnikStyles}}
{{.H1Styles}}
{{.LedeStyles}}
{{.RasterStyles}}
@media (max-width:880px){ 
{{.RasterMediaQuery}}
}
{{.BuehneStyles}}
{{.KnoepfeStyles}}
{{.ButtonStyles}}
{{.KarteStyles}}
{{.FeldStyles}}
{{.BlaetternStyles}}
{{.LegendeStyles}}
{{.FussStyles}}
{{.FehlerStyles}}
{{.LinkStyles}}
`

	t, err := template.New("css").Parse(tmpl)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error parsing template: %v\n", err)
		os.Exit(1)
	}

	file, err := os.Create(outputFile)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating file: %v\n", err)
		os.Exit(1)
	}
	defer file.Close()

	err = t.Execute(file, cssContent)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error executing template: %v\n", err)
		os.Exit(1)
	}
}
