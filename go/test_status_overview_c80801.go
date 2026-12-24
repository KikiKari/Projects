// abstraction-provenance: {"artifact_sha256": "e98e211a02feaa1f9cec5d58dd4c2f62a5ce9126a90cc07eaf442125bf2cebe7", "source_sha256": "c80801eb825df64ff194d64ed5aefbeb225a5cf882e41880cd31411c0bdf6763", "target_language": "go"}
// test_status_overview.cjs — portiert nach go
// Quelle: javascript, Projects@TikTok-Live-Companion:plugin-source/scripts/test_status_overview.cjs
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
)

func main() {
	node := os.Getenv("NODE_BINARY")
	if node == "" {
		node = "node"
	}

	source, err := findOriginalTest()
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	cmd := exec.Command(node, "--test", source)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	cmd.Stdin = os.Stdin
	if err := cmd.Run(); err != nil {
		os.Exit(1)
	}
}

func findOriginalTest() (string, error) {
	_, currentFile, _, ok := runtime.Caller(0)
	if ok {
		dir := filepath.Dir(currentFile)
		candidates := []string{
			filepath.Join(dir, "test_status_overview.cjs"),
			filepath.Join(dir, "..", "test_status_overview.cjs"),
		}
		for _, candidate := range candidates {
			if info, err := os.Stat(candidate); err == nil && !info.IsDir() {
				absolute, err := filepath.Abs(candidate)
				if err != nil {
					return "", err
				}
				return absolute, nil
			}
		}
	}

	candidates := []string{
		"test_status_overview.cjs",
		filepath.Join("..", "test_status_overview.cjs"),
	}
	for _, candidate := range candidates {
		if info, err := os.Stat(candidate); err == nil && !info.IsDir() {
			absolute, err := filepath.Abs(candidate)
			if err != nil {
				return "", err
			}
			return absolute, nil
		}
	}

	return "", fmt.Errorf("test_status_overview.cjs wurde nicht gefunden")
}
