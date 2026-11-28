// abstraction-provenance: {"artifact_sha256": "bd69926705c999ab41d2a8b71c4fa7ecdc4e9762a71b2e8e71920ab8e281a11c", "source_sha256": "d5eb18db536b690023fd61c3dfa4d99f899ec602247f48fb044c53baebb78556", "target_language": "go"}
// serve_compare_transfer.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/serve_compare_transfer.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"io/fs"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

const (
	COMPARE_DIR  = "/home/openclaw/.openclaw/workspace/vscode/compare"
	TRANSFER_DIR = "/home/openclaw/.openclaw/workspace/vscode/compare/transfer"
	HOST_IP      = "152.53.145.65"
	PORT         = "80"
)

func main() {
	// Get the current script path to exclude it from file listing
	selfPath, err := filepath.EvalSymlinks(os.Args[0])
	if err != nil {
		log.Fatal(err)
	}

	// Find all files in COMPARE_DIR excluding directories and self
	var files []string
	err = filepath.WalkDir(COMPARE_DIR, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() && path != COMPARE_DIR {
			return filepath.SkipDir // Only look at top level
		}
		if !d.IsDir() && path != selfPath {
			files = append(files, path)
		}
		return nil
	})
	if err != nil {
		log.Fatal(err)
	}

	// Sort files
	sort.Strings(files)

	if len(files) == 0 {
		fmt.Printf("Keine Dateien in %s gefunden.\n", COMPARE_DIR)
		os.Exit(1)
	}

	fmt.Println()
	fmt.Printf("Bereitgestellte Dateien aus %s:\n", COMPARE_DIR)
	for _, src := range files {
		fmt.Printf("- %s\n", filepath.Base(src))
	}

	fmt.Println()
	fmt.Println("Copy/Paste auf anderem Gateway (Download nach " + TRANSFER_DIR + "):")
	for _, src := range files {
		file := filepath.Base(src)
		fmt.Printf("curl -fL --retry 3 --connect-timeout 10 -o %s/%s http://%s:%s/%s\n", TRANSFER_DIR, file, HOST_IP, PORT, file)
	}

	fmt.Println()
	fmt.Printf("Server auf Port %s aktiv. Beenden mit STRG+C.\n", PORT)
	fmt.Println()

	// Change to COMPARE_DIR directory
	err = os.Chdir(COMPARE_DIR)
	if err != nil {
		log.Fatal(err)
	}

	// Start HTTP server
	http.Handle("/", http.FileServer(http.Dir(".")))
	fmt.Printf("Serving on http://0.0.0.0:%s\n", PORT)
	log.Fatal(http.ListenAndServe("0.0.0.0:"+PORT, nil))
}
