// abstraction-provenance: {"artifact_sha256": "288d5f2fe4d007a936098f0660e531224fbb9c8b60a1ffb915c8441e3da63a21", "source_sha256": "4557114fc136c3240a55751a5790e051212e1e8b1c6e659b65b474a2cc2aff14", "target_language": "go"}
// update_readme_stats.py — portiert nach go
// Quelle: python, OpenClaw@main:scripts/update_readme_stats.py
// Erzeugt: 2026-12-16 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"regexp"
	"strings"
	"time"
)

const API_BASE = "https://clawhub.ai/api/v1"
var TOKEN = os.Getenv("CLAWHUB_TOKEN")

var SKILLS = [][2]string{
	{"Cluster Gateway", "cluster-gateway"},
	{"MCP Tool Utils", "mcp-tool-utils"},
	{"Reports Creator", "reports-creator"},
	{"Relay Node", "relay-node"},
	{"JSON Utils", "json-utils"},
	{"Log Collector", "log-collector"},
	{"TikTok Live Monitor", "tiktok-live-monitor"},
	{"Doc Scraper", "doc-scraper"},
	{"Workspace Database Manager", "workspace-database-manager"},
	{"Scripting Utils", "scripting-utils"},
}

func getMap(m map[string]interface{}, key string) map[string]interface{} {
	if m == nil {
		return nil
	}
	v, ok := m[key]
	if !ok || v == nil {
		return nil
	}
	if mm, ok := v.(map[string]interface{}); ok {
		return mm
	}
	return nil
}

func getInt(m map[string]interface{}, key string, def int) int {
	if m == nil {
		return def
	}
	v, ok := m[key]
	if !ok || v == nil {
		return def
	}
	switch x := v.(type) {
	case float64:
		return int(x)
	case int:
		return x
	case json.Number:
		i, err := x.Int64()
		if err == nil {
			return int(i)
		}
	}
	return def
}

func getString(m map[string]interface{}, key string, def string) string {
	if m == nil {
		return def
	}
	v, ok := m[key]
	if !ok || v == nil {
		return def
	}
	if s, ok := v.(string); ok {
		return s
	}
	return def
}

func getBool(m map[string]interface{}, key string, def bool) bool {
	if m == nil {
		return def
	}
	v, ok := m[key]
	if !ok || v == nil {
		return def
	}
	if b, ok := v.(bool); ok {
		return b
	}
	return def
}

func fetchSkill(slug string) (map[string]interface{}, error) {
	url := fmt.Sprintf("%s/skills/%s", API_BASE, slug)
	req, err := http.NewRequest("GET", url, nil)
	if err != nil {
		return nil, err
	}
	if TOKEN != "" {
		req.Header.Set("Authorization", "Bearer "+TOKEN)
	}
	req.Header.Set("Accept", "application/json")
	client := &http.Client{Timeout: 10 * time.Second}
	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("HTTP %d", resp.StatusCode)
	}
	var data map[string]interface{}
	if err := json.NewDecoder(resp.Body).Decode(&data); err != nil {
		return nil, err
	}
	return data, nil
}

func parseSkill(data map[string]interface{}) map[string]interface{} {
	skill := getMap(data, "skill")
	stats := getMap(skill, "stats")
	downloads := getInt(stats, "downloads", 0)
	latestVersion := getMap(data, "latestVersion")
	version := getString(latestVersion, "version", "1.0.0")
	mod := data["moderation"]

	security := "✅ Pass"
	if mod != nil {
		if modMap, ok := mod.(map[string]interface{}); ok {
			if getBool(modMap, "isMalwareBlocked", false) {
				security = "🚫 Blocked"
			} else {
				security = "🔍 Review"
			}
		}
	}

	if !strings.HasPrefix(version, "v") {
		version = "v" + version
	}

	return map[string]interface{}{
		"downloads": downloads,
		"version":   version,
		"security":  security,
	}
}

func main() {
	stats := make(map[string]map[string]interface{})
	errors := 0
	for _, skill := range SKILLS {
		name, slug := skill[0], skill[1]
		data, err := fetchSkill(slug)
		if err != nil {
			fmt.Fprintf(os.Stderr, "  ERR %s: %v\n", slug, err)
			errors++
			continue
		}
		s := parseSkill(data)
		stats[slug] = s
		dl := s["downloads"].(int)
		fmt.Printf("  OK  %s: %d downloads, %s, %s\n", slug, dl, s["version"], s["security"])
	}

	if len(stats) == 0 {
		fmt.Fprintln(os.Stderr, "No data fetched — aborting.")
		os.Exit(1)
	}

	contentBytes, err := os.ReadFile("README.md")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error reading README.md: %v\n", err)
		os.Exit(1)
	}
	content := string(contentBytes)

	for _, skill := range SKILLS {
		name, slug := skill[0], skill[1]
		if _, ok := stats[slug]; !ok {
			continue
		}
		dl := stats[slug]["downloads"].(int)
		pattern := fmt.Sprintf(`(?i)(\|\s*\[?%s\]?[^|]*\|[^|]*\|)\s*\d+\s*(\|)`, regexp.QuoteMeta(name))
		re, err := regexp.Compile(pattern)
		if err != nil {
			fmt.Fprintf(os.Stderr, "Regex error for %s: %v\n", name, err)
			continue
		}
		replacement := fmt.Sprintf("$1 %d $2", dl)
		newContent := re.ReplaceAllString(content, replacement)
		if newContent != content {
			content = newContent
			fmt.Printf("  Updated: %s -> %d\n", name, dl)
		}
	}

	err = os.WriteFile("README.md", []byte(content), 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error writing README.md: %v\n", err)
		os.Exit(1)
	}
	fmt.Printf("Done: %d skills, %d errors.\n", len(stats), errors)
}
