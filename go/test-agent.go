// abstraction-provenance: {"artifact_sha256": "0089d554b334bd01ee74c242ef28fd00b14bc8386698ce1ec91ded9c29ac04d5", "source_sha256": "4206ddea85e6e63865388488399d2e874412555d623d8758c0369a860e6a0315", "target_language": "go"}
// test-agent.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:perplexity-pack/files/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:perplexity-pack/files/workspace/skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway1:skills/perplexity-pro-search/scripts/test-agent.sh
// auch in: OpenClaw@gateway2:skills/perplexity-pro-search/scripts/test-agent.sh
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"sort"
)

type agentResult struct {
	Keys        interface{} `json:"keys"`
	ID          interface{} `json:"id"`
	Status      interface{} `json:"status"`
	OutputCount int         `json:"output_count"`
	Error       interface{} `json:"error"`
}

func main() {
	apiKey := os.Getenv("PERPLEXITY_API_KEY")
	if apiKey == "" {
		fmt.Fprintln(os.Stderr, "PERPLEXITY_API_KEY is required")
		os.Exit(1)
	}

	prompt := "Compare recent open-source LLMs in terms of performance, licensing, and practical use."
	if len(os.Args) > 1 {
		prompt = os.Args[1]
	}

	tmpdir := os.Getenv("TMPDIR")
	if tmpdir == "" {
		tmpdir = "/tmp"
	}
	out := filepath.Join(tmpdir, "perplexity-agent-test.json")

	payload, err := json.Marshal(map[string]string{
		"preset": "fast-search",
		"input":  prompt,
	})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	req, err := http.NewRequest(http.MethodPost, "https://api.perplexity.ai/v1/agent", bytes.NewReader(payload))
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	req.Header.Set("Authorization", "Bearer "+apiKey)
	req.Header.Set("Content-Type", "application/json")

	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	if err := os.WriteFile(out, body, 0644); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	fmt.Printf("agent_http=%d\n", resp.StatusCode)

	var doc interface{}
	if err := json.Unmarshal(body, &doc); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	enc := json.NewEncoder(os.Stdout)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	if err := enc.Encode(buildResult(doc)); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func buildResult(doc interface{}) agentResult {
	res := agentResult{Keys: []string{}}

	switch v := doc.(type) {
	case map[string]interface{}:
		ks := make([]string, 0, len(v))
		for k := range v {
			ks = append(ks, k)
		}
		sort.Strings(ks)
		res.Keys = ks
		res.ID = jqAlt(v["id"])
		res.Status = jqAlt(v["status"])
		res.Error = jqAlt(v["error"])
		res.OutputCount = jqLength(jqAltDefault(v["output"]))
	case []interface{}:
		ks := make([]int, len(v))
		for i := range v {
			ks[i] = i
		}
		res.Keys = ks
	}

	return res
}

func jqAlt(v interface{}) interface{} {
	if v == nil {
		return nil
	}
	if b, ok := v.(bool); ok && !b {
		return nil
	}
	return v
}

func jqAltDefault(v interface{}) interface{} {
	if v == nil {
		return []interface{}{}
	}
	if b, ok := v.(bool); ok && !b {
		return []interface{}{}
	}
	return v
}

func jqLength(v interface{}) int {
	switch x := v.(type) {
	case nil:
		return 0
	case []interface{}:
		return len(x)
	case map[string]interface{}:
		return len(x)
	case string:
		return len([]rune(x))
	case float64:
		if x < 0 {
			return int(-x)
		}
		return int(x)
	}
	return 0
}
