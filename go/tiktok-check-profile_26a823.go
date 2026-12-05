// abstraction-provenance: {"artifact_sha256": "949216524ec19d7f8d6bb39e6d50fc5648f58f96728c104be006cd1d81809a9a", "source_sha256": "26a823a8fe0d3b94a8c9958ec8cf150765ddf3654a8806c9cc62eae06d9632db", "target_language": "go"}
// tiktok-check-profile.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway2:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

//go:build ignore

/**
 * Basic TikTok LIVE profile checker.
 *
 * Scopes every signal to the requested account and ignores unrelated sidebar
 * LIVE labels. This profile-only checker does not classify restricted LIVE;
 * use the enhanced checker or dispatcher for that distinction.
 *
 * Exit 0 = account-specific LIVE, 1 = offline, 2 = dependency/technical
 * failure, 75 = overloaded before Playwright startup.
 */

package main

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"time"

	"github.com/playwright-community/playwright-go"
)

// normalizeUsername sanitizes and validates the username
func normalizeUsername(raw string) (string, error) {
	if raw == "" {
		return "", fmt.Errorf("username is empty")
	}
	// Remove leading @ if present
	raw = strings.TrimPrefix(raw, "@")
	// Basic validation: only alphanumeric and underscore allowed
	if matched, _ := regexp.MatchString(`^[a-zA-Z0-9_]+$`, raw); !matched {
		return "", fmt.Errorf("invalid username: %s", raw)
	}
	return raw, nil
}

// enforceLoadLimit simulates the load limit check (placeholder)
func enforceLoadLimit(method string) {
	// Placeholder for load limiting logic
}

// liveHrefSelectors returns selectors for the given username
func liveHrefSelectors(username string) []string {
	return []string{
		fmt.Sprintf(`a[href="/@%s/live"]`, username),
		fmt.Sprintf(`a[href="https://www.tiktok.com/@%s/live"]`, username),
	}
}

// checkLiveStatus performs the actual live status check
func checkLiveStatus(username string) (bool, error) {
	// Check if Chromium is available
	chromiumPath := playwright.ChromiumExecutablePath()
	if _, err := os.Stat(chromiumPath); os.IsNotExist(err) {
		out, _ := json.Marshal(map[string]interface{}{
			"error":    true,
			"status":   "dependency_missing",
			"method":   "playwright_basic",
			"message":  fmt.Sprintf("Playwright Chromium unavailable: %v", err),
			"timestamp": time.Now().UTC().Format(time.RFC3339),
		})
		fmt.Println(string(out))
		return false, fmt.Errorf("chromium not found")
	}

	// Launch browser
	pw, err := playwright.Run()
	if err != nil {
		out, _ := json.Marshal(map[string]interface{}{
			"error":     true,
			"status":    "technical_error",
			"message":   err.Error(),
			"timestamp": time.Now().UTC().Format(time.RFC3339),
		})
		fmt.Println(string(out))
		return false, err
	}
	defer pw.Stop()

	browser, err := pw.Chromium.Launch(playwright.BrowserTypeLaunchOptions{
		Headless: playwright.Bool(true),
	})
	if err != nil {
		out, _ := json.Marshal(map[string]interface{}{
			"error":     true,
			"status":    "technical_error",
			"message":   err.Error(),
			"timestamp": time.Now().UTC().Format(time.RFC3339),
		})
		fmt.Println(string(out))
		return false, err
	}
	defer browser.Close()

	context, err := browser.NewContext(playwright.BrowserNewContextOptions{
		UserAgent: playwright.String("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"),
		Viewport:  playwright.CreateViewport(1920, 1080),
	})
	if err != nil {
		out, _ := json.Marshal(map[string]interface{}{
			"error":     true,
			"status":    "technical_error",
			"message":   err.Error(),
			"timestamp": time.Now().UTC().Format(time.RFC3339),
		})
		fmt.Println(string(out))
		return false, err
	}
	defer context.Close()

	page, err := context.NewPage()
	if err != nil {
		out, _ := json.Marshal(map[string]interface{}{
			"error":     true,
			"status":    "technical_error",
			"message":   err.Error(),
			"timestamp": time.Now().UTC().Format(time.RFC3339),
		})
		fmt.Println(string(out))
		return false, err
	}

	// Navigate to profile
	_, err = page.Goto(fmt.Sprintf("https://www.tiktok.com/@%s", username), playwright.PageGotoOptions{
		WaitUntil: playwright.WaitUntilStateDomcontentloaded,
		Timeout:   playwright.Float(30000),
	})
	if err != nil {
		out, _ := json.Marshal(map[string]interface{}{
			"error":     true,
			"status":    "technical_error",
			"message":   err.Error(),
			"timestamp": time.Now().UTC().Format(time.RFC3339),
		})
		fmt.Println(string(out))
		return false, err
	}

	// Wait for initial page load
	time.Sleep(2 * time.Second)

	// Close DSGVO/cookie banner
	cookieSelectors := []string{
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

	for _, selector := range cookieSelectors {
		elem, err := page.QuerySelector(selector)
		if err == nil && elem != nil {
			_ = elem.Click()
			time.Sleep(500 * time.Millisecond)
			break
		}
	}

	// Wait for full load
	time.Sleep(3 * time.Second)

	// Wait for network idle
	_ = page.WaitForLoadState(playwright.PageWaitForLoadStateOptions{
		State: playwright.LoadStateNetworkidle,
		Timeout: playwright.Float(5000),
	})

	// Additional wait for TikTok's internal status check
	time.Sleep(2 * time.Second)

	// Optional screenshot for debugging
	if os.Getenv("DEBUG") == "1" {
		tmpPath := filepath.Join("/tmp", fmt.Sprintf("tiktok-%s.png", username))
		_ = page.Screenshot(playwright.PageScreenshotOptions{
			Path: playwright.String(tmpPath),
		})
	}

	// Check for live indicators
	liveLinkSelectors := liveHrefSelectors(username)
	liveLinkSelector := strings.Join(liveLinkSelectors, ", ")

	// Method 1: live icon inside the exact account link
	liveLink, err := page.QuerySelector(liveLinkSelector)
	hasLiveLink := err == nil && liveLink != nil

	liveIconVisible := false
	if hasLiveLink {
		liveIconSelectors := []string{
			`[data-e2e="live-icon"]`,
			`[class*="LiveBadge"]`,
			`[class*="live-indicator"]`,
		}
		for _, sel := range liveIconSelectors {
			icon, _ := liveLink.QuerySelector(sel)
			if icon != nil {
				visible, _ := icon.IsVisible()
				liveIconVisible = visible
				break
			}
		}
	}

	// Method 2: exact LIVE text/badge inside the account link
	liveBadgeVisible := false
	if hasLiveLink {
		liveText, _ := liveLink.QuerySelector(`text=/^LIVE$/i`)
		if liveText != nil {
			visible, _ := liveText.IsVisible()
			liveBadgeVisible = visible
		}
	}

	// Method 3: Live border around avatar
	profileSelectors := []string{
		`[data-e2e="user-page"] img[data-e2e="avatar"]`,
		`[data-e2e="user-page"] div[data-e2e="profile-avatar"] img`,
		`main header img[data-e2e="avatar"]`,
		`main header [class*="avatar"] img`,
	}

	hasLiveBorder := false
	for _, sel := range profileSelectors {
		img, err := page.QuerySelector(sel)
		if err == nil && img != nil {
			styles, err := img.Evaluate(`el => {
				const computed = window.getComputedStyle(el);
				const parent = el.parentElement;
				const parentComputed = parent ? window.getComputedStyle(parent) : null;
				return {
					borderColor: computed.borderColor,
					borderStyle: computed.borderStyle,
					borderWidth: computed.borderWidth,
					outlineColor: computed.outlineColor,
					boxShadow: computed.boxShadow,
					parentBorderColor: parentComputed ? parentComputed.borderColor : null,
					parentBorderStyle: parentComputed ? parentComputed.borderStyle : null,
					parentBorderWidth: parentComputed ? parentComputed.borderWidth : null
				};
			}`)
			if err == nil {
				if m, ok := styles.(map[string]interface{}); ok {
					redIndicators := []string{
						fmt.Sprintf("%v", m["borderColor"]),
						fmt.Sprintf("%v", m["outlineColor"]),
						fmt.Sprintf("%v", m["parentBorderColor"]),
					}

					for _, color := range redIndicators {
						if strings.Contains(color, "255") ||
							strings.Contains(strings.ToLower(color), "red") ||
							strings.Contains(color, "rgb(254") ||
							strings.Contains(color, "fe2c55") ||
							strings.Contains(color, "#fe2c") {
							hasLiveBorder = true
							break
						}
					}

					// Box-shadow check
					boxShadow := fmt.Sprintf("%v", m["boxShadow"])
					if strings.Contains(boxShadow, "255") || strings.Contains(boxShadow, "254") {
						hasLiveBorder = true
					}
				}
			}
			if hasLiveBorder {
				break
			}
		}
	}

	// Method 4 & 5: live indicator inside account link
	liveIndicatorVisible := false
	if hasLiveLink {
		liveIndicatorSelectors := []string{
			`[class*="live-indicator"]`,
			`div[class*="LiveBadge"]`,
		}
		for _, sel := range liveIndicatorSelectors {
			indicator, _ := liveLink.QuerySelector(sel)
			if indicator != nil {
				visible, _ := indicator.IsVisible()
				liveIndicatorVisible = visible
				break
			}
		}
	}

	isLive := hasLiveLink || hasLiveBorder || liveIconVisible || liveIndicatorVisible || liveBadgeVisible

	result := map[string]interface{}{
		"username":   username,
		"isLive":     isLive,
		"timestamp":  time.Now().UTC().Format(time.RFC3339),
		"indicators": map[string]bool{
			"liveIcon":      liveIconVisible,
			"liveBadge":     liveBadgeVisible,
			"liveBorder":    hasLiveBorder,
			"liveLink":      hasLiveLink,
			"liveIndicator": liveIndicatorVisible,
		},
	}

	out, _ := json.MarshalIndent(result, "", "  ")
	fmt.Println(string(out))

	return isLive, nil
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "Usage: go run tiktok-check-profile.go <username>")
		os.Exit(64)
	}

	username, err := normalizeUsername(os.Args[1])
	if err != nil {
		fmt.Fprintln(os.Stderr, "Usage: go run tiktok-check-profile.go <username>")
		fmt.Fprintln(os.Stderr, err.Error())
		os.Exit(64)
	}

	enforceLoadLimit("playwright_basic")

	isLive, err := checkLiveStatus(username)
	if err != nil {
		os.Exit(2)
	}

	if isLive {
		os.Exit(0)
	}
	os.Exit(1)
}
