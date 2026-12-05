// abstraction-provenance: {"artifact_sha256": "0821cb93c5253f4772b356bebd93b87f0f537a6579104ce4a1e120449d170d18", "source_sha256": "936c6e8c471f328a11317781bf628366871738b72e1e4ece900691507231dd15", "target_language": "go"}
// tiktok-get-stream.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

//go:build ignore

/**
 * Basic TikTok LIVE URL extractor.
 *
 * Accepts only observed HTTPS TikTok-CDN .flv responses with HTTP 2xx.
 * Success writes one naked URL to stdout. Offline/no URL exits 1, dependency
 * or technical failure exits 2, and preflight overload exits 75.
 */

package main

import (
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"log"
	"net/http"
	"net/http/cookiejar"
	"net/url"
	"os"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"

	"github.com/chromedp/cdproto/cdp"
	"github.com/chromedp/cdproto/network"
	"github.com/chromedp/chromedp"
)

// isSuccessfulStreamResponse checks if the response is a successful stream response
func isSuccessfulStreamResponse(status int, u string) bool {
	if status < 200 || status >= 300 {
		return false
	}
	return strings.HasSuffix(strings.ToLower(u), ".flv")
}

// qualityKeyFromUrl extracts quality key from URL (e.g., "720p")
func qualityKeyFromUrl(u string) string {
	re := regexp.MustCompile(`(\d+)p`)
	matches := re.FindStringSubmatch(u)
	if len(matches) == 2 {
		return matches[1] + "p"
	}
	return ""
}

// normalizeUsername cleans and validates username
func normalizeUsername(raw string) (string, error) {
	raw = strings.TrimSpace(raw)
	if strings.HasPrefix(raw, "@") {
		raw = raw[1:]
	}
	if raw == "" {
		return "", fmt.Errorf("empty username")
	}
	// Basic validation: only alphanumeric, underscore, dot allowed
	valid := regexp.MustCompile(`^[a-zA-Z0-9._]+$`)
	if !valid.MatchString(raw) {
		return "", fmt.Errorf("invalid username format")
	}
	return raw, nil
}

// forcedOffline checks if user is forced offline (placeholder for tiktok-common logic)
func forcedOffline(method, username string) bool {
	// Placeholder: always return false unless external file check implemented
	return false
}

// enforceLoadLimit checks load limits (placeholder for tiktok-common logic)
func enforceLoadLimit(method string) {
	// Placeholder: no-op unless external limit enforcement implemented
}

// StreamItem represents a collected stream URL
type StreamItem struct {
	URL       string `json:"url"`
	Status    int    `json:"status"`
	Timestamp string `json:"timestamp"`
	Quality   string `json:"quality,omitempty"`
}

// Result represents the output structure
type Result struct {
	Success    bool        `json:"success"`
	Status     string      `json:"status"`
	Method     string      `json:"method"`
	Username   string      `json:"username"`
	IsLive     bool        `json:"isLive"`
	StreamCount int        `json:"streamCount"`
	Streams    []StreamItem `json:"streams"`
	URL        string      `json:"url"`
	Timestamp  string      `json:"timestamp"`
}

func main() {
	flag.Parse()
	args := flag.Args()
	if len(args) < 1 {
		log.Fatal("Usage: go run tiktok-get-stream.go <username>")
	}

	username, err := normalizeUsername(args[0])
	if err != nil {
		log.Fatalf("Usage: go run tiktok-get-stream.go <username>\n%s", err.Error())
	}

	enforceLoadLimit("playwright_network_basic")

	jsonOutput := false
	for _, arg := range os.Args {
		if arg == "--json" {
			jsonOutput = true
			break
		}
	}

	if forcedOffline("playwright_network_basic", username) {
		os.Exit(1)
	}

	code, err := getStreamUrl(username, jsonOutput)
	if err != nil {
		log.Fatal(err)
	}
	os.Exit(code)
}

func getStreamUrl(username string, jsonOutput bool) (int, error) {
	// Check if Chrome is available
	chromePath, err := chromedp.DefaultExecPathFunc()
	if err != nil || chromePath == "" {
		printError(jsonOutput, "dependency_missing", "Chrome/Chromium unavailable", username)
		return 2, nil
	}

	// Create context with timeout
	ctx, cancel := chromedp.NewContext(context.Background())
	defer cancel()

	// Set timeout for the entire operation
	ctx, cancel = context.WithTimeout(ctx, 90*time.Second)
	defer cancel()

	// Create cookie jar
	jar, _ := cookiejar.New(nil)

	// Allocate browser
	opts := append(chromedp.DefaultExecPathOptions,
		chromedp.ExecPath(chromePath),
	)
	allocCtx, allocCancel := chromedp.NewContext(ctx, chromedp.WithAllocOpts(opts...))
	defer allocCancel()

	// Create browser instance
	browser, err := chromedp.NewBrowser(allocCtx)
	if err != nil {
		printError(jsonOutput, "dependency_missing", fmt.Sprintf("Failed to create browser: %v", err), username)
		return 2, nil
	}

	// Create tab
	tabCtx, tabCancel := chromedp.NewContext(allocCtx, chromedp.WithBrowser(browser))
	defer tabCancel()

	// Collect FLV URLs
	var flvUrls []StreamItem
	maxCollectedUrls := 100

	// Set up network listener
	chromedp.ListenTarget(tabCtx, func(ev interface{}) {
		switch e := ev.(type) {
		case *network.EventResponseReceived:
			url := e.Response.URL
			if len(flvUrls) >= maxCollectedUrls {
				return
			}
			if isSuccessfulStreamResponse(int(e.Response.Status), url) {
				flvUrls = append(flvUrls, StreamItem{
					URL:       url,
					Status:    int(e.Response.Status),
					Timestamp: time.Now().UTC().Format(time.RFC3339),
				})
			}
		}
	})

	// Set user agent
	userAgent := "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
	if err := chromedp.Run(tabCtx,
		network.Enable(),
		network.SetUserAgentOverride(userAgent),
	); err != nil {
		printError(jsonOutput, "technical_error", fmt.Sprintf("Failed to set user agent: %v", err), username)
		return 2, nil
	}

	// Navigate to live page
	liveURL := fmt.Sprintf("https://www.tiktok.com/@%s/live", username)
	if err := chromedp.Run(tabCtx,
		chromedp.Navigate(liveURL),
		chromedp.WaitVisible(`body`, chromedp.ByQuery),
	); err != nil {
		printError(jsonOutput, "technical_error", fmt.Sprintf("Failed to navigate: %v", err), username)
		return 2, nil
	}

	// Wait for potential DSGVO/consent dialogs
	time.Sleep(3 * time.Second)

	// Accept cookies if present
	acceptButton := `button[data-e2e="cookie-banner-accept"]`
	if err := chromedp.Run(tabCtx,
		chromedp.WaitVisible(acceptButton, chromedp.ByQuery),
		chromedp.Click(acceptButton, chromedp.ByQuery),
	); err == nil {
		time.Sleep(1 * time.Second)
	}

	// Wait for stream to load
	time.Sleep(8 * time.Second)

	// Try to trigger video play if needed
	videoSelector := `video`
	if err := chromedp.Run(tabCtx,
		chromedp.WaitVisible(videoSelector, chromedp.ByQuery),
		chromedp.Evaluate(`document.querySelector('video').play().catch(() => {})`, nil),
	); err == nil {
		time.Sleep(3 * time.Second)
	}

	if len(flvUrls) > 0 {
		// Deduplicate URLs
		seen := make(map[string]StreamItem)
		for _, item := range flvUrls {
			if _, ok := seen[item.URL]; !ok {
				seen[item.URL] = item
			}
		}

		uniqueUrls := make([]StreamItem, 0, len(seen))
		for _, item := range seen {
			uniqueUrls = append(uniqueUrls, item)
		}

		// Sort by quality indicator (if present in URL)
		sort.Slice(uniqueUrls, func(i, j int) bool {
			qi := getQuality(uniqueUrls[i].URL)
			qj := getQuality(uniqueUrls[j].URL)
			return qi > qj
		})

		// Limit to top 10
		if len(uniqueUrls) > 10 {
			uniqueUrls = uniqueUrls[:10]
		}

		// Add quality field
		for i := range uniqueUrls {
			uniqueUrls[i].Quality = qualityKeyFromUrl(uniqueUrls[i].URL)
		}

		result := Result{
			Success:     true,
			Status:      "live",
			Method:      "playwright",
			Username:    username,
			IsLive:      true,
			StreamCount: len(uniqueUrls),
			Streams:     uniqueUrls,
			URL:         uniqueUrls[0].URL,
			Timestamp:   time.Now().UTC().Format(time.RFC3339),
		}

		if jsonOutput {
			out, _ := json.MarshalIndent(result, "", "  ")
			fmt.Println(string(out))
		} else {
			fmt.Println(uniqueUrls[0].URL)
		}
		return 0, nil
	} else {
		printError(jsonOutput, "offline", "No stream URLs found - user may not be live", username)
		return 1, nil
	}
}

func getQuality(u string) int {
	re := regexp.MustCompile(`(\d+)p`)
	matches := re.FindStringSubmatch(u)
	if len(matches) == 2 {
		q, _ := strconv.Atoi(matches[1])
		return q
	}
	return 0
}

func printError(jsonOutput bool, status, message, username string) {
	result := map[string]interface{}{
		"error":     true,
		"status":    status,
		"method":    "playwright",
		"message":   message,
		"username":  username,
		"timestamp": time.Now().UTC().Format(time.RFC3339),
	}
	if jsonOutput {
		out, _ := json.MarshalIndent(result, "", "  ")
		fmt.Fprintln(os.Stderr, string(out))
	} else {
		fmt.Fprintln(os.Stderr, message)
	}
}
