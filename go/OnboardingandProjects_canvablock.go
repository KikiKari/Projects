// abstraction-provenance: {"artifact_sha256": "eb27731cc42aa6255db933342fe4f08fb6b0535afe7bab20effa6a4b9c115b20", "source_sha256": "bd5e8471aaea5c0363d9dc02d463bb9457ebc4a5966d80d8e676c05884c60936", "target_language": "go"}
// OnboardingandProjects_canvablock.css — portiert nach go
// Quelle: css, Projects@abstractions:css/OnboardingandProjects_canvablock.css
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"flag"
	"fmt"
	"os"
	"strings"
)

type CSSVariable struct {
	Name  string
	Value string
}

type CSSRule struct {
	Selector string
	Props    map[string]string
}

type Keyframe struct {
	Name    string
	Steps   map[string]map[string]string
}

func main() {
	outputPath := flag.String("o", "", "Output file path (required)")
	flag.Parse()

	if *outputPath == "" {
		fmt.Fprintln(os.Stderr, "Usage: go run main.go -o <output.css>")
		os.Exit(1)
	}

	css := generateCSS()
	if err := os.WriteFile(*outputPath, []byte(css), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "Error writing file: %v\n", err)
		os.Exit(1)
	}
}

func generateCSS() string {
	var b strings.Builder

	writeHeader(&b)
	writeRootVariables(&b)
	writeGlobalRules(&b)
	writeKeyframes(&b)
	writeSelection(&b)

	return b.String()
}

func writeHeader(b *strings.Builder) {
	b.WriteString("/* abstraction-provenance: {\"artifact_sha256\": \"780f336dc86e57cf6c7529620a3f20415b0a1eafe37069e744934473451ad32d\", \"source_sha256\": \"96e8663e926f71c6b1a355b794bf7ff5344b02ff0653455b4248fc26545b5836\", \"target_language\": \"css\"} */\n")
	b.WriteString("/* OnboardingandProjects_canvablock.html — portiert nach css */\n")
	b.WriteString("/* Quelle: html, Onboarding@main:docs/appendix/claude-cowork/OnboardingandProjects_canvablock.html */\n")
	b.WriteString("/* Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py */\n\n")
}

func writeRootVariables(b *strings.Builder) {
	vars := []CSSVariable{
		{"--bg", "#FAF8F4"},
		{"--surface", "#FFFFFF"},
		{"--surface-2", "#F1EEE7"},
		{"--ink", "#1B1A17"},
		{"--ink-2", "#3C3A34"},
		{"--muted", "#6E6A61"},
		{"--line", "#E5E1D8"},
		{"--line-strong", "#D4CFC3"},
		{"--accent", "#A8542F"},
		{"--accent-press", "#8E4526"},
		{"--accent-tint", "#F1E5DD"},
		{"--on-accent", "#FFFFFF"},
		{"--accent-2", "#2E7D7B"},
		{"--accent-2-press", "#225E5B"},
		{"--accent-3", "#C77D2E"},
		{"--footer-bg", "#191815"},
		{"--footer-fg", "#EFEAE0"},
		{"--footer-muted", "#9A958A"},
		{"--font-display", "'Newsreader', Georgia, 'Times New Roman', serif"},
		{"--font-sans", "'Hanken Grotesk', system-ui, -apple-system, sans-serif"},
		{"--font-mono", "'JetBrains Mono', ui-monospace, 'SFMono-Regular', monospace"},
		{"--radius-sm", "6px"},
		{"--radius-md", "10px"},
		{"--radius-lg", "18px"},
		{"--radius-pill", "999px"},
		{"--shadow-sm", "0 1px 2px rgba(27, 26, 23, .06)"},
		{"--shadow-md", "0 10px 30px -16px rgba(27, 26, 23, .22)"},
		{"--shadow-lg", "0 34px 70px -34px rgba(27, 26, 23, .32)"},
	}

	b.WriteString(":root {\n")
	b.WriteString("  /* ===== Color tokens ===== */\n")
	colorEnd := 17
	for i, v := range vars {
		if i == colorEnd {
			b.WriteString("  /* ===== Type tokens ===== */\n")
		}
		if i == 20 {
			b.WriteString("  /* ===== Radius tokens ===== */\n")
		}
		if i == 24 {
			b.WriteString("  /* ===== Shadow tokens ===== */\n")
		}
		b.WriteString(fmt.Sprintf("  %s: %s;\n", v.Name, v.Value))
	}
	b.WriteString("}\n\n")
}

func writeGlobalRules(b *strings.Builder) {
	rules := []CSSRule{
		{
			Selector: "*",
			Props: map[string]string{
				"box-sizing": "border-box",
			},
		},
		{
			Selector: "html, body",
			Props: map[string]string{
				"margin": "0",
				"padding": "0",
			},
		},
		{
			Selector: "body",
			Props: map[string]string{
				"background": "var(--bg)",
			},
		},
		{
			Selector: "a",
			Props: map[string]string{
				"color": "inherit",
			},
		},
	}

	for _, rule := range rules {
		b.WriteString(fmt.Sprintf("%s {\n", rule.Selector))
		for prop, val := range rule.Props {
			b.WriteString(fmt.Sprintf("  %s: %s;\n", prop, val))
		}
		b.WriteString("}\n\n")
	}
}

func writeKeyframes(b *strings.Builder) {
	keyframes := []Keyframe{
		{
			Name: "verbIn",
			Steps: map[string]map[string]string{
				"from": {
					"opacity":   "0",
					"transform": "translateY(.55em)",
				},
				"to": {
					"opacity":   "1",
					"transform": "none",
				},
			},
		},
		{
			Name: "orbFloat",
			Steps: map[string]map[string]string{
				"0%, 100%": {
					"transform": "translateY(0)",
				},
				"50%": {
					"transform": "translateY(-9px)",
				},
			},
		},
		{
			Name: "orbShimmer",
			Steps: map[string]map[string]string{
				"from": {
					"transform": "rotate(0deg)",
				},
				"to": {
					"transform": "rotate(360deg)",
				},
			},
		},
		{
			Name: "stripeMove",
			Steps: map[string]map[string]string{
				"from": {
					"background-position": "0 0",
				},
				"to": {
					"background-position": "12px 0",
				},
			},
		},
		{
			Name: "softGlow",
			Steps: map[string]map[string]string{
				"0%, 100%": {
					"opacity": ".55",
				},
				"50%": {
					"opacity": ".9",
				},
			},
		},
		{
			Name: "auroraFlicker",
			Steps: map[string]map[string]string{
				"0%":   {"opacity": ".32"},
				"12%":  {"opacity": ".72"},
				"24%":  {"opacity": ".4"},
				"38%":  {"opacity": ".85"},
				"52%":  {"opacity": ".46"},
				"66%":  {"opacity": ".78"},
				"80%":  {"opacity": ".5"},
				"100%": {"opacity": ".34"},
			},
		},
		{
			Name: "auroraDrift",
			Steps: map[string]map[string]string{
				"0%, 100%": {
					"transform": "translateY(0) rotate(0deg) scale(1)",
				},
				"50%": {
					"transform": "translateY(-6%) rotate(9deg) scale(1.09)",
				},
			},
		},
		{
			Name: "auroraHue",
			Steps: map[string]map[string]string{
				"from": {
					"filter": "blur(7px) hue-rotate(-22deg)",
				},
				"to": {
					"filter": "blur(10px) hue-rotate(46deg)",
				},
			},
		},
		{
			Name: "heroKenburns",
			Steps: map[string]map[string]string{
				"0%": {
					"transform": "scale(1.06) translate(0, 0)",
				},
				"50%": {
					"transform": "scale(1.14) translate(-2.5%, -2%)",
				},
				"100%": {
					"transform": "scale(1.06) translate(0, 0)",
				},
			},
		},
		{
			Name: "cloudDrift1",
			Steps: map[string]map[string]string{
				"0%, 100%": {
					"transform": "translate(0, 0)",
				},
				"50%": {
					"transform": "translate(10%, -6%)",
				},
			},
		},
		{
			Name: "cloudDrift2",
			Steps: map[string]map[string]string{
				"0%, 100%": {
					"transform": "translate(0, 0)",
				},
				"50%": {
					"transform": "translate(-9%, 5%)",
				},
			},
		},
		{
			Name: "cloudDrift3",
			Steps: map[string]map[string]string{
				"0%, 100%": {
					"transform": "translate(0, 0)",
				},
				"50%": {
					"transform": "translate(6%, 8%)",
				},
			},
		},
		{
			Name: "auroraSpin",
			Steps: map[string]map[string]string{
				"from": {
					"transform": "rotate(0deg)",
				},
				"to": {
					"transform": "rotate(360deg)",
				},
			},
		},
		{
			Name: "cloudOrbit",
			Steps: map[string]map[string]string{
				"from": {
					"transform": "rotate(0deg)",
				},
				"to": {
					"transform": "rotate(360deg)",
				},
			},
		},
	}

	for _, kf := range keyframes {
		b.WriteString(fmt.Sprintf("@keyframes %s {\n", kf.Name))
		for step, props := range kf.Steps {
			b.WriteString(fmt.Sprintf("  %s {\n", step))
			for prop, val := range props {
				b.WriteString(fmt.Sprintf("    %s: %s;\n", prop, val))
			}
			b.WriteString("  }\n")
		}
		b.WriteString("}\n\n")
	}
}

func writeSelection(b *strings.Builder) {
	b.WriteString("::selection {\n")
	b.WriteString("  background: var(--accent-tint);\n")
	b.WriteString("  color: var(--ink);\n")
	b.WriteString("}\n")
}
