// abstraction-provenance: {"artifact_sha256": "7eacb5f369efc3dd3ba7759a08296b224d0556f6bdf94776cea689901d1234d4", "source_sha256": "a59c9e03ad5a927583611eea9bd6fd83fb11bd66e4b173fac2b618510f6c6b2e", "target_language": "go"}
// test-search.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-search.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-search.sh
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"strconv"
)

func main() {
	apiKey := os.Getenv("PERPLEXITY_API_KEY")
	if apiKey == "" {
		fmt.Fprintln(os.Stderr, "PERPLEXITY_API_KEY is required")
		os.Exit(1)
	}

	query := "Perplexity API Platform"
	if len(os.Args) > 1 {
		query = os.Args[1]
	}

	maxResultsStr := getEnvOrDefault("PERPLEXITY_MAX_RESULTS", "3")
	maxTokensPerPageStr := getEnvOrDefault("PERPLEXITY_MAX_TOKENS_PER_PAGE", "256")

	maxResults, err := strconv.Atoi(maxResultsStr)
	if err != nil {
		panic(err)
	}

	maxTokensPerPage, err := strconv.Atoi(maxTokensPerPageStr)
	if err != nil {
		panic(err)
	}

	tmpDir := getEnvOrDefault("TMPDIR", "/tmp")
	outFile := tmpDir + "/perplexity-search-test.json"

	requestBody := map[string]interface{}{
		"query":                query,
		"max_results":          maxResults,
		"max_tokens_per_page":  maxTokensPerPage,
	}

	jsonData, err := json.Marshal(requestBody)
	if err != nil {
		panic(err)
	}

	req, err := http.NewRequestWithContext(context.Background(), "POST", "https://api.perplexity.ai/search", bytes.NewBuffer(jsonData))
	if err != nil {
		panic(err)
	}

	req.Header.Set("Authorization", "Bearer "+apiKey)
	req.Header.Set("Content-Type", "application/json")

	client := &http.Client{}
	resp, err := client.Do(req)
	if err != nil {
		panic(err)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		panic(err)
	}

	err = os.WriteFile(outFile, body, 0644)
	if err != nil {
		panic(err)
	}

	fmt.Printf("search_http=%d\n", resp.StatusCode)

	var responseObj map[string]interface{}
	err = json.Unmarshal(body, &responseObj)
	if err != nil {
		panic(err)
	}

	resultKeys := make([]string, 0)
	for key := range responseObj {
		resultKeys = append(resultKeys, key)
	}

	results, hasResults := responseObj["results"].([]interface{})
	data, hasData := responseObj["data"].([]interface{})

	resultCount := 0
	if hasResults {
		resultCount = len(results)
	} else if hasData {
		resultCount = len(data)
	}

	var first interface{} = nil
	if hasResults && len(results) > 0 {
		first = results[0]
	} else if hasData && len(data) > 0 {
		first = data[0]
	}

	output := map[string]interface{}{
		"keys":        resultKeys,
		"result_count": resultCount,
		"first":       first,
	}

	jsonOutput, err := json.Marshal(output)
	if err != nil {
		panic(err)
	}

	fmt.Println(string(jsonOutput))
}

func getEnvOrDefault(key, defaultValue string) string {
	value := os.Getenv(key)
	if value == "" {
		return defaultValue
	}
	return value
}
