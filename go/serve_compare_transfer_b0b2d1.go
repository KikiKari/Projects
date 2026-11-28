// abstraction-provenance: {"artifact_sha256": "bd26ff60b50553b74c18b2bf9968ee0068857353df3a0b6aff425d605fc42d7b", "source_sha256": "b0b2d14634c78d492d814989a9bf887ffef50ac058176565e0d55191bb8ac787", "target_language": "go"}
// serve_compare_transfer.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway2:scripts/serve_compare_transfer.sh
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
	HOST_IP      = "89.58.15.220"
	PORT         = "80"
)

func main() {
	// Get absolute path of this script to exclude it from file listing
	selfPath, err := filepath.Abs(os.Args[0])
	if err != nil {
		log.Fatal("Failed to get absolute path:", err)
	}

	// Find files in COMPARE_DIR excluding this script
	var files []string
	err = filepath.WalkDir(COMPARE_DIR, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		
		// Only process files directly in COMPARE_DIR (maxdepth 1)
		relPath, _ := filepath.Rel(COMPARE_DIR, path)
		if relPath == "." || strings.Contains(relPath, string(filepath.Separator)) && relPath != "." {
			// Skip subdirectories and their contents except direct children
			if relPath != "." && strings.Contains(relPath, string(filepath.Separator)) {
				return nil
			}
		}
		
		// Only include regular files that are not this script
		if d.Type().IsRegular() && path != selfPath {
			files = append(files, path)
		}
		
		// Don't recurse into subdirectories
		if d.IsDir() && path != COMPARE_DIR {
			return filepath.SkipDir
		}
		
		return nil
	})
	
	if err != nil {
		log.Fatal("Failed to walk directory:", err)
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
	fmt.Println("Copy/Paste auf anderem Gateway (Download nach", TRANSFER_DIR, "):")
	for _, src := range files {
		file := filepath.Base(src)
		fmt.Printf("curl -fL --retry 3 --connect-timeout 10 -o %s/%s http://%s:%s/%s\n", 
			TRANSFER_DIR, file, HOST_IP, PORT, file)
	}

	fmt.Println()
	fmt.Printf("Server auf Port %s aktiv. Beenden mit STRG+C.\n", PORT)
	fmt.Println()

	// Change to COMPARE_DIR directory
	err = os.Chdir(COMPARE_DIR)
	if err != nil {
		log.Fatal("Failed to change directory:", err)
	}

	// Start HTTP server
	http.Handle("/", http.FileServer(http.Dir(".")))
	log.Fatal(http.ListenAndServe("0.0.0.0:"+PORT, nil))
}
