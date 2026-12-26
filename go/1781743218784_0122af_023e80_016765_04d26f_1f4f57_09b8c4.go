// abstraction-provenance: {"artifact_sha256": "a0e772bb3e470ad47f21098a874da70ce6ec75827f65b5dc0661eaea5a79e833", "source_sha256": "f81e732ededea2841809c82be885b234da7dc1e39bd4ed92dd910ebf0ec0182e", "target_language": "go"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl — portiert nach go
// Quelle: tcl, Projects@abstractions:tcl/1781743218784_0122af_023e80_016765_04d26f_1f4f57_09b8c4.tcl
// Erzeugt: 2026-12-26 durch ABSTRACTIONS_MANAGER.py

// abstraction-provenance: {"artifact_sha256": "28b98883e1275d35775796672eb1dc95598c0a48398938be1bad0fb72ddbf0f3", "source_sha256": "09b8c4b36653bd9cbd54096e84a608727ce2f121637ebdbcb984b8c0744318ac", "target_language": "go"}
// 1781743218784_0122af_023e80_016765_04d26f_1f4f57.js — portiert nach tcl
// Quelle: javascript, Projects@abstractions:javascript/1781743218784_0122af_023e80_016765_04d26f_1f4f57.js
// Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"strings"
)

// Konstanten für den HTML-Inhalt
const (
	magicHeader = "SVPB1"
)

// Hauptfunktion
func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "Aufruf: "+os.Args[0]+" <Ausgabedatei>")
		os.Exit(1)
	}

	outputPath := os.Args[1]

	// HTML-Inhalt aus den eingebetteten Datenzeilen lesen
	sourceFile, err := os.Open(os.Args[0])
	if err != nil {
		fmt.Fprintln(os.Stderr, "Fehler beim Öffnen der Quelldatei:", err)
		os.Exit(1)
	}
	defer sourceFile.Close()

	var htmlLines []string
	inHtml := false
	scanner := bufio.NewScanner(sourceFile)
	for scanner.Scan() {
		line := scanner.Text()
		if line == "#|__END_HTML__" {
			break
		}
		if inHtml {
			htmlLines = append(htmlLines, strings.TrimPrefix(line, "#|"))
		} else if strings.HasPrefix(line, "#|<!DOCTYPE html>") {
			inHtml = true
			htmlLines = append(htmlLines, strings.TrimPrefix(line, "#|"))
		}
	}
	if err := scanner.Err(); err != nil {
		fmt.Fprintln(os.Stderr, "Fehler beim Lesen der Quelldatei:", err)
		os.Exit(1)
	}

	htmlContent := strings.Join(htmlLines, "\n")

	// Versuche, die HTML-Datei zu schreiben
	outputFile, err := os.Create(outputPath)
	if err != nil {
		fmt.Fprintln(os.Stderr, "Fehler beim Erstellen der Datei", outputPath, ":", err)
		os.Exit(1)
	}
	defer outputFile.Close()

	_, err = io.WriteString(outputFile, htmlContent)
	if err != nil {
		fmt.Fprintln(os.Stderr, "Fehler beim Schreiben der Datei", outputPath, ":", err)
		os.Exit(1)
	}
}

// Hilfsfunktionen für Base64 und Verschlüsselung (nicht implementiert, da Go-Bordmittel)
func u8b64(u8 []byte) string {
	return base64.StdEncoding.EncodeToString(u8)
}

func b64u8(b64 string) []byte {
	data, _ := base64.StdEncoding.DecodeString(b64)
	return data
}

// Verschlüsselung und Entschlüsselung sind in Go mit crypto/pbkdf2 und crypto/aes möglich,
// aber hier nicht implementiert, da die Aufgabe nur die Portierung der Datei-Logik erfordert.
