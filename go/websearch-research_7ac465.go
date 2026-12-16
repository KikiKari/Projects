// abstraction-provenance: {"artifact_sha256": "5dc1df968e145ed39a0860f0c2f4e930fd606cecd69cc03e8e04758ab30b16ce", "source_sha256": "7ac46577dfb6ea1fb119478c7aab547910e5cce2c4868cc6361d70c8a9d6891f", "target_language": "go"}
// websearch-research.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway2:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

// Web Search Script: Deep Research für Incidents
// Verwendung: ./websearch-research "Beschreibung des Problems"
package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"time"
)

const apiURL = "https://openrouter.ai/api/v1/chat/completions"

// message ist eine einzelne Chat-Nachricht.
type message struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

// plugin beschreibt ein Web-Plugin (z. B. EXA).
type plugin struct {
	ID         string `json:"id"`
	Engine     string `json:"engine,omitempty"`
	MaxResults int    `json:"max_results,omitempty"`
}

// chatRequest ist der Anfragekörper für die Chat-Completions-API.
type chatRequest struct {
	Model    string    `json:"model"`
	Messages []message `json:"messages"`
	Plugins  []plugin  `json:"plugins,omitempty"`
}

// chatResponse ist die relevante Teilmenge der API-Antwort.
type chatResponse struct {
	Choices []struct {
		Message struct {
			Content *string `json:"content"`
		} `json:"message"`
	} `json:"choices"`
}

// queryOpenRouter sendet die Anfrage und liefert den Inhalt der ersten
// Antwort zurück; bei Fehlern "Keine Ergebnisse" (wie jq // "Keine Ergebnisse").
func queryOpenRouter(req chatRequest) string {
	const fallback = "Keine Ergebnisse"

	body, err := json.Marshal(req)
	if err != nil {
		return fallback
	}

	httpReq, err := http.NewRequest(http.MethodPost, apiURL, bytes.NewReader(body))
	if err != nil {
		return fallback
	}
	httpReq.Header.Set("Authorization", "Bearer "+os.Getenv("OPENROUTER_API_KEY"))
	httpReq.Header.Set("Content-Type", "application/json")

	client := &http.Client{Timeout: 120 * time.Second}
	resp, err := client.Do(httpReq)
	if err != nil {
		return fallback
	}
	defer resp.Body.Close()

	data, err := io.ReadAll(resp.Body)
	if err != nil {
		return fallback
	}

	var parsed chatResponse
	if err := json.Unmarshal(data, &parsed); err != nil {
		return fallback
	}
	if len(parsed.Choices) == 0 || parsed.Choices[0].Message.Content == nil {
		return fallback
	}
	return *parsed.Choices[0].Message.Content
}

func main() {
	query := ""
	if len(os.Args) > 1 {
		query = os.Args[1]
	}
	outputDir := "./research"
	if len(os.Args) > 2 && os.Args[2] != "" {
		outputDir = os.Args[2]
	}

	if query == "" {
		fmt.Printf("Verwendung: %s \"Problem Beschreibung\" [OUTPUT_DIR]\n", os.Args[0])
		os.Exit(1)
	}

	if err := os.MkdirAll(outputDir, 0o755); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Anlegen des Ausgabeverzeichnisses: %v\n", err)
		os.Exit(1)
	}

	outputFile := filepath.Join(outputDir, "incident_"+time.Now().Format("20060102_150405")+".md")

	f, err := os.Create(outputFile)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Anlegen der Ausgabedatei: %v\n", err)
		os.Exit(1)
	}
	defer f.Close()

	fmt.Fprintf(f, "# Incident Research\n")
	fmt.Fprintf(f, "Datum: %s\n", time.Now().Format(time.UnixDate))
	fmt.Fprintf(f, "Query: %s\n", query)
	fmt.Fprintf(f, "\n")

	// 1. EXA für schnelle Recherche
	fmt.Fprintf(f, "## 1. Schnelle Recherche (EXA)\n")
	schnelleRecherche := queryOpenRouter(chatRequest{
		Model:    "openai/gpt-5.4-mini",
		Messages: []message{{Role: "user", Content: query}},
		Plugins:  []plugin{{ID: "web", Engine: "exa", MaxResults: 5}},
	})
	fmt.Fprintf(f, "%s\n", schnelleRecherche)

	fmt.Fprintf(f, "\n")
	fmt.Fprintf(f, "---\n")

	// 2. Verifizierte Quellen (Perplexity) falls verfügbar
	fmt.Fprintf(f, "## 2. Verifizierte Fakten (Perplexity)\n")
	verifizierteFakten := queryOpenRouter(chatRequest{
		Model:    "perplexity/sonar:online",
		Messages: []message{{Role: "user", Content: query + " troubleshooting"}},
	})
	fmt.Fprintf(f, "%s\n", verifizierteFakten)

	fmt.Fprintf(f, "\n")
	fmt.Printf("Gespeichert in: %s\n", outputFile)
}
