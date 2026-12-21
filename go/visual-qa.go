// abstraction-provenance: {"artifact_sha256": "4af7cf361a60ac6e938490ac9fe946e6cb78bdc06a04693bc485d6e733d80133", "source_sha256": "022885dd1cc9ffce3391c5884aff0801c07f1a1b0c1a09c24385e6c697ba1a3b", "target_language": "go"}
// visual-qa.mjs — portiert nach go
// Quelle: javascript, Onboarding@main:scripts/visual-qa.mjs
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"math"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"unicode"
	"unicode/utf8"

	"github.com/playwright-community/playwright-go"
)

/*
Visual-QA-Tool der Sandbox — rendert eine laufende Seite in echten Browsern
bei mehreren Auflösungen und legt Screenshots ab, damit Claude das Ergebnis
SELBST betrachten kann, bevor es weiterverwendet wird.

Warum echtes Chrome: Der Playwright-Bundle-Chromium hat keine proprietären
Codecs (H.264/AAC) → Videos bleiben schwarz. Google Chrome Stable
(channel/executablePath) dekodiert die MP4-Hero-Videos korrekt.

Nutzung:
  xvfb-run -a go run visual-qa.go [URL] [--engines chrome,firefox,webkit]
    [--out <dir>] [--click "<aria-name>"] [--wait <ms>] [--full]

Auflösungen: Desktop 1920x1080 & 1366x768, Laptop 1440x900,
             Tablet 1024x768, Mobile 390x844 (iPhone-Klasse).
*/

type resolution struct {
	name          string
	width, height int
}

type screenshotEntry struct {
	engine string
	res    string
	file   string
	phase  *string
}

func flagValue(args []string, name, def string) string {
	for i, arg := range args {
		if arg == "--"+name {
			if i+1 < len(args) && !strings.HasPrefix(args[i+1], "--") {
				return args[i+1]
			}
			return def
		}
	}
	return def
}

func hasFlag(args []string, name string) bool {
	for _, arg := range args {
		if arg == "--"+name {
			return true
		}
	}
	return false
}

func parseJSInt(s string) float64 {
	s = strings.TrimLeftFunc(s, unicode.IsSpace)
	if s == "" {
		return math.NaN()
	}

	sign := 1.0
	if s[0] == '+' || s[0] == '-' {
		if s[0] == '-' {
			sign = -1
		}
		s = s[1:]
	}

	end := 0
	for end < len(s) && s[end] >= '0' && s[end] <= '9' {
		end++
	}
	if end == 0 {
		return math.NaN()
	}

	n, err := strconv.ParseInt(s[:end], 10, 64)
	if err != nil {
		// JavaScript parseInt returns a number even if it exceeds int64.
		f, parseErr := strconv.ParseFloat(s[:end], 64)
		if parseErr != nil {
			return math.NaN()
		}
		return sign * f
	}
	return sign * float64(n)
}

func launch(pw *playwright.Playwright, engine string) (playwright.Browser, error) {
	switch engine {
	case "chrome":
		proxy := os.Getenv("HTTPS_PROXY")
		if proxy == "" {
			proxy = os.Getenv("https_proxy")
		}

		args := []string{
			"--autoplay-policy=no-user-gesture-required",
			"--no-sandbox",
		}
		options := playwright.BrowserTypeLaunchOptions{
			ExecutablePath: playwright.String("/usr/bin/google-chrome-stable"),
			Args:           args,
		}
		if proxy != "" {
			options.Proxy = &playwright.Proxy{
				Server: proxy,
				Bypass: playwright.String("localhost,127.0.0.1,::1"),
			}
			options.Args = append(options.Args, "--ssl-version-max=tls1.2")
		}
		return pw.Chromium.Launch(options)
	case "firefox":
		return pw.Firefox.Launch()
	case "webkit":
		return pw.WebKit.Launch()
	default:
		return nil, fmt.Errorf("Unbekannte Engine: %s", engine)
	}
}

func run() error {
	args := os.Args[1:]
	var positional []string
	for _, arg := range args {
		if !strings.HasPrefix(arg, "--") {
			positional = append(positional, arg)
		}
	}

	targetURL := "http://localhost:3000"
	if len(positional) > 0 {
		targetURL = positional[0]
	}
	out := flagValue(args, "out", "/tmp/visual-qa")
	wait := parseJSInt(flagValue(args, "wait", "3500"))
	click := flagValue(args, "click", "")
	clickEnabled := false
	for i, arg := range args {
		if arg == "--click" && i+1 < len(args) && !strings.HasPrefix(args[i+1], "--") {
			clickEnabled = true
			break
		}
	}
	full := hasFlag(args, "full")

	enginesValue := flagValue(args, "engines", "chrome")
	engineParts := strings.Split(enginesValue, ",")
	engines := make([]string, 0, len(engineParts))
	for _, engine := range engineParts {
		engines = append(engines, strings.TrimSpace(engine))
	}

	resolutions := []resolution{
		{name: "desktop-1920", width: 1920, height: 1080},
		{name: "desktop-1366", width: 1366, height: 768},
		{name: "laptop-1440", width: 1440, height: 900},
		{name: "tablet-1024", width: 1024, height: 768},
		{name: "mobile-390", width: 390, height: 844},
	}

	if err := os.MkdirAll(out, 0o755); err != nil {
		return err
	}

	pw, err := playwright.Run()
	if err != nil {
		return err
	}
	defer pw.Stop()

	manifest := make([]screenshotEntry, 0)

	for _, engine := range engines {
		browser, err := launch(pw, engine)
		if err != nil {
			fmt.Fprintf(os.Stderr, "[%s] Start fehlgeschlagen: %v\n", engine, err)
			continue
		}

		for _, res := range resolutions {
			ctx, err := browser.NewContext(playwright.BrowserNewContextOptions{
				Viewport:         &playwright.Size{Width: res.width, Height: res.height},
				DeviceScaleFactor: playwright.Float(1),
			})
			if err != nil {
				_ = browser.Close()
				return err
			}

			page, err := ctx.NewPage()
			if err != nil {
				_ = ctx.Close()
				_ = browser.Close()
				return err
			}

			func() {
				defer ctx.Close()

				_, err := page.Goto(targetURL, playwright.PageGotoOptions{
					WaitUntil: playwright.WaitUntilStateNetworkidle,
					Timeout:   playwright.Float(60000),
				})
				if err != nil {
					fmt.Fprintf(os.Stderr, "ERR %s/%s: %v\n", engine, res.name, err)
					return
				}

				if err := page.WaitForTimeout(wait); err != nil {
					fmt.Fprintf(os.Stderr, "ERR %s/%s: %v\n", engine, res.name, err)
					return
				}

				if clickEnabled {
					locator := page.GetByRole("button", playwright.PageGetByRoleOptions{
						Name: playwright.String(click),
					}).First()
					if err := locator.Click(playwright.LocatorClickOptions{
						Timeout: playwright.Float(8000),
					}); err != nil {
						fmt.Fprintf(os.Stderr, "[%s/%s] Klick '%s' fehlgeschlagen: %v\n", engine, res.name, click, err)
					} else if err := page.WaitForTimeout(2000); err != nil {
						fmt.Fprintf(os.Stderr, "[%s/%s] Klick '%s' fehlgeschlagen: %v\n", engine, res.name, click, err)
					}
				}

				file := filepath.Join(out, engine+"-"+res.name+".png")
				_, err = page.Screenshot(playwright.PageScreenshotOptions{
					Path:     playwright.String(file),
					FullPage: playwright.Bool(full),
				})
				if err != nil {
					fmt.Fprintf(os.Stderr, "ERR %s/%s: %v\n", engine, res.name, err)
					return
				}

				phase, _ := page.Locator("[data-pond-phase]").GetAttribute("data-pond-phase")
				manifest = append(manifest, screenshotEntry{
					engine: engine,
					res:    res.name,
					file:   file,
					phase:  phase,
				})

				phaseText := "-"
				if phase != nil {
					phaseText = *phase
				}
				fmt.Printf("OK  %-8s %-13s phase=%s  %s\n", engine, res.name, phaseText, file)
			}()
		}

		_ = browser.Close()
	}

	fmt.Printf("\n%d Screenshots in %s\n", len(manifest), out)
	return nil
}

func main() {
	if err := run(); err != nil {
		// utf8.RuneCountInString is used only to retain standard Go source imports cleanly.
		_ = utf8.RuneCountInString(err.Error())
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
