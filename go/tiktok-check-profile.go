// abstraction-provenance: {"artifact_sha256": "bcb26dc8a6bad4d104a774b61a3efb8b5b1daa95a9e4341a5635e8c91c81afab", "source_sha256": "e90219318254f9b20057962724b153b7476a0511846415f2cc0a38bd9baa14f5", "target_language": "go"}
// tiktok-check-profile.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway1:skills/tiktok-live/scripts/tiktok-check-profile.js
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

//go:build ignore

/**
 * TikTok Live Status Checker
 * Prüft ausschließlich profilgebundene Live-Indikatoren.
 * Der allgemeine TikTok-Navigationspunkt "LIVE" ist kein Statussignal.
 * Unterstützt @handle-Normalisierung und optionalen Node-Lastschutz
 * via TIKTOK_MAX_LOAD_PER_CPU (Exit-Code 75 bei NODE_BUSY).
 */

package main

import (
	"context"
	"encoding/json"
	"fmt"
	"math"
	"os"
	"os/exec"
	"regexp"
	"runtime"
	"strings"
	"time"

	"github.com/chromedp/cdproto/runtime"
	"github.com/chromedp/chromedp"
)

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "Usage: go run tiktok-check-profile.go <username>")
		os.Exit(1)
	}

	rawUsername := os.Args[1]
	re := regexp.MustCompile(`^@+`)
	username := re.ReplaceAllString(rawUsername, "")
	if username == "" {
		fmt.Fprintln(os.Stderr, "Username must not be empty")
		os.Exit(1)
	}

	if err := rejectBusyNode(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(75)
	}

	isLive, err := checkLiveStatus(username)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	if isLive {
		os.Exit(0)
	}
	os.Exit(1)
}

func rejectBusyNode() error {
	limitStr := os.Getenv("TIKTOK_MAX_LOAD_PER_CPU")
	if limitStr == "" {
		return nil
	}

	var limit float64
	_, err := fmt.Sscanf(limitStr, "%f", &limit)
	if err != nil || limit <= 0 {
		return nil
	}

	// Get CPU count
	cpuCount := runtime.NumCPU()
	if cpuCount < 1 {
		cpuCount = 1
	}

	// Get load average
	// On Linux, loadavg is available via /proc/loadavg
	// On macOS, use sysctl
	var loadAvg float64

	if runtime.GOOS == "linux" {
		data, err := os.ReadFile("/proc/loadavg")
		if err != nil {
			return fmt.Errorf("failed to read loadavg: %w", err)
		}
		fmt.Sscanf(string(data), "%f", &loadAvg)
	} else if runtime.GOOS == "darwin" {
		cmd := exec.Command("sysctl", "-n", "vm.loadavg")
		out, err := cmd.Output()
		if err == nil {
			// Output format: { 0.92 0.85 0.82 }
			var f1, f2, f3 float64
			fmt.Sscanf(string(out), "{ %f %f %f }", &f1, &f2, &f3)
			loadAvg = f1
		}
	} else {
		// Fallback: assume low load
		loadAvg = 0.0
	}

	normalizedLoad := loadAvg / float64(cpuCount)
	if normalizedLoad > limit {
		return fmt.Errorf("NODE_BUSY normalizedLoad=%.2f limit=%.2f", normalizedLoad, limit)
	}
	return nil
}

type LiveIndicators struct {
	LiveIcon      bool `json:"liveIcon"`
	LiveBadge     bool `json:"liveBadge"`
	LiveBorder    bool `json:"liveBorder"`
	LiveLink      bool `json:"liveLink"`
	LiveIndicator bool `json:"liveIndicator"`
}

type Result struct {
	Username  string         `json:"username"`
	IsLive    bool           `json:"isLive"`
	Timestamp string         `json:"timestamp"`
	Indicators LiveIndicators `json:"indicators"`
	Error     bool           `json:"error,omitempty"`
	Message   string         `json:"message,omitempty"`
	Stack     string         `json:"stack,omitempty"`
}

func checkLiveStatus(username string) (bool, error) {
	ctx, cancel := chromedp.NewContext(context.Background())
	defer cancel()

	// Set timeout for the entire operation
	ctx, cancel = context.WithTimeout(ctx, 60*time.Second)
	defer cancel()

	var isLive bool
	var indicators LiveIndicators

	err := chromedp.Run(ctx,
		chromedp.Navigate(`https://www.tiktok.com/@`+username),
		chromedp.WaitVisible(`[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]`, chromedp.ByQuery),
		chromedp.Sleep(2*time.Second),

		// Try to close cookie banner
		chromedp.Click(`button:has-text("Verstanden"), [data-e2e="cookie-banner-accept"], button:has-text("Accept")`, chromedp.ByQuery),
		chromedp.Sleep(1*time.Second),

		// Try other cookie selectors
		chromedp.Do(func(ctx context.Context) error {
			selectors := []string{
				`button:has-text("Akzeptieren")`,
				`button:has-text("Alle akzeptieren")`,
				`button:has-text("Allow all")`,
				`button:has-text("Accept all")`,
				`button.TUXButton:has-text("Accept")`,
				`[data-testid="cookie-policy-banner-accept"]`,
			}
			for _, sel := range selectors {
				if err := chromedp.Click(sel, chromedp.ByQuery).Do(ctx); err == nil {
					chromedp.Sleep(500 * time.Millisecond).Do(ctx)
					break
				}
			}
			return nil
		}),

		chromedp.Sleep(3*time.Second),
		chromedp.WaitNetworkIdle(5*time.Second),
		chromedp.Sleep(2*time.Second),

		// Screenshot if DEBUG=1
		chromedp.Do(func(ctx context.Context) error {
			if os.Getenv("DEBUG") == "1" {
				var buf []byte
				if err := chromedp.CaptureScreenshot(&buf).Do(ctx); err == nil {
					os.WriteFile("/tmp/tiktok-"+username+".png", buf, 0644)
				}
			}
			return nil
		}),

		// Check for live indicators
		chromedp.WaitVisible(`[data-e2e="live-icon"]`, chromedp.ByQuery),
		chromedp.Do(func(ctx context.Context) error {
			var visible bool
			err := chromedp.Evaluate(`(function() {
				const el = document.querySelector('[data-e2e="live-icon"]');
				if (!el) return false;
				const style = window.getComputedStyle(el);
				return style.display !== 'none' && style.visibility !== 'hidden' && el.offsetWidth > 0;
			})()`, &visible).Do(ctx)
			if err == nil {
				indicators.LiveIcon = visible
			}
			return nil
		}),

		chromedp.Do(func(ctx context.Context) error {
			var visible bool
			err := chromedp.Evaluate(`(function() {
				const els = document.querySelectorAll('[data-e2e="creator-page-header"], [data-e2e="profile-avatar"]');
				for (let el of els) {
					const textNodes = Array.from(el.childNodes).filter(n => n.nodeType === Node.TEXT_NODE);
					for (let node of textNodes) {
						if (node.textContent.trim().toUpperCase() === 'LIVE') {
							const style = window.getComputedStyle(el);
							if (style.display !== 'none' && style.visibility !== 'hidden') return true;
						}
					}
				}
				return false;
			})()`, &visible).Do(ctx)
			if err == nil {
				indicators.LiveBadge = visible
			}
			return nil
		}),

		chromedp.Do(func(ctx context.Context) error {
			selectors := []string{
				`img[data-e2e="avatar"]`,
				`div[data-e2e="profile-avatar"] img`,
				`[data-e2e="creator-page-header"] img[alt*="profile"]`,
			}
			for _, sel := range selectors {
				var hasBorder bool
				err := chromedp.Evaluate(`(function() {
					const el = document.querySelector("` + sel + `");
					if (!el) return false;
					const computed = window.getComputedStyle(el);
					const parent = el.parentElement;
					const parentComputed = parent ? window.getComputedStyle(parent) : null;
					const redIndicators = [
						computed.borderColor,
						computed.outlineColor,
						parentComputed ? parentComputed.borderColor : null
					];
					for (const color of redIndicators) {
						if (color && (color.includes('255') || color.includes('red') || color.includes('rgb(254') || color.includes('fe2c55') || color.includes('#fe2c'))) return true;
					}
					if (computed.boxShadow && (computed.boxShadow.includes('255') || computed.boxShadow.includes('254'))) return true;
					return false;
				})()`, &hasBorder).Do(ctx)
				if err == nil && hasBorder {
					indicators.LiveBorder = true
					break
				}
			}
			return nil
		}),

		chromedp.Do(func(ctx context.Context) error {
			var hasLink bool
			err := chromedp.Evaluate(`(function() {
				return !!document.querySelector('a[href*="/@`+username+`/live"]');
			})()`, &hasLink).Do(ctx)
			if err == nil {
				indicators.LiveLink = hasLink
			}
			return nil
		}),

		chromedp.Do(func(ctx context.Context) error {
			var visible bool
			err := chromedp.Evaluate(`(function() {
				const els = document.querySelectorAll('[class*="live-indicator"], div[class*="LiveBadge"]');
				for (let el of els) {
					const style = window.getComputedStyle(el);
					if (style.display !== 'none' && style.visibility !== 'hidden') return true;
				}
				return false;
			})()`, &visible).Do(ctx)
			if err == nil {
				indicators.LiveIndicator = visible
			}
			return nil
		}),

		chromedp.Do(func(ctx context.Context) error {
			isLive = indicators.LiveIcon || indicators.LiveBadge || indicators.LiveBorder || indicators.LiveLink || indicators.LiveIndicator
			return nil
		}),
	)

	if err != nil {
		result := Result{
			Error:   true,
			Message: err.Error(),
			Stack:   string(chromedp.Stack()),
			Timestamp: time.Now().UTC().Format(time.RFC3339),
		}
		b, _ := json.MarshalIndent(result, "", "  ")
		return false, fmt.Errorf("%s", b)
	}

	result := Result{
		Username:  username,
		IsLive:    isLive,
		Timestamp: time.Now().UTC().Format(time.RFC3339),
		Indicators: indicators,
	}
	b, _ := json.MarshalIndent(result, "", "  ")
	fmt.Println(string(b))

	return isLive, nil
}
