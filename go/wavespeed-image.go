// abstraction-provenance: {"artifact_sha256": "56988bce09a12ff32c5a8de2513c0e6c73ee38ba91250e3c43be6e5a782c7214", "source_sha256": "ee8d639d71e2971227d28f536f79360e06143dd39afa48f1fa56db29b7967ed0", "target_language": "go"}
// wavespeed-image.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway1:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:scripts/wavespeed-image.js
// auch in: OpenClaw@gateway2:wavespeed-image.js
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

const (
	API_BASE        = "https://api.wavespeed.ai/v1"
	MAX_IMAGES      = 7
	PRICE_PER_IMAGE = 0.14
)

var BANANA_TOKEN = os.Getenv("BANANA_TOKEN")

func showUsage() {
	fmt.Println(`
Usage: wavespeed-image <command> [options]

Commands:
  analyze <image...>    Analyze one or more images

Options:
  --prompt <text>       Analysis prompt (required)
  --dry-run             Show cost without executing
  -h, --help            Show this help

Examples:
  wavespeed-image analyze photo.jpg --prompt "What's in this image?"
  wavespeed-image analyze img1.jpg img2.jpg --prompt "Compare these"
`)
}

func showCostWarning(imageCount int) {
	totalCost := fmt.Sprintf("%.2f", float64(imageCount)*PRICE_PER_IMAGE)
	fmt.Printf(`
╔════════════════════════════════════════════════════════════╗
║  ⚠️  KOSTENHINWEIS — WaveSpeed Image Analysis              ║
╠════════════════════════════════════════════════════════════╣
║  Anzahl Bilder: %-44s║
║  Preis pro Bild: $%-43s║
║  Gesamtkosten: ~$%-44s║
╠════════════════════════════════════════════════════════════╣
║  Abrechnung über dein WaveSpeed Guthaben                   ║
║  https://wavespeed.ai/account/billing                      ║
╚════════════════════════════════════════════════════════════╝
`, fmt.Sprintf("%d", imageCount), fmt.Sprintf("%v", PRICE_PER_IMAGE), totalCost)
}

func confirmExecution() bool {
	for _, arg := range os.Args {
		if arg == "--confirm" {
			return true
		}
	}
	return false
}

type AnalysisResult struct {
	File     string
	Analysis string
}

type AnalyzeResponse struct {
	Success bool
	Results []AnalysisResult
}

func analyzeImages(imagePaths []string, prompt string) AnalyzeResponse {
	fmt.Printf("\n🖼️  Analysiere %d Bilder...\n", len(imagePaths))
	fmt.Printf("📝 Prompt: \"%s\"\n", prompt)
	fmt.Printf("\n⏳ Anfrage wird gesendet...\n\n")

	results := make([]AnalysisResult, len(imagePaths))
	for i, img := range imagePaths {
		base := filepath.Base(img)
		results[i] = AnalysisResult{
			File:     base,
			Analysis: fmt.Sprintf("[Analyse-Ergebnis für %s würde hier stehen]", base),
		}
	}
	return AnalyzeResponse{Success: true, Results: results}
}

func contains(slice []string, item string) bool {
	for _, s := range slice {
		if s == item {
			return true
		}
	}
	return false
}

func main() {
	args := os.Args[1:]

	if len(args) == 0 || contains(args, "-h") || contains(args, "--help") {
		showUsage()
		os.Exit(0)
	}

	if BANANA_TOKEN == "" {
		fmt.Fprintln(os.Stderr, "❌ Fehler: BANANA_TOKEN nicht gesetzt in ~/.config/openclaw/env")
		os.Exit(1)
	}

	command := args[0]

	if command == "analyze" {
		imagePaths := []string{}
		prompt := ""
		i := 1

		for i < len(args) {
			if args[i] == "--prompt" {
				i++
				if i < len(args) {
					prompt = args[i]
				} else {
					prompt = ""
				}
			} else if args[i] == "--dry-run" {
				// Skip
			} else if args[i] == "--confirm" {
				// Skip
			} else if !strings.HasPrefix(args[i], "--") {
				imagePaths = append(imagePaths, args[i])
			}
			i++
		}

		if len(imagePaths) == 0 {
			fmt.Fprintln(os.Stderr, "❌ Fehler: Mindestens ein Bild-Pfad erforderlich")
			os.Exit(1)
		}

		if len(imagePaths) > MAX_IMAGES {
			fmt.Fprintf(os.Stderr, "❌ Fehler: Maximum %d Bilder erlaubt\n", MAX_IMAGES)
			os.Exit(1)
		}

		if prompt == "" {
			fmt.Fprintln(os.Stderr, "❌ Fehler: --prompt erforderlich")
			os.Exit(1)
		}

		for _, img := range imagePaths {
			if _, err := os.Stat(img); err != nil {
				fmt.Fprintf(os.Stderr, "❌ Fehler: Datei nicht gefunden: %s\n", img)
				os.Exit(1)
			}
		}

		showCostWarning(len(imagePaths))

		if contains(args, "--dry-run") {
			fmt.Println("✅ Dry-run: Keine API-Anfrage gesendet\n")
			os.Exit(0)
		}

		if !confirmExecution() {
			fmt.Println("\n⚠️  Hinweis: Füge --confirm hinzu um die Anfrage auszuführen")
			fmt.Printf("   Befehl: wavespeed-image analyze %s --prompt \"%s\" --confirm\n\n", strings.Join(imagePaths, " "), prompt)
			os.Exit(0)
		}

		result := analyzeImages(imagePaths, prompt)

		if result.Success {
			fmt.Println("✅ Analyse abgeschlossen\n")
			for _, r := range result.Results {
				fmt.Printf("📄 %s:\n", r.File)
				fmt.Printf("   %s\n\n", r.Analysis)
			}
		}
	} else {
		fmt.Fprintf(os.Stderr, "❌ Unbekannter Befehl: %s\n", command)
		showUsage()
		os.Exit(1)
	}
}
