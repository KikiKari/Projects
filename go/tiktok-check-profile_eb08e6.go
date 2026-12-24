// abstraction-provenance: {"artifact_sha256": "80d5f492f9ffe7e9f4ac726b0a462cd99f08b0c3736fc2a53fbcb76852cff014", "source_sha256": "eb08e6ac444b7c9611c2c56d0b5b99c5f3d6c627dce5fb23dd375d732ee39a65", "target_language": "go"}
// tiktok-check-profile.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"math/rand"
	"net/url"
	"os"
	"regexp"
	"strings"
	"syscall"
	"time"

	"github.com/playwright-community/playwright-go"
)

type indicators struct {
	LiveIcon      bool `json:"liveIcon"`
	LiveBadge     bool `json:"liveBadge"`
	LiveBorder    bool `json:"liveBorder"`
	LiveLink      bool `json:"liveLink"`
	LiveIndicator bool `json:"liveIndicator"`
}

type liveDetection struct {
	IsLive         bool
	DetectionMethod string
	Indicators     indicators
}

type directResult struct {
	Status string
	Reason string
}

func timestamp() string {
	return time.Now().UTC().Format("2006-01-02T15:04:05.000Z")
}

func normalizeUsername(input string) (string, error) {
	username := strings.TrimSpace(input)
	username = strings.TrimPrefix(username, "@")
	if username == "" {
		return "", errors.New("username is required")
	}
	if !regexp.MustCompile(`^[A-Za-z0-9._]+$`).MatchString(username) {
		return "", errors.New("username must contain only letters, numbers, dots, and underscores")
	}
	return username, nil
}

func enforceLoadLimit(_ string) {
	// Die ursprüngliche Implementierung erhält den Methoden-Namen, gibt aber
	// keinen Wert zurück und beeinflusst den weiteren Ablauf nicht direkt.
}

func humanDelay(min, max int) int {
	if max <= min {
		return min
	}
	return min + rand.Intn(max-min+1)
}

func wait(page playwright.Page, min, max int) {
	_ = page.WaitForTimeout(float64(humanDelay(min, max)))
}

func liveHrefSelectors(username string) string {
	escaped := strings.ReplaceAll(username, `\`, `\\`)
	escaped = strings.ReplaceAll(escaped, `"`, `\"`)
	path := "/@" + escaped + "/live"
	return fmt.Sprintf(`a[href="%s"], a[href="https://www.tiktok.com%s"]`, path, path)
}

func closeDSGVOBanner(page playwright.Page) bool {
	selectors := []string{
		`button:has-text("Verstanden")`,
		`[data-e2e="cookie-banner-accept"]`,
		`button:has-text("Accept")`,
		`button:has-text("Akzeptieren")`,
		`button:has-text("Alle akzeptieren")`,
		`button:has-text("Allow all")`,
		`button:has-text("Accept all")`,
		`button.TUXButton:has-text("Accept")`,
		`[data-testid="cookie-policy-banner-accept"]`,
	}

	for _, selector := range selectors {
		button, err := page.QuerySelector(selector)
		if err != nil || button == nil {
			continue
		}
		if err := button.Click(); err == nil {
			wait(page, 1000, 2000)
			return true
		}
	}
	return false
}

func waitForPageReady(page playwright.Page) bool {
	wait(page, 2000, 3000)

	pageReady := false
	err := page.WaitForSelector(`text="Erneute Veröffentlichungen"`, playwright.PageWaitForSelectorOptions{
		State:   playwright.WaitForSelectorStateVisible,
		Timeout: playwright.Float(25000),
	})
	if err == nil {
		pageReady = true
	} else if page.WaitForSelector(`text="Reposts"`, playwright.PageWaitForSelectorOptions{
		State:   playwright.WaitForSelectorStateVisible,
		Timeout: playwright.Float(5000),
	}) == nil {
		pageReady = true
	} else {
		_ = page.WaitForLoadState(playwright.PageWaitForLoadStateOptions{
			State:   playwright.LoadStateNetworkidle,
			Timeout: playwright.Float(10000),
		})
	}

	wait(page, 2000, 3000)
	return pageReady
}

func isRed(value string) bool {
	if value == "" || value == "none" {
		return false
	}
	lower := strings.ToLower(value)
	for _, token := range []string{
		"255", "red", "rgb(254", "fe2c55", "#fe2c", "rgb(255, 0", "rgb(255, 44",
	} {
		if strings.Contains(lower, token) {
			return true
		}
	}
	return false
}

func detectLiveStatus(page playwright.Page, username string) liveDetection {
	result := liveDetection{DetectionMethod: "none"}
	selector := liveHrefSelectors(username)

	liveLink := page.Locator(selector).First()
	icon := liveLink.Locator(`[data-e2e="live-icon"], [class*="LiveBadge"], [class*="live-indicator"]`).First()
	if visible, err := icon.IsVisible(); err == nil && visible {
		result.Indicators.LiveIcon = true
		result.DetectionMethod = "live-icon"
		result.IsLive = true
		return result
	}

	badge := liveLink.Locator(`text=/^LIVE$/i`).First()
	if visible, err := badge.IsVisible(); err == nil && visible {
		result.Indicators.LiveBadge = true
		result.DetectionMethod = "live-badge"
		result.IsLive = true
		return result
	}

	profileSelectors := []string{
		`[data-e2e="user-page"] img[data-e2e="avatar"]`,
		`[data-e2e="user-page"] div[data-e2e="profile-avatar"] img`,
		`main header img[data-e2e="avatar"]`,
		`main header [class*="avatar"] img`,
	}
	for _, selector := range profileSelectors {
		image, err := page.QuerySelector(selector)
		if err != nil || image == nil {
			continue
		}
		value, err := image.Evaluate(`el => {
			const computed = window.getComputedStyle(el);
			const parent = el.parentElement;
			const parentComputed = parent ? window.getComputedStyle(parent) : null;
			const grandParent = parent ? parent.parentElement : null;
			const grandParentComputed = grandParent ? window.getComputedStyle(grandParent) : null;
			return {
				borderColor: computed.borderColor,
				outlineColor: computed.outlineColor,
				boxShadow: computed.boxShadow,
				parentBorderColor: parentComputed ? parentComputed.borderColor : null,
				parentBoxShadow: parentComputed ? parentComputed.boxShadow : null,
				grandParentBorderColor: grandParentComputed ? grandParentComputed.borderColor : null,
				grandParentBoxShadow: grandParentComputed ? grandParentComputed.boxShadow : null
			};
		}`)
		if err != nil {
			continue
		}
		styles, ok := value.(map[string]interface{})
		if !ok {
			continue
		}
		colorKeys := []string{"borderColor", "outlineColor", "parentBorderColor", "grandParentBorderColor"}
		shadowKeys := []string{"boxShadow", "parentBoxShadow", "grandParentBoxShadow"}
		found := false
		for _, key := range colorKeys {
			if color, ok := styles[key].(string); ok && isRed(color) {
				found = true
				break
			}
		}
		if !found {
			for _, key := range shadowKeys {
				if shadow, ok := styles[key].(string); ok && isRed(shadow) {
					found = true
					break
				}
			}
		}
		if found {
			result.Indicators.LiveBorder = true
			result.DetectionMethod = "live-border"
			result.IsLive = true
			return result
		}
	}

	indicator := liveLink.Locator(`[class*="live-indicator"], div[class*="LiveBadge"]`).First()
	if visible, err := indicator.IsVisible(); err == nil && visible {
		result.Indicators.LiveIndicator = true
		result.DetectionMethod = "live-indicator"
		result.IsLive = true
		return result
	}

	if visible, err := liveLink.IsVisible(); err == nil && visible {
		result.Indicators.LiveLink = true
		result.DetectionMethod = "live-link"
		result.IsLive = true
	}
	return result
}

func isSuccessfulStreamResponse(status int, rawURL string) bool {
	parsed, err := url.Parse(rawURL)
	if err != nil || status < 200 || status >= 300 {
		return false
	}
	host := strings.ToLower(parsed.Hostname())
	path := strings.ToLower(parsed.Path)
	if !strings.HasSuffix(path, ".flv") {
		return false
	}
	return strings.Contains(host, "tiktok") || strings.Contains(host, "tiktokcdn") ||
		strings.Contains(host, "byteoversea") || strings.Contains(host, "ibytedtos")
}

func classifyDirectLiveState(username, currentPath, title, bodyText string, successfulStreamResponse bool) directResult {
	if successfulStreamResponse {
		return directResult{Status: "live"}
	}

	lowerBody := strings.ToLower(bodyText)
	lowerTitle := strings.ToLower(title)
	lowerPath := strings.ToLower(currentPath)

	restrictedMarkers := []string{
		"age-restricted", "age restricted", "age-restriction", "age restriction",
		"content is not available", "content isn't available", "log in to view",
		"log in to watch", "this content is unavailable", "restricted mode",
	}
	for _, marker := range restrictedMarkers {
		if strings.Contains(lowerBody, marker) || strings.Contains(lowerTitle, marker) {
			return directResult{Status: "restricted", Reason: marker}
		}
	}

	overloadedMarkers := []string{
		"too many requests", "temporarily unavailable", "server is busy",
		"verify you are human", "unusual traffic", "captcha",
	}
	for _, marker := range overloadedMarkers {
		if strings.Contains(lowerBody, marker) || strings.Contains(lowerTitle, marker) {
			return directResult{Status: "overloaded", Reason: marker}
		}
	}

	if strings.Contains(lowerPath, "/404") || strings.Contains(lowerPath, "/error") {
		return directResult{Status: "offline"}
	}
	if strings.Contains(lowerBody, "live has ended") ||
		strings.Contains(lowerBody, "this live has ended") ||
		strings.Contains(lowerBody, "currently not available") ||
		strings.Contains(lowerBody, "isn't live") ||
		strings.Contains(lowerBody, "is not live") {
		return directResult{Status: "offline"}
	}

	expectedPath := strings.ToLower("/@" + username + "/live")
	if lowerPath != expectedPath && !strings.HasPrefix(lowerPath, expectedPath+"/") {
		return directResult{Status: "offline"}
	}
	return directResult{Status: "offline"}
}

func inspectDirectLiveState(page playwright.Page, username string) directResult {
	successfulStreamResponse := false
	responseHandler := func(response playwright.Response) {
		if isSuccessfulStreamResponse(response.Status(), response.URL()) {
			successfulStreamResponse = true
		}
	}
	page.On("response", responseHandler)
	defer page.RemoveListener("response", responseHandler)

	_, err := page.Goto("https://www.tiktok.com/@"+username+"/live", playwright.PageGotoOptions{
		WaitUntil: playwright.WaitUntilStateDomcontentloaded,
		Timeout:   playwright.Float(30000),
	})
	if err != nil {
		return directResult{Status: "technical_error", Reason: err.Error()}
	}
	wait(page, 8000, 10000)

	currentURL, err := url.Parse(page.URL())
	if err != nil {
		return directResult{Status: "technical_error", Reason: err.Error()}
	}
	bodyText, _ := page.Locator("body").InnerText()
	title, _ := page.Title()
	return classifyDirectLiveState(username, currentURL.Path, title, bodyText, successfulStreamResponse)
}

func printJSON(writer *os.File, value interface{}) {
	encoder := json.NewEncoder(writer)
	encoder.SetIndent("", "  ")
	_ = encoder.Encode(value)
}

func checkLiveStatus(username string) int {
	executablePath := ""
	pw, err := playwright.Run()
	if err == nil {
		executablePath = pw.Chromium.ExecutablePath()
	}
	if err != nil || executablePath == "" {
		message := "Playwright Chromium unavailable"
		if err != nil {
			message += ": " + err.Error()
		}
		printJSON(os.Stderr, map[string]interface{}{
			"error":     true,
			"status":    "dependency_missing",
			"method":    "playwright_enhanced",
			"message":   message,
			"timestamp": timestamp(),
		})
		if pw != nil {
			_ = pw.Stop()
		}
		return 2
	}
	if err := syscall.Access(executablePath, 1); err != nil {
		printJSON(os.Stderr, map[string]interface{}{
			"error":     true,
			"status":    "dependency_missing",
			"method":    "playwright_enhanced",
			"message":   "Playwright Chromium unavailable: " + err.Error(),
			"timestamp": timestamp(),
		})
		_ = pw.Stop()
		return 2
	}
	defer pw.Stop()

	browser, err := pw.Chromium.Launch(playwright.BrowserTypeLaunchOptions{Headless: playwright.Bool(true)})
	if err != nil {
		printJSON(os.Stderr, map[string]interface{}{
			"username":            username,
			"isLive":              false,
			"status":              "technical_error",
			"detectionMethod":     "error",
			"isAgeRestricted":     false,
			"ageRestrictionReason": nil,
			"indicators":          map[string]interface{}{},
			"error":               err.Error(),
			"timestamp":           timestamp(),
			"version":             2,
		})
		return 2
	}
	defer browser.Close()

	context, err := browser.NewContext(playwright.BrowserNewContextOptions{
		UserAgent: playwright.String("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"),
		Viewport:  &playwright.Size{Width: 1920, Height: 1080},
	})
	if err != nil {
		return reportTechnicalError(username, err)
	}
	page, err := context.NewPage()
	if err != nil {
		return reportTechnicalError(username, err)
	}

	_, err = page.Goto("https://www.tiktok.com/@"+username, playwright.PageGotoOptions{
		WaitUntil: playwright.WaitUntilStateDomcontentloaded,
		Timeout:   playwright.Float(30000),
	})
	if err != nil {
		return reportTechnicalError(username, err)
	}

	bannerClosed := closeDSGVOBanner(page)
	pageReady := waitForPageReady(page)

	if os.Getenv("DEBUG") == "1" {
		path := "/tmp/tiktok-" + username + "-v2.png"
		_, _ = page.Screenshot(playwright.PageScreenshotOptions{
			Path:     playwright.String(path),
			FullPage: playwright.Bool(true),
		})
	}

	liveResult := detectLiveStatus(page, username)
	direct := inspectDirectLiveState(page, username)

	finalStatus := direct.Status
	if direct.Status == "restricted" {
		finalStatus = "restricted"
	} else if liveResult.IsLive || direct.Status == "live" {
		finalStatus = "live"
	}

	detectionMethod := liveResult.DetectionMethod
	if direct.Status == "restricted" {
		detectionMethod = "account-live-restricted"
	}
	var ageRestrictionReason interface{}
	if finalStatus == "restricted" {
		ageRestrictionReason = direct.Reason
	}

	printJSON(os.Stdout, map[string]interface{}{
		"username":            username,
		"status":              finalStatus,
		"isLive":              finalStatus == "live" || finalStatus == "restricted",
		"detectionMethod":     detectionMethod,
		"isAgeRestricted":     finalStatus == "restricted",
		"ageRestrictionReason": ageRestrictionReason,
		"indicators":          liveResult.Indicators,
		"bannerClosed":        bannerClosed,
		"pageFullyLoaded":     pageReady,
		"timestamp":           timestamp(),
		"version":             "2.1",
	})

	switch finalStatus {
	case "live":
		return 0
	case "offline", "restricted":
		return 1
	default:
		return 2
	}
}

func reportTechnicalError(username string, err error) int {
	printJSON(os.Stderr, map[string]interface{}{
		"username":            username,
		"isLive":              false,
		"status":              "technical_error",
		"detectionMethod":     "error",
		"isAgeRestricted":     false,
		"ageRestrictionReason": nil,
		"indicators":          map[string]interface{}{},
		"error":               err.Error(),
		"timestamp":           timestamp(),
		"version":             2,
	})
	return 2
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "Usage: node tiktok-check-profile.js <username>")
		fmt.Fprintln(os.Stderr, "username is required")
		os.Exit(64)
	}

	username, err := normalizeUsername(os.Args[1])
	if err != nil {
		fmt.Fprintln(os.Stderr, "Usage: node tiktok-check-profile.js <username>")
		fmt.Fprintln(os.Stderr, err.Error())
		os.Exit(64)
	}
	enforceLoadLimit("playwright_enhanced")
	os.Exit(checkLiveStatus(username))
}
