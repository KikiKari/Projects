// abstraction-provenance: {"artifact_sha256": "be8fec2422574d14c02c8c7a4f66d537d85d6eff5686e2cbca1c8fe2222e1097", "source_sha256": "1c74aa0ec785639584af8f4d4e128e120c85d9712a7fca7650c80bfc0c1fe946", "target_language": "go"}
// tiktok-get-stream.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-get-stream.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"math"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"strconv"
	"strings"
	"time"
)

type stream struct {
	URL       string `json:"url"`
	Type      string `json:"type"`
	Timestamp string `json:"timestamp"`
}

type workerResult struct {
	Streams []stream `json:"streams"`
	Error   bool     `json:"error,omitempty"`
	Message string   `json:"message,omitempty"`
}

type statusResult struct {
	IsLive bool `json:"isLive"`
}

type statusFailure struct {
	Username  string `json:"username"`
	IsLive    bool   `json:"isLive"`
	Error     string `json:"error"`
	Timestamp string `json:"timestamp"`
}

type streamSuccess struct {
	Username    string   `json:"username"`
	IsLive      bool     `json:"isLive"`
	StreamCount int      `json:"streamCount"`
	Streams     []stream `json:"streams"`
	VLCCommand  string   `json:"vlcCommand"`
	Timestamp   string   `json:"timestamp"`
}

type errorResult struct {
	Error     bool   `json:"error"`
	Message   string `json:"message"`
	Timestamp string `json:"timestamp"`
}

const browserWorker = `
(async () => {
  let browser;
  try {
    const { chromium } = require('playwright');
    browser = await chromium.launch({ headless: true });
    const context = await browser.newContext({
      userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
    });
    const page = await context.newPage();
    const flvUrls = [];

    // Monitor network traffic for FLV streams.
    page.on('request', request => {
      const url = request.url();
      if (url.includes('.flv') || url.includes('pull-flv')) {
        flvUrls.push({
          url: url,
          type: request.resourceType(),
          timestamp: new Date().toISOString()
        });
      }
    });

    // Navigate to the live page.
    await page.goto('https://www.tiktok.com/@' + process.argv[1] + '/live', {
      waitUntil: 'load',
      timeout: 60000
    });

    // Wait for potential DSGVO/consent dialogs.
    await page.waitForTimeout(3000);

    // Accept cookies if present.
    const acceptButton = await page.$('button[data-e2e="cookie-banner-accept"]');
    if (acceptButton) {
      await acceptButton.click();
      await page.waitForTimeout(1000);
    }

    // Wait for the stream and additional network requests to load.
    await page.waitForTimeout(8000);
    await page.waitForTimeout(10000);

    // Try to trigger video playback if needed.
    const video = await page.$('video');
    if (video) {
      await video.evaluate(v => v.play()).catch(() => {});
      await page.waitForTimeout(3000);
    }

    await browser.close();
    process.stdout.write(JSON.stringify({ streams: flvUrls }));
  } catch (error) {
    if (browser) await browser.close();
    process.stdout.write(JSON.stringify({
      error: true,
      message: error && error.message ? error.message : String(error)
    }));
  }
})().catch(error => {
  process.stdout.write(JSON.stringify({
    error: true,
    message: error && error.message ? error.message : String(error)
  }));
});
`

var qualityPattern = regexp.MustCompile(`(\d+)p`)

func timestamp() string {
	return time.Now().UTC().Format("2006-01-02T15:04:05.000Z")
}

func printJSON(value any, writer io.Writer, indent bool) {
	encoder := json.NewEncoder(writer)
	if indent {
		encoder.SetIndent("", "  ")
	}
	_ = encoder.Encode(value)
}

func nodePath() string {
	if path, err := exec.LookPath("node"); err == nil {
		return path
	}
	return "node"
}

func checkerPath() string {
	executable, err := os.Executable()
	if err == nil {
		return filepath.Join(filepath.Dir(executable), "tiktok-check-profile.js")
	}
	return filepath.Join(".", "tiktok-check-profile.js")
}

func verifyLiveStatus(node, username string) bool {
	ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
	defer cancel()

	cmd := exec.CommandContext(ctx, node, checkerPath(), username)
	cmd.Env = os.Environ()

	var stdout, stderr bytes.Buffer
	cmd.Stdout = &stdout
	cmd.Stderr = &stderr
	err := cmd.Run()

	output := stdout.Bytes()
	if err != nil {
		output = stdout.Bytes()
		if len(output) == 0 {
			output = stderr.Bytes()
		}
	}

	var result statusResult
	if json.Unmarshal(output, &result) != nil {
		return false
	}
	return result.IsLive
}

func rejectBusyNode() {
	raw := os.Getenv("TIKTOK_MAX_LOAD_PER_CPU")
	limit, err := strconv.ParseFloat(strings.TrimSpace(raw), 64)
	if err != nil || math.IsNaN(limit) || math.IsInf(limit, 0) || limit <= 0 {
		return
	}

	data, err := os.ReadFile("/proc/loadavg")
	if err != nil {
		return
	}
	fields := strings.Fields(string(data))
	if len(fields) == 0 {
		return
	}
	load, err := strconv.ParseFloat(fields[0], 64)
	if err != nil {
		return
	}

	cpuCount := runtime.NumCPU()
	if cpuCount < 1 {
		cpuCount = 1
	}
	normalizedLoad := load / float64(cpuCount)
	if normalizedLoad > limit {
		fmt.Fprintf(os.Stderr, "NODE_BUSY normalizedLoad=%.2f limit=%s\n", normalizedLoad, strconv.FormatFloat(limit, 'f', 2, 64))
		os.Exit(75)
	}
}

func streamQuality(url string) int {
	suffixRanks := []struct {
		suffix string
		rank   int
	}{
		{"_origin.", 600},
		{"_uhd_60.", 550},
		{"_uhd.", 540},
		{"_hd_60.", 500},
		{"_hd.", 450},
		{"_sd.", 350},
		{"_ld.", 250},
	}
	for _, item := range suffixRanks {
		if strings.Contains(url, item.suffix) {
			return item.rank
		}
	}

	match := qualityPattern.FindStringSubmatch(url)
	if len(match) == 2 {
		rank, err := strconv.Atoi(match[1])
		if err == nil {
			return rank
		}
	}
	return 0
}

func getStreamURLs(node, username string) int {
	if !verifyLiveStatus(node, username) {
		printJSON(statusFailure{
			Username:  username,
			IsLive:    false,
			Error:     "User is not currently live.",
			Timestamp: timestamp(),
		}, os.Stderr, false)
		return 1
	}

	cmd := exec.Command(node, "-e", browserWorker, username)
	cmd.Env = os.Environ()

	var stdout, stderr bytes.Buffer
	cmd.Stdout = &stdout
	cmd.Stderr = &stderr
	runErr := cmd.Run()

	if runErr != nil && stdout.Len() == 0 {
		message := runErr.Error()
		if stderr.Len() > 0 {
			message = strings.TrimSpace(stderr.String())
		}
		printJSON(errorResult{Error: true, Message: message, Timestamp: timestamp()}, os.Stderr, false)
		return 1
	}

	var result workerResult
	if err := json.Unmarshal(stdout.Bytes(), &result); err != nil {
		message := err.Error()
		if runErr != nil {
			message = runErr.Error()
		}
		printJSON(errorResult{Error: true, Message: message, Timestamp: timestamp()}, os.Stderr, false)
		return 1
	}
	if result.Error {
		printJSON(errorResult{Error: true, Message: result.Message, Timestamp: timestamp()}, os.Stderr, false)
		return 1
	}

	// Deduplicate URLs while retaining their first position and latest request data.
	unique := make([]stream, 0, len(result.Streams))
	positions := make(map[string]int, len(result.Streams))
	for _, item := range result.Streams {
		if position, found := positions[item.URL]; found {
			unique[position] = item
		} else {
			positions[item.URL] = len(unique)
			unique = append(unique, item)
		}
	}

	if len(unique) == 0 {
		printJSON(statusFailure{
			Username:  username,
			IsLive:    false,
			Error:     "No stream URLs found - user may not be live",
			Timestamp: timestamp(),
		}, os.Stderr, false)
		return 1
	}

	// Sort by quality indicator, preserving original order for equal quality.
	sortStreams(unique)

	printJSON(streamSuccess{
		Username:    username,
		IsLive:      true,
		StreamCount: len(unique),
		Streams:     unique,
		VLCCommand:  fmt.Sprintf(`vlc "%s"`, unique[0].URL),
		Timestamp:   timestamp(),
	}, os.Stdout, true)
	return 0
}

func sortStreams(streams []stream) {
	for i := 1; i < len(streams); i++ {
		current := streams[i]
		currentQuality := streamQuality(current.URL)
		j := i - 1
		for j >= 0 && streamQuality(streams[j].URL) < currentQuality {
			streams[j+1] = streams[j]
			j--
		}
		streams[j+1] = current
	}
}

func main() {
	if len(os.Args) < 2 || os.Args[1] == "" {
		fmt.Fprintln(os.Stderr, "Usage: node tiktok-get-stream.js <username>")
		os.Exit(1)
	}

	username := strings.TrimLeft(os.Args[1], "@")
	if username == "" {
		fmt.Fprintln(os.Stderr, "Username must not be empty")
		os.Exit(1)
	}

	rejectBusyNode()
	os.Exit(getStreamURLs(nodePath(), username))
}
