// abstraction-provenance: {"artifact_sha256": "3804ef16801d3174dd628b7150543548a85c48290531b88b018a8ab95d5abdba", "source_sha256": "28ad3a35010164ac39fa0365d55c13b161321427a1a3be5a36fa3f7c01805c2b", "target_language": "go"}
// test-embeddings.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-embeddings.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-embeddings.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
)

type EmbeddingRequest struct {
	Input []string `json:"input"`
	Model string   `json:"model"`
}

type EmbeddingResponse struct {
	Model string `json:"model"`
	Data  []struct {
		Embedding []float64 `json:"embedding"`
	} `json:"data"`
	Error map[string]interface{} `json:"error"`
}

type Result struct {
	Keys       []string `json:"keys"`
	Model      string   `json:"model"`
	ItemCount  int      `json:"item_count"`
	FirstDim   int      `json:"first_dim"`
	Error      interface{} `json:"error"`
}

func main() {
	apiKey := os.Getenv("PERPLEXITY_API_KEY")
	if apiKey == "" {
		fmt.Fprintf(os.Stderr, "PERPLEXITY_API_KEY is required\n")
		os.Exit(1)
	}

	tmpDir := os.TempDir()
	if tmpDir == "" {
		tmpDir = "/tmp"
	}
	outFile := tmpDir + "/perplexity-embeddings-test.json"

	payload := EmbeddingRequest{
		Input: []string{
			"Scientists explore the universe driven by curiosity.",
			"Curiosity compels us to seek explanations, not just observations.",
			"Historical discoveries began with curious questions.",
			"The pursuit of knowledge distinguishes human curiosity from mere stimulus response.",
			"Philosophy examines the nature of curiosity.",
		},
		Model: "pplx-embed-v1-4b",
	}

	jsonPayload, err := json.Marshal(payload)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error marshaling payload: %v\n", err)
		os.Exit(1)
	}

	req, err := http.NewRequest("POST", "https://api.perplexity.ai/v1/embeddings", bytes.NewBuffer(jsonPayload))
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
		fmt.Fprintf(os.Stderr, "Error reading response: %v\n", err)
		os.Exit(1)
	}

	err = os.WriteFile(outFile, body, 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error writing to file: %v\n", err)
		os.Exit(1)
	}

	fmt.Printf("embeddings_http=%d\n", resp.StatusCode)

	var embeddingResp EmbeddingResponse
	err = json.Unmarshal(body, &embeddingResp)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error parsing response: %v\n", err)
		os.Exit(1)
	}

	var rawResponse map[string]interface{}
	err = json.Unmarshal(body, &rawResponse)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error parsing raw response: %v\n", err)
		os.Exit(1)
	}

	keys := make([]string, 0, len(rawResponse))
	for k := range rawResponse {
		keys = append(keys, k)
	}

	itemCount := 0
	if embeddingResp.Data != nil {
		itemCount = len(embeddingResp.Data)
	}

	firstDim := 0
	if itemCount > 0 && embeddingResp.Data[0].Embedding != nil {
		firstDim = len(embeddingResp.Data[0].Embedding)
	}

	result := Result{
		Keys:      keys,
		Model:     embeddingResp.Model,
		ItemCount: itemCount,
		FirstDim:  firstDim,
		Error:     embeddingResp.Error,
	}

	resultJSON, err := json.Marshal(result)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error marshaling result: %v\n", err)
		os.Exit(1)
	}

	fmt.Println(string(resultJSON))
}
