// abstraction-provenance: {"artifact_sha256": "c58f2d2c8a1bad3918bd30d1a51f3de6bc21656f630a6b39b9cb9ac266477507", "source_sha256": "5b19bba778485b72894d3e7b04adf4782d842ad89c9cb89bd33639183c7b6075", "target_language": "go"}
// tavily_search.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/tavily/scripts/tavily_search.py
// auch in: OpenClaw@gateway2:skills/tavily/scripts/tavily_search.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"
)

const (
	apiURL = "https://api.tavily.com/search"
	helpText = `Tavily AI Search - Optimized search for LLMs

Usage: tavily_search [options] query

Examples:
  # Basic search
  tavily_search "What is quantum computing?"

  # Advanced search with more results
  tavily_search "Climate change solutions" --depth advanced --max-results 10

  # News-focused search
  tavily_search "AI developments" --topic news

  # Domain filtering
  tavily_search "Python tutorials" --include-domains python.org --exclude-domains w3schools.com

  # Include images in results
  tavily_search "Eiffel Tower" --images

Environment Variables:
  TAVILY_API_KEY    Your Tavily API key (get one at https://tavily.com)

Options:
  --api-key KEY           Tavily API key (or set TAVILY_API_KEY env var)
  --depth DEPTH           Search depth: basic or advanced (default: basic)
  --topic TOPIC           Search topic: general or news (default: general)
  --max-results N         Maximum number of results (1-10; default: 5)
  --no-answer             Exclude AI-generated answer summary
  --raw-content           Include raw HTML content of sources
  --images                Include relevant images in results
  --include-domains LIST  List of domains to specifically include
  --exclude-domains LIST  List of domains to exclude
  --json                  Output raw JSON response
  -h, --help              Show this help message
`
)

type options struct {
	query          string
	apiKey         string
	depth          string
	topic          string
	maxResults     int
	includeAnswer  bool
	rawContent     bool
	images         bool
	includeDomains []string
	excludeDomains []string
	jsonOutput     bool
}

func search(
	query string,
	apiKey string,
	searchDepth string,
	topic string,
	maxResults int,
	includeAnswer bool,
	includeRawContent bool,
	includeImages bool,
	includeDomains []string,
	excludeDomains []string,
) map[string]interface{} {
	if apiKey == "" {
		return map[string]interface{}{
			"error":              "Tavily API key required. Get one at https://tavily.com",
			"setup_instructions": "Set TAVILY_API_KEY environment variable or pass --api-key",
		}
	}

	params := map[string]interface{}{
		"api_key":             apiKey,
		"query":               query,
		"search_depth":        searchDepth,
		"topic":               topic,
		"max_results":         maxResults,
		"include_answer":      includeAnswer,
		"include_raw_content": includeRawContent,
		"include_images":      includeImages,
	}
	if len(includeDomains) > 0 {
		params["include_domains"] = includeDomains
	}
	if len(excludeDomains) > 0 {
		params["exclude_domains"] = excludeDomains
	}

	body, err := json.Marshal(params)
	if err != nil {
		return map[string]interface{}{"error": err.Error(), "query": query}
	}

	req, err := http.NewRequest(http.MethodPost, apiURL, bytes.NewReader(body))
	if err != nil {
		return map[string]interface{}{"error": err.Error(), "query": query}
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Accept", "application/json")

	client := &http.Client{Timeout: 60 * time.Second}
	resp, err := client.Do(req)
	if err != nil {
		return map[string]interface{}{"error": err.Error(), "query": query}
	}
	defer resp.Body.Close()

	responseBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return map[string]interface{}{"error": err.Error(), "query": query}
	}
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		message := strings.TrimSpace(string(responseBody))
		if message == "" {
			message = resp.Status
		}
		return map[string]interface{}{
			"error": fmt.Sprintf("HTTP %d: %s", resp.StatusCode, message),
			"query": query,
		}
	}

	var response map[string]interface{}
	if err := json.Unmarshal(responseBody, &response); err != nil {
		return map[string]interface{}{"error": err.Error(), "query": query}
	}

	results, ok := response["results"]
	if !ok {
		results = []interface{}{}
	}
	images, ok := response["images"]
	if !ok {
		images = []interface{}{}
	}
	usage, ok := response["usage"]
	if !ok {
		usage = map[string]interface{}{}
	}

	return map[string]interface{}{
		"success":       true,
		"query":         query,
		"answer":        response["answer"],
		"results":       results,
		"images":        images,
		"response_time": response["response_time"],
		"usage":         usage,
	}
}

func parseOptions(args []string) (options, error) {
	opts := options{
		depth:         "basic",
		topic:         "general",
		maxResults:    5,
		includeAnswer: true,
	}

	var positional []string
	endOptions := false

	for i := 0; i < len(args); i++ {
		arg := args[i]
		if endOptions {
			positional = append(positional, arg)
			continue
		}
		if arg == "--" {
			endOptions = true
			continue
		}
		if arg == "-h" || arg == "--help" {
			fmt.Print(helpText)
			os.Exit(0)
		}
		if !strings.HasPrefix(arg, "--") {
			positional = append(positional, arg)
			continue
		}

		name, value, hasValue := strings.Cut(strings.TrimPrefix(arg, "--"), "=")
		switch name {
		case "no-answer":
			if hasValue {
				return opts, fmt.Errorf("option --no-answer does not take a value")
			}
			opts.includeAnswer = false
		case "raw-content":
			if hasValue {
				return opts, fmt.Errorf("option --raw-content does not take a value")
			}
			opts.rawContent = true
		case "images":
			if hasValue {
				return opts, fmt.Errorf("option --images does not take a value")
			}
			opts.images = true
		case "json":
			if hasValue {
				return opts, fmt.Errorf("option --json does not take a value")
			}
			opts.jsonOutput = true
		case "api-key", "depth", "topic", "max-results":
			if !hasValue {
				if i+1 >= len(args) || strings.HasPrefix(args[i+1], "--") {
					return opts, fmt.Errorf("option --%s requires an argument", name)
				}
				i++
				value = args[i]
			}
			switch name {
			case "api-key":
				opts.apiKey = value
			case "depth":
				if value != "basic" && value != "advanced" {
					return opts, fmt.Errorf("invalid choice: %q (choose from 'basic', 'advanced')", value)
				}
				opts.depth = value
			case "topic":
				if value != "general" && value != "news" {
					return opts, fmt.Errorf("invalid choice: %q (choose from 'general', 'news')", value)
				}
				opts.topic = value
			case "max-results":
				n, err := strconv.Atoi(value)
				if err != nil {
					return opts, fmt.Errorf("invalid int value: %q", value)
				}
				opts.maxResults = n
			}
		case "include-domains", "exclude-domains":
			var domains []string
			if hasValue {
				domains = append(domains, value)
			}
			for i+1 < len(args) && !strings.HasPrefix(args[i+1], "--") {
				i++
				domains = append(domains, args[i])
			}
			if len(domains) == 0 {
				return opts, fmt.Errorf("option --%s requires at least one argument", name)
			}
			if name == "include-domains" {
				opts.includeDomains = append(opts.includeDomains, domains...)
			} else {
				opts.excludeDomains = append(opts.excludeDomains, domains...)
			}
		default:
			return opts, fmt.Errorf("unrecognized argument: --%s", name)
		}
	}

	if len(positional) != 1 {
		if len(positional) == 0 {
			return opts, errors.New("the following arguments are required: query")
		}
		return opts, errors.New("expected one query argument")
	}
	opts.query = positional[0]
	return opts, nil
}

func printJSON(value interface{}) {
	encoder := json.NewEncoder(os.Stdout)
	encoder.SetIndent("", "  ")
	encoder.SetEscapeHTML(false)
	if err := encoder.Encode(value); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func truthy(value interface{}) bool {
	if value == nil {
		return false
	}
	switch v := value.(type) {
	case bool:
		return v
	case string:
		return v != ""
	case float64:
		return v != 0
	case int:
		return v != 0
	case []interface{}:
		return len(v) > 0
	case []string:
		return len(v) > 0
	case map[string]interface{}:
		return len(v) > 0
	default:
		return true
	}
}

func pythonString(value interface{}) string {
	if value == nil {
		return "None"
	}
	return fmt.Sprint(value)
}

func getOr(value interface{}, key string, fallback interface{}) interface{} {
	if m, ok := value.(map[string]interface{}); ok {
		if v, exists := m[key]; exists {
			return v
		}
	}
	return fallback
}

func printHumanResult(result map[string]interface{}) {
	if _, hasError := result["error"]; hasError {
		fmt.Fprintf(os.Stderr, "Error: %v\n", result["error"])
		if command, ok := result["install_command"]; ok {
			fmt.Fprintf(os.Stderr, "\nTo install: %v\n", command)
		}
		if instructions, ok := result["setup_instructions"]; ok {
			fmt.Fprintf(os.Stderr, "\nSetup: %v\n", instructions)
		}
		os.Exit(1)
	}

	fmt.Printf("Query: %s\n", pythonString(result["query"]))
	responseTime := getOr(result, "response_time", "N/A")
	fmt.Printf("Response time: %ss\n", pythonString(responseTime))

	usage, ok := result["usage"].(map[string]interface{})
	var credits interface{} = "N/A"
	if ok {
		credits = getOr(usage, "credits", "N/A")
	}
	fmt.Printf("Credits used: %s\n\n", pythonString(credits))

	if answer := result["answer"]; truthy(answer) {
		fmt.Println("=== AI ANSWER ===")
		fmt.Println(answer)
		fmt.Println()
	}

	if items, ok := result["results"].([]interface{}); ok && len(items) > 0 {
		fmt.Println("=== RESULTS ===")
		for i, item := range items {
			entry, _ := item.(map[string]interface{})
			title := getOr(entry, "title", "No title")
			url := getOr(entry, "url", "N/A")
			score := getOr(entry, "score", "N/A")
			fmt.Printf("\n%d. %s\n", i+1, pythonString(title))
			fmt.Printf("   URL: %s\n", pythonString(url))
			switch value := score.(type) {
			case float64:
				fmt.Printf("   Score: %.3f\n", value)
			case int:
				fmt.Printf("   Score: %.3f\n", float64(value))
			default:
				fmt.Printf("   Score: %s\n", pythonString(value))
			}
			if content, ok := entry["content"].(string); ok && content != "" {
				if len(content) > 200 {
					content = content[:200] + "..."
				}
				fmt.Printf("   %s\n", content)
			}
		}
	}

	if images, ok := result["images"].([]interface{}); ok && len(images) > 0 {
		fmt.Printf("\n=== IMAGES (%d) ===\n", len(images))
		limit := len(images)
		if limit > 5 {
			limit = 5
		}
		for _, image := range images[:limit] {
			fmt.Printf("   %s\n", pythonString(image))
		}
	}
}

func main() {
	opts, err := parseOptions(os.Args[1:])
	if err != nil {
		fmt.Fprintf(os.Stderr, "usage: tavily_search [options] query\n")
		fmt.Fprintf(os.Stderr, "tavily_search: error: %v\n", err)
		os.Exit(2)
	}

	apiKey := opts.apiKey
	if apiKey == "" {
		apiKey = os.Getenv("TAVILY_API_KEY")
	}

	result := search(
		opts.query,
		apiKey,
		opts.depth,
		opts.topic,
		opts.maxResults,
		opts.includeAnswer,
		opts.rawContent,
		opts.images,
		opts.includeDomains,
		opts.excludeDomains,
	)

	if opts.jsonOutput {
		printJSON(result)
		return
	}
	printHumanResult(result)
}
