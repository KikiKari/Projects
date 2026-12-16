// abstraction-provenance: {"artifact_sha256": "f91ed4a1b86beb6c08da75c60cafcff5f02435213248883fd3cb19cd39a3411d", "source_sha256": "c0503cc07b1d09d76f48a30dced090d887c9fac1aaf6c35938f3d418b46db72c", "target_language": "go"}
// websearch-research.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-research.sh
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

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

type Message struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

type Plugin struct {
	ID         string `json:"id"`
	Engine     string `json:"engine,omitempty"`
	MaxResults int    `json:"max_results,omitempty"`
}

type Request struct {
	Model    string    `json:"model"`
	Messages []Message `json:"messages"`
	Plugins  []Plugin  `json:"plugins,omitempty"`
}

type MessageResponse struct {
	Content *string `json:"content"`
}

type Choice struct {
	Message MessageResponse `json:"message"`
}

type Response struct {
	Choices []Choice `json:"choices"`
}

func doRequest(model, content string, plugins []Plugin) (string, error) {
	reqBody := Request{
		Model:    model,
		Messages: []Message{{Role: "user", Content: content}},
		Plugins:  plugins,
	}
	jsonData, err := json.Marshal(reqBody)
	if err != nil {
		return "", err
	}
	req, err := http.NewRequest("POST", "https://openrouter.ai/api/v1/chat/completions", bytes.NewBuffer(jsonData))
	if err != nil {
		return "", err
	}
	req.Header.Set("Authorization", "Bearer "+os.Getenv("OPENROUTER_API_KEY"))
	req.Header.Set("Content-Type", "application/json")
	client := &http.Client{}
	resp, err := client.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	body, err := io.ReadAll(resp.Body)
	if err != nil {
		return "", err
	}
	var response Response
	if err := json.Unmarshal(body, &response); err != nil {
		return "", err
	}
	if len(response.Choices) > 0 && response.Choices[0].Message.Content != nil {
		return *response.Choices[0].Message.Content, nil
	}
	return "Keine Ergebnisse", nil
}

func main() {
	if len(os.Args) < 2 || os.Args[1] == "" {
		fmt.Printf("Verwendung: %s \"Problem Beschreibung\" [OUTPUT_DIR]\n", os.Args[0])
		os.Exit(1)
	}
	query := os.Args[1]
	outputDir := "./research"
	if len(os.Args) > 2 {
		outputDir = os.Args[2]
	}

	if err := os.MkdirAll(outputDir, 0755); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Erstellen des Verzeichnisses: %v\n", err)
		os.Exit(1)
	}

	outputFile := filepath.Join(outputDir, fmt.Sprintf("incident_%s.md", time.Now().Format("20060102_150405")))
	file, err := os.Create(outputFile)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler beim Erstellen der Datei: %v\n", err)
		os.Exit(1)
	}
	defer file.Close()

	fmt.Fprintf(file, "# Incident Research\n")
	fmt.Fprintf(file, "Datum: %s\n", time.Now().Format(time.UnixDate))
	fmt.Fprintf(file, "Query: %s\n", query)
	fmt.Fprintf(file, "\n")

	// 1. EXA für schnelle Recherche
	fmt.Fprintf(file, "## 1. Schnelle Recherche (EXA)\n")
	content, err := doRequest("openai/gpt-5.6-terra", query, []Plugin{{ID: "web", Engine: "exa", MaxResults: 5}})
	if err == nil {
		fmt.Fprintf(file, "%s\n", content)
	}
	fmt.Fprintf(file, "\n---\n")

	// 2. Verifizierte Quellen (Perplexity) falls verfügbar
	fmt.Fprintf(file, "## 2. Verifizierte Fakten (Perplexity)\n")
	content, err = doRequest("perplexity/sonar:online", query+" troubleshooting", nil)
	if err == nil {
		fmt.Fprintf(file, "%s\n", content)
	}
	fmt.Fprintf(file, "\nGespeichert in: %s\n", outputFile)
}
