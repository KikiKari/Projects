// abstraction-provenance: {"artifact_sha256": "42d01cd052eb833da218802166709fce77401bc6dd75a5084bb3a5ae3fffc5af", "source_sha256": "ea6247e1d26f73d1c9ae232cc53809516285b628192347d8af94cdf6b93009e7", "target_language": "go"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c — portiert nach go
// Quelle: c, Projects@abstractions:c/1781743218784_0122af_023e80_016765_04d26f_1f4f57_89cc1c.c
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"encoding/base64"
	"fmt"
	"io"
	"os"
	"strings"
)

const (
	beginMarker = "/*HTML_CONTENT_BEGIN\n"
	endMarker   = "HTML_CONTENT_END*/"
)

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintf(os.Stderr, "Aufruf: %s <Ausgabedatei>\n", os.Args[0])
		os.Exit(1)
	}

	// Read the current executable file
	contents, err := os.ReadFile(os.Args[0])
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Lesen der Quelldatei %s\n", os.Args[0])
		os.Exit(1)
	}

	// Find the HTML content between markers
	start := strings.Index(string(contents), beginMarker)
	if start == -1 {
		fmt.Fprintf(os.Stderr, "Fehler beim Lesen der Quelldatei %s\n", os.Args[0])
		os.Exit(1)
	}
	start += len(beginMarker)

	end := strings.Index(string(contents[start:]), endMarker)
	if end == -1 {
		fmt.Fprintf(os.Stderr, "Fehler beim Lesen der Quelldatei %s\n", os.Args[0])
		os.Exit(1)
	}

	htmlContent := contents[start : start+end]

	// Write the HTML content to the output file
	err = os.WriteFile(os.Args[1], htmlContent, 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Schreiben der Datei %s: %v\n", os.Args[1], err)
		os.Exit(1)
	}
}
