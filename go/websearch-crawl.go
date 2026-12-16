// abstraction-provenance: {"artifact_sha256": "71da1d2961218f803ac21b0adc27fb6ad2a51aad1d1e92c4dea67e31b06c6fec", "source_sha256": "bc6d9d9211dbadb3ff2a952919516a799d4d9c3806f6937fd3693a9cb500f662", "target_language": "go"}
// websearch-crawl.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-crawl.sh
// auch in: OpenClaw@gateway2:scripts/websearch-crawl.sh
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
	"strings"
	"time"
)

// Web Search Script: Website Crawling mit Firecrawl
// Verwendung: ./websearch-crawl.sh <URL> [OUTPUT_DIR]

const apiBase = "https://api.firecrawl.dev/v1"

func main() {
	websiteURL := ""
	if len(os.Args) > 1 {
		websiteURL = os.Args[1]
	}

	outputDir := "./crawled"
	if len(os.Args) > 2 && os.Args[2] != "" {
		outputDir = os.Args[2]
	}

	apiKey := os.Getenv("FIRECRAWL_API_KEY")
	if apiKey == "" {
		apiKey = readOpenRouterKey()
	}

	if websiteURL == "" {
		fmt.Printf("Verwendung: %s <URL> [OUTPUT_DIR]\n", os.Args[0])
		os.Exit(1)
	}

	if err := os.MkdirAll(outputDir, 0o755); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler: %v\n", err)
		os.Exit(1)
	}
	fmt.Printf("Crawling %s...\n", websiteURL)

	// Crawl starten
	payload := map[string]interface{}{
		"url":   websiteURL,
		"limit": 100,
		"scrapeOptions": map[string]interface{}{
			"formats": []string{"markdown"},
		},
	}
	requestBody, err := json.Marshal(payload)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Fehler: %v\n", err)
		os.Exit(1)
	}

	crawlResponse, err := doRequest(http.MethodPost, apiBase+"/crawl", apiKey, requestBody)
	if err != nil {
		crawlResponse = nil
	}

	crawlID := jqField(crawlResponse, "id")
	if crawlID == "" {
		fmt.Println("Fehler: Crawl konnte nicht gestartet werden")
		fmt.Println(prettyJSON(crawlResponse))
		os.Exit(1)
	}

	fmt.Printf("Crawl ID: %s\n", crawlID)

	// Status prüfen
	for {
		statusResponse, err := doRequest(http.MethodGet, apiBase+"/crawl/"+crawlID, apiKey, nil)
		if err != nil {
			statusResponse = nil
		}
		status := jqField(statusResponse, "status")
		if status == "" {
			status = "unknown"
		}
		fmt.Printf("Status: %s\n", status)

		if status == "completed" {
			filename := filepath.Join(outputDir, time.Now().Format("20060102")+"_crawl.json")
			if err := os.WriteFile(filename, statusResponse, 0o644); err != nil {
				fmt.Fprintf(os.Stderr, "Fehler: %v\n", err)
				os.Exit(1)
			}
			fmt.Printf("Gespeichert in %s\n", outputDir)
			break
		} else if status == "failed" {
			fmt.Println("Crawl fehlgeschlagen")
			os.Exit(1)
		}
		time.Sleep(5 * time.Second)
	}
}

// doRequest führt eine HTTP-Anfrage aus und liefert den Antwort-Body zurück.
func doRequest(method, url, apiKey string, body []byte) ([]byte, error) {
	var reader io.Reader
	if body != nil {
		reader = bytes.NewReader(body)
	}

	req, err := http.NewRequest(method, url, reader)
	if err != nil {
		return nil, err
	}
	req.Header.Set("Authorization", "Bearer "+apiKey)
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}

	client := &http.Client{Timeout: 120 * time.Second}
	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	return io.ReadAll(resp.Body)
}

// jqField entspricht `jq -r '.<field> // empty'` für ein Top-Level-Feld.
func jqField(data []byte, field string) string {
	if len(data) == 0 {
		return ""
	}
	var obj map[string]interface{}
	if err := json.Unmarshal(data, &obj); err != nil {
		return ""
	}
	value, ok := obj[field]
	if !ok || value == nil {
		return ""
	}
	switch v := value.(type) {
	case string:
		return v
	case bool:
		if !v {
			return ""
		}
		return "true"
	default:
		return fmt.Sprint(v)
	}
}

// prettyJSON entspricht `jq '.'`; bei ungültigem JSON wird das Original ausgegeben.
func prettyJSON(data []byte) string {
	if len(data) == 0 {
		return ""
	}
	var out bytes.Buffer
	if err := json.Indent(&out, data, "", "  "); err != nil {
		return string(data)
	}
	return out.String()
}

// readOpenRouterKey entspricht:
// grep OPENROUTER ~/.openclaw/openclaw.env 2>/dev/null | cut -d'"' -f2
func readOpenRouterKey() string {
	home, err := os.UserHomeDir()
	if err != nil {
		return ""
	}
	data, err := os.ReadFile(filepath.Join(home, ".openclaw", "openclaw.env"))
	if err != nil {
		return ""
	}
	for _, line := range strings.Split(string(data), "\n") {
		if !strings.Contains(line, "OPENROUTER") {
			continue
		}
		parts := strings.Split(line, "\"")
		if len(parts) > 1 {
			return parts[1]
		}
		return line
	}
	return ""
}
