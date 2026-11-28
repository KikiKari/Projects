// abstraction-provenance: {"artifact_sha256": "9f4836fd33b778f693c9dc4d33248d8b4fbe1ff7c6f212de29e554cdf5025f75", "source_sha256": "9b72cb69e140323c5b1a7fb2297d54571e6dc00329fc26e09bf42f52e6dae2ba", "target_language": "go"}
// test-contextualized-embeddings.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-contextualized-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
)

func main() {
	apiKey := os.Getenv("PERPLEXITY_API_KEY")
	if apiKey == "" {
		fmt.Fprintln(os.Stderr, "PERPLEXITY_API_KEY is required")
		os.Exit(1)
	}

	tmpDir := os.TempDir()
	if tmpDirOverride := os.Getenv("TMPDIR"); tmpDirOverride != "" {
		tmpDir = tmpDirOverride
	}
	outPath := filepath.Join(tmpDir, "perplexity-contextualized-embeddings-test.json")

	payload := map[string]interface{}{
		"input": [][]string{
			{
				"OpenClaw can route web search through Perplexity.",
				"The Perplexity MCP server exposes search and reasoning tools.",
				"Contextualized embeddings improve document chunk retrieval.",
			},
		},
		"model": "pplx-embed-context-v1-4b",
	}

	jsonPayload, err := json.Marshal(payload)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error marshaling payload: %v\n", err)
		os.Exit(1)
	}

	req, err := http.NewRequestWithContext(context.Background(), "POST", "https://api.perplexity.ai/v1/contextualizedembeddings", bytes.NewBuffer(jsonPayload))
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating request: %v\n", err)
		os.Exit(1)
	}

	req.Header.Set("Authorization", "Bearer "+apiKey)
	req.Header.Set("Content-Type", "application/json")

	client := &http.Client{}
	resp, err := client.Do(req)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error making request: %v\n", err)
		os.Exit(1)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error reading response body: %v\n", err)
		os.Exit(1)
	}

	err = os.WriteFile(outPath, body, 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error writing to file: %v\n", err)
		os.Exit(1)
	}

	fmt.Printf("contextualized_embeddings_http=%d\n", resp.StatusCode)

	var responseData map[string]interface{}
	if err := json.Unmarshal(body, &responseData); err != nil {
		fmt.Fprintf(os.Stderr, "Error unmarshaling response: %v\n", err)
		os.Exit(1)
	}

	result := map[string]interface{}{
		"keys":              getKeys(responseData),
		"model":             getValueOrDefault(responseData, "model", nil),
		"document_count":    len(getArrayOrDefault(responseData, "data")),
		"first_chunk_count": len(getArrayOrEmpty(getArrayOrDefault(responseData, "data"), 0)),
		"error":             getValueOrDefault(responseData, "error", nil),
	}

	resultJSON, err := json.Marshal(result)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error marshaling result: %v\n", err)
		os.Exit(1)
	}

	fmt.Println(string(resultJSON))
}

func getKeys(m map[string]interface{}) []string {
	keys := make([]string, 0, len(m))
	for k := range m {
		keys = append(keys, k)
	}
	return keys
}

func getValueOrDefault(m map[string]interface{}, key string, defaultValue interface{}) interface{} {
	if val, exists := m[key]; exists {
		return val
	}
	return defaultValue
}

func getArrayOrDefault(m map[string]interface{}, key string) []interface{} {
	if val, exists := m[key]; exists {
		if arr, ok := val.([]interface{}); ok {
			return arr
		}
	}
	return []interface{}{}
}

func getArrayOrEmpty(arr []interface{}, index int) []interface{} {
	if index >= 0 && index < len(arr) {
		if subArr, ok := arr[index].(map[string]interface{}); ok {
			if data, ok := subArr["data"].([]interface{}); ok {
				return data
			}
		}
	}
	return []interface{}{}
}
