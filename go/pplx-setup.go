// abstraction-provenance: {"artifact_sha256": "f6ea104727068fde95d0d7d8ad6df94ceea6b63500fce04d2011e0924abb9b37", "source_sha256": "d32ac11e0dc05ad59745834c2a59aec92d846417b8f7f07d0d21d66ae469c743", "target_language": "go"}
// pplx-setup.sh — portiert nach go
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
)

// One-time (idempotent): make sure the Perplexity VS Code extension daemon can
// find a Chromium. The daemon uses its OWN bundled patchright, which pins a
// specific chromium revision; install exactly that revision.
func main() {
	homeDir, err := os.UserHomeDir()
	if err != nil {
		fmt.Printf("[setup] could not determine home directory: %v\n", err)
		os.Exit(1)
	}

	// Find the extension directory
	extPattern := filepath.Join(homeDir, ".vscode-remote", "extensions", "nskha.perplexity-vscode-*")
	matches, err := filepath.Glob(extPattern)
	if err != nil {
		fmt.Printf("[setup] error finding extension: %v\n", err)
		os.Exit(1)
	}

	if len(matches) == 0 {
		fmt.Println("[setup] extension not found — is the Perplexity extension installed?")
		os.Exit(0)
	}

	// Sort to get the latest version
	sort.Strings(matches)
	extDir := matches[len(matches)-1]

	// Look for patchright directory
	patchrightPattern := filepath.Join(extDir, "dist", "node_modules", "patchright")
	patchrightMatches, err := filepath.Glob(patchrightPattern)
	if err != nil {
		fmt.Printf("[setup] error finding patchright: %v\n", err)
		os.Exit(1)
	}

	if len(patchrightMatches) == 0 {
		// Try alternative path structure
		patchrightPattern = filepath.Join(extDir, "node_modules", "patchright")
		patchrightMatches, err = filepath.Glob(patchrightPattern)
		if err != nil {
			fmt.Printf("[setup] error finding patchright: %v\n", err)
			os.Exit(1)
		}
	}

	if len(patchrightMatches) == 0 {
		fmt.Println("[setup] extension patchright not found — is the Perplexity extension installed?")
		os.Exit(0)
	}

	// Sort and take the latest
	sort.Strings(patchrightMatches)
	extPR := patchrightMatches[len(patchrightMatches)-1]

	// Get expected executable path
	exp := ""
	nodeCmd := exec.Command("node", "-e", fmt.Sprintf("const {chromium}=require('%s');console.log(chromium.executablePath())", extPR))
	output, err := nodeCmd.Output()
	if err == nil {
		exp = strings.TrimSpace(string(output))
	}

	// Check if executable exists and is executable
	if exp != "" {
		if _, err := os.Stat(exp); err == nil {
			fileInfo, err := os.Stat(exp)
			if err == nil && (fileInfo.Mode()&0111) != 0 {
				fmt.Printf("[setup] daemon browser already present: %s\n", exp)
				os.Exit(0)
			}
		}
	}

	fmt.Printf("[setup] installing matching chromium for the extension daemon (expected: %s)...\n", func() string {
		if exp == "" {
			return "unknown"
		}
		return exp
	}())

	// Install chromium
	cliPath := filepath.Join(extPR, "cli.js")
	installCmd := exec.Command("node", cliPath, "install", "chromium")
	installCmd.Stdout = os.Stdout
	installCmd.Stderr = os.Stderr

	if err := installCmd.Run(); err != nil {
		fmt.Printf("[setup] installation failed: %v\n", err)
		os.Exit(1)
	}

	fmt.Println("[setup] done.")
}
