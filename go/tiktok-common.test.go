// abstraction-provenance: {"artifact_sha256": "099e8714162acee5d9edfb4fdf467ad6732120ce996a71a2dbbb4145b6b1c409", "source_sha256": "a53191c31c8f3e0c2cf2f32b08da78e3ddf05a87beb8d40862645641631e7855", "target_language": "go"}
// tiktok-common.test.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-common.test.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"net/url"
	"reflect"
	"regexp"
	"strconv"
	"strings"
)

type extractorResult struct {
	status string
	url    *string
}

type directLiveState struct {
	username                 string
	currentPath              string
	title                    string
	bodyText                 string
	successfulStreamResponse bool
}

func fail(format string, args ...any) {
	panic(fmt.Sprintf(format, args...))
}

func assertEqual(got, want any, message string) {
	if !reflect.DeepEqual(got, want) {
		fail("%s: got %#v, want %#v", message, got, want)
	}
}

func normalizeUsername(username string) string {
	username = strings.TrimSpace(username)
	username = strings.TrimPrefix(username, "@")
	if username == "" || strings.ContainsAny(username, ";@/\\?#") {
		panic("invalid username")
	}
	for _, r := range username {
		if !(r >= 'a' && r <= 'z') &&
			!(r >= 'A' && r <= 'Z') &&
			!(r >= '0' && r <= '9') &&
			r != '_' &&
			r != '.' {
			panic("invalid username")
		}
	}
	return username
}

func liveHrefSelectors(username string) []string {
	username = normalizeUsername(username)
	path := "/@" + username + "/live"
	return []string{
		`a[href="` + path + `"]`,
		`a[href^="` + path + `?"]`,
	}
}

func loadState(env map[string]string) struct{ overloaded bool } {
	parse := func(key string) float64 {
		value, err := strconv.ParseFloat(strings.TrimSpace(env[key]), 64)
		if err != nil {
			return 0
		}
		return value
	}
	return struct{ overloaded bool }{
		overloaded: parse("TIKTOK_MAX_LOAD_PER_CPU") > 0 &&
			parse("TIKTOK_TEST_LOAD_PER_CPU") > parse("TIKTOK_MAX_LOAD_PER_CPU"),
	}
}

func isAllowedStreamURL(rawURL string) bool {
	parsed, err := url.Parse(rawURL)
	if err != nil || parsed.Scheme != "https" || parsed.Hostname() == "" {
		return false
	}
	host := strings.ToLower(parsed.Hostname())
	return strings.HasSuffix(host, ".tiktokcdn-eu.com") ||
		strings.HasSuffix(host, ".tiktokcdn.com")
}

func isSuccessfulStreamResponse(statusCode int, streamURL string) bool {
	return (statusCode == 200 || statusCode == 206) && isAllowedStreamURL(streamURL)
}

func normalizeExtractorResult(raw map[string]any, _ string, _ string) extractorResult {
	status, _ := raw["status"].(string)
	success, hasBoolSuccess := raw["success"].(bool)
	streamURL, hasURL := raw["url"].(string)

	if !hasBoolSuccess {
		return extractorResult{status: "technical_error"}
	}
	if !success && status == "offline" {
		return extractorResult{status: "offline"}
	}
	if success && status == "live" && hasURL && isAllowedStreamURL(streamURL) {
		return extractorResult{status: "live", url: &streamURL}
	}
	return extractorResult{status: "technical_error"}
}

func classifyFinalFailure(results []map[string]any) string {
	for _, result := range results {
		if result["status"] == "offline" {
			return "offline"
		}
	}
	for _, result := range results {
		if status, ok := result["status"].(string); ok && status != "" {
			return status
		}
	}
	return "technical_error"
}

func exitCodeForResult(result map[string]any) int {
	if success, ok := result["success"].(bool); ok && success {
		return 0
	}
	switch result["status"] {
	case "technical_error":
		return 2
	default:
		return 1
	}
}

func classifyDirectLiveState(state directLiveState) extractorResult {
	body := strings.ToLower(state.bodyText)
	if strings.Contains(body, "unangenehm") ||
		strings.Contains(body, "uncomfortable") ||
		strings.Contains(body, "sensitive content") {
		return extractorResult{status: "restricted"}
	}
	if strings.Contains(body, "live has ended") ||
		strings.Contains(body, "this live has ended") {
		return extractorResult{status: "offline"}
	}
	if state.successfulStreamResponse {
		return extractorResult{status: "live"}
	}
	return extractorResult{status: "offline"}
}

var hrefPattern = regexp.MustCompile(`(?i)\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))`)

func hasMatchingLiveLink(html, username string) bool {
	path := "/@" + normalizeUsername(username) + "/live"
	for _, match := range hrefPattern.FindAllStringSubmatch(html, -1) {
		href := match[1]
		if href == "" {
			href = match[2]
		}
		if href == "" {
			href = match[3]
		}
		if href == path || strings.HasPrefix(href, path+"?") {
			return true
		}
	}
	return false
}

func mustPanic(fn func()) {
	defer func() {
		if recover() == nil {
			fail("expected function to panic")
		}
	}()
	fn()
}

func main() {
	assertEqual(normalizeUsername("@example_creator"), "example_creator", "normalize @username")
	assertEqual(normalizeUsername(" example_creator "), "example_creator", "trim username")
	mustPanic(func() { normalizeUsername("example_creator;id") })

	assertEqual(liveHrefSelectors("example_creator"), []string{
		`a[href="/@example_creator/live"]`,
		`a[href^="/@example_creator/live?"]`,
	}, "live href selectors")

	assertEqual(loadState(map[string]string{
		"TIKTOK_TEST_LOAD_PER_CPU": "2",
		"TIKTOK_MAX_LOAD_PER_CPU":  "1.5",
	}).overloaded, true, "load state")

	allowedURL := "https://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv?sign=x"
	assertEqual(isAllowedStreamURL(allowedURL), true, "allow TikTok stream URL")
	assertEqual(isAllowedStreamURL("https://attacker.example/path/tiktokcdn/video.flv"), false, "reject attacker URL")
	assertEqual(isAllowedStreamURL("http://pull-flv-f77-tt04.tiktokcdn-eu.com/game/live.flv"), false, "reject HTTP URL")

	assertEqual(isSuccessfulStreamResponse(200, allowedURL), true, "successful 200 response")
	assertEqual(isSuccessfulStreamResponse(206, allowedURL), true, "successful 206 response")
	assertEqual(isSuccessfulStreamResponse(404, allowedURL), false, "unsuccessful response")

	assertEqual(normalizeExtractorResult(
		map[string]any{"success": "false", "status": "offline"},
		"streamlink", "example_creator",
	).status, "technical_error", "reject non-boolean success")
	assertEqual(normalizeExtractorResult(
		map[string]any{"success": true, "status": "live"},
		"streamlink", "example_creator",
	).status, "technical_error", "reject live result without URL")

	offlineResult := normalizeExtractorResult(
		map[string]any{"success": false, "status": "offline", "url": allowedURL},
		"streamlink", "example_creator",
	)
	assertEqual(offlineResult.status, "offline", "normalize offline result")
	assertEqual(offlineResult.url, (*string)(nil), "omit offline URL")

	assertEqual(normalizeExtractorResult(
		map[string]any{"success": true, "status": "live", "url": allowedURL},
		"streamlink", "example_creator",
	).status, "live", "normalize live result")

	assertEqual(classifyFinalFailure([]map[string]any{
		{"status": "offline"},
		{"status": "dependency_missing"},
	}), "offline", "classify final failure")

	assertEqual(exitCodeForResult(map[string]any{"success": false, "status": "restricted"}), 1, "restricted exit code")
	assertEqual(exitCodeForResult(map[string]any{"success": false, "status": "technical_error"}), 2, "technical error exit code")

	assertEqual(classifyDirectLiveState(directLiveState{
		username:                 "example_creator",
		currentPath:              "/@example_creator/live",
		title:                    "Example (@example_creator) is LIVE - TikTok LIVE",
		bodyText:                 "Dieses LIVE enthält Themen, die unangenehm sein könnten.",
		successfulStreamResponse: false,
	}).status, "restricted", "classify restricted live")

	assertEqual(classifyDirectLiveState(directLiveState{
		username:                 "example_creator",
		currentPath:              "/@example_creator/live",
		title:                    "Example (@example_creator) is LIVE - TikTok LIVE",
		bodyText:                 "LIVE has ended",
		successfulStreamResponse: false,
	}).status, "offline", "classify ended live")

	assertEqual(classifyDirectLiveState(directLiveState{
		username:                 "example_creator",
		currentPath:              "/@example_creator/live",
		title:                    "Example (@example_creator) is LIVE - TikTok LIVE",
		bodyText:                 "Suggested LIVE creators",
		successfulStreamResponse: true,
	}).status, "live", "classify active live")

	html := `
		<aside><a href="/@other_creator/live"><span>LIVE</span></a></aside>
		<main><header><h1>example_creator</h1></header></main>
	`
	assertEqual(hasMatchingLiveLink(html, "example_creator"), false, "sidebar LIVE for another account must not match")
}
