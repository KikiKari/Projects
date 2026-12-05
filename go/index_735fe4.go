// abstraction-provenance: {"artifact_sha256": "569b54eeca9cd83cb21e5c258405a8f066cc55b42ef8200c11a397a3ab88cf26", "source_sha256": "735fe4b2c74b10f265f715cd4e85d574f46a7132d2e592703b5e712888470105", "target_language": "go"}
// index.html — portiert nach go
// Quelle: html, OpenClaw@main:index.html
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

//usr/bin/env go run "$0" "$@"; exit $?
package main

import (
	"html/template"
	"os"
)

type PageData struct {
	Lang           string
	Charset        string
	Favicon        string
	Viewport       string
	ThemeColor     string
	Description    string
	AppleTouchIcon string
	Manifest       string
	Title          string
	Noscript       string
	RootID         string
	ScriptSrc      string
}

func main() {
	if len(os.Args) < 2 {
		os.Stderr.WriteString("Usage: " + os.Args[0] + " <output-file>\n")
		os.Exit(1)
	}
	outputFile := os.Args[1]

	data := PageData{
		Lang:           "de",
		Charset:        "utf-8",
		Favicon:        "/favicon.ico",
		Viewport:       "width=device-width, initial-scale=1",
		ThemeColor:     "#0b1020",
		Description:    "OpenClaw Startseite für Repository, Dokumentation und Frontend-Branch.",
		AppleTouchIcon: "/logo192.png",
		Manifest:       "/manifest.json",
		Title:          "OpenClaw",
		Noscript:       "You need to enable JavaScript to run this app.",
		RootID:         "root",
		ScriptSrc:      "/src/index.jsx",
	}

	tmpl := `<!DOCTYPE html>
<html lang="{{.Lang}}">
  <head>
    <meta charset="{{.Charset}}" />
    <link rel="icon" href="{{.Favicon}}" />
    <meta name="viewport" content="{{.Viewport}}" />
    <meta name="theme-color" content="{{.ThemeColor}}" />
    <meta
      name="description"
      content="{{.Description}}"
    />
    <link rel="apple-touch-icon" href="{{.AppleTouchIcon}}" />
    <!--
      manifest.json provides metadata used when your web app is installed on a
      user's mobile device or desktop. See https://developers.google.com/web/fundamentals/web-app-manifest/
    -->
    <link rel="manifest" href="{{.Manifest}}" />
    <title>{{.Title}}</title>
  </head>
  <body>
    <noscript>{{.Noscript}}</noscript>
    <div id="{{.RootID}}"></div>
    <!--
      This HTML file is a template.
      If you open it directly in the browser, you will see an empty page.

      You can add webfonts, meta tags, or analytics to this file.
      The build step will place the bundled scripts into the <body> tag.

      To begin the development, run ` + "`npm start`" + ` or ` + "`yarn start`" + `.
      To create a production bundle, use ` + "`npm run build`" + ` or ` + "`yarn build`" + `.
    -->
  </body>
  <script type="module" src="{{.ScriptSrc}}"></script>
</html>
`

	t, err := template.New("index").Parse(tmpl)
	if err != nil {
		panic(err)
	}

	f, err := os.Create(outputFile)
	if err != nil {
		panic(err)
	}
	defer f.Close()

	err = t.Execute(f, data)
	if err != nil {
		panic(err)
	}
}
