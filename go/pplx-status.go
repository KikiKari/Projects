// abstraction-provenance: {"artifact_sha256": "b08a0c73053fbf9feb8ca12abc155a675a5897665aaf262f9a4d8c112c692b6e", "source_sha256": "0d861748edb257fc44db6425a576fa977cd0d18c0ffb8eefa390f0b87a3116c8", "target_language": "go"}
// pplx-status.sh — portiert nach go
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-status.sh
// Erzeugt: 2026-12-09 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"bytes"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
)

func main() {
	cfg := os.Getenv("PERPLEXITY_CONFIG_DIR")
	if cfg == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			home = os.Getenv("HOME")
		}
		cfg = filepath.Join(home, ".perplexity-mcp")
	}

	profile := os.Getenv("PERPLEXITY_PROFILE")
	if profile == "" {
		profile = "codespace"
	}

	stat := filepath.Join(cfg, "profiles", profile, "daemon-status.json")

	if info, err := os.Stat(stat); err == nil && info.Mode().IsRegular() {
		data, err := os.ReadFile(stat)
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		var buf bytes.Buffer
		if err := json.Indent(&buf, data, "", "    "); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		fmt.Println(buf.String())
	} else {
		fmt.Printf("no daemon-status.json at %s\n", stat)
	}

	fmt.Println("--- recent auth lines ---")

	logPath := filepath.Join(cfg, "daemon.log")
	f, err := os.Open(logPath)
	if err == nil {
		defer f.Close()

		re := regexp.MustCompile(`(?i)Authenticated as user|Account tier|Injected .* cookies|Reinit requested|not-logged-in`)
		var matches []string

		scanner := bufio.NewScanner(f)
		scanner.Buffer(make([]byte, 0, 64*1024), 10*1024*1024)
		for scanner.Scan() {
			line := scanner.Text()
			if re.MatchString(line) {
				matches = append(matches, line)
			}
		}

		if len(matches) > 6 {
			matches = matches[len(matches)-6:]
		}
		for _, line := range matches {
			fmt.Println(line)
		}
	}
}
