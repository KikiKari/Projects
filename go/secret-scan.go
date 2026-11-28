// abstraction-provenance: {"artifact_sha256": "ebfe7305cf37bd31e2e402da954ae0993fdf17e5d7eca1357a3b62743a3a5add", "source_sha256": "5ea1a8c9a13631404f27bfdb1410099cd81f89038616abac4b49bd62666db56a", "target_language": "go"}
// secret-scan.mjs — portiert nach go
// Quelle: javascript, Onboarding@main:scripts/secret-scan.mjs
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

var (
	skipped = map[string]bool{
		"node_modules":              true,
		".next":                     true,
		".git":                      true,
		".pytest_cache":             true,
		"__pycache__":               true,
		"media-production/raw":      true,
		"media-production/private":  true,
	}
	patterns = []*regexp.Regexp{
		regexp.MustCompile(`sk-(?:proj|svcacct|ant|or-v1|admin)-[A-Za-z0-9_-]{20,}`),
		regexp.MustCompile(`(?:nvapi|lin_api|ntn|vcp)_[A-Za-z0-9_-]{20,}`),
		regexp.MustCompile(`ELEVENLABS_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}`),
		regexp.MustCompile(`WAVESPEED_API_KEY\s*=\s*["']?[A-Za-z0-9]{20,}`),
	}
	findings []string
)

func walk(root string) error {
	return filepath.WalkDir(root, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}

		rel, err := filepath.Rel(root, path)
		if err != nil {
			return err
		}

		// Prüfe ob Datei/Ordner übersprungen werden soll
		parts := strings.Split(rel, string(filepath.Separator))
		skip := false

		// Prüfe auf .env Dateien (außer .env.example)
		if d.Name() == ".env" || (strings.HasPrefix(d.Name(), ".env.") && d.Name() != ".env.example") {
			skip = true
		}

		// Prüfe auf übersprungene Pfade
		for _, part := range parts {
			if skipped[part] {
				skip = true
				break
			}
		}

		// Prüfe auf vollständige übersprungene Pfade
		if !skip {
			for skipPath := range skipped {
				if rel == skipPath || strings.HasPrefix(rel, skipPath+string(filepath.Separator)) {
					skip = true
					break
				}
			}
		}

		if skip {
			if d.IsDir() {
				return filepath.SkipDir
			}
			return nil
		}

		// Verarbeite Dateien
		if !d.IsDir() {
			info, err := d.Info()
			if err != nil {
				return nil
			}

			// Überspringe große Dateien (>2MB)
			if info.Size() >= 2000000 {
				return nil
			}

			// Lese Dateiinhalt
			content, err := os.ReadFile(path)
			if err != nil {
				return nil
			}

			// Prüfe auf Muster
			contentStr := string(content)
			for _, pattern := range patterns {
				if pattern.MatchString(contentStr) {
					findings = append(findings, rel)
					break
				}
			}
		}

		return nil
	})
}

func main() {
	root := ".."
	
	err := walk(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Scannen: %v\n", err)
		os.Exit(1)
	}

	if len(findings) > 0 {
		// Entferne Duplikate
		uniqueFindings := make(map[string]bool)
		var uniqueList []string
		for _, finding := range findings {
			if !uniqueFindings[finding] {
				uniqueFindings[finding] = true
				uniqueList = append(uniqueList, finding)
			}
		}
		
		fmt.Fprintf(os.Stderr, "Secret-Scan fehlgeschlagen: %s\n", strings.Join(uniqueList, ", "))
		os.Exit(1)
	}

	fmt.Println("Secret-Scan bestanden.")
}
