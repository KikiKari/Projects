// abstraction-provenance: {"artifact_sha256": "e68c5e96fb8e1d55db2c1525690b885a2839f1cb79f0571e6fb229d4fc164c48", "source_sha256": "4dd897ff55d288e03d461490f231062fb264a48b353a80dc6b886e87fd068811", "target_language": "go"}
// tree_fallback.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:db-maintainer/scripts/tree_fallback.py
// Erzeugt: 2026-12-06 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

const WORKSPACE = "/workspace"
const DEPTH = 6

var SKIP = map[string]bool{
	".git":         true,
	"node_modules": true,
	"__pycache__":  true,
	"venv":         true,
	".cache":       true,
	".npm":         true,
	".local":       true,
}

func walk(path string, prefix string, depth int) []string {
	var lines []string
	if depth >= DEPTH {
		return lines
	}
	entries, err := os.ReadDir(path)
	if err != nil {
		return lines
	}
	type entryInfo struct {
		name      string
		isDir     bool
		isSymlink bool
	}
	var infos []entryInfo
	for _, e := range entries {
		if SKIP[e.Name()] {
			continue
		}
		isSymlink := e.Type()&os.ModeSymlink != 0
		isDir := e.IsDir()
		if isSymlink {
			info, err := os.Stat(filepath.Join(path, e.Name()))
			if err == nil && info.IsDir() {
				isDir = true
			}
		}
		infos = append(infos, entryInfo{e.Name(), isDir, isSymlink})
	}
	sort.Slice(infos, func(i, j int) bool {
		if infos[i].isDir != infos[j].isDir {
			return infos[i].isDir
		}
		return infos[i].name < infos[j].name
	})
	for i, info := range infos {
		last := i == len(infos)-1
		connector := "├── "
		if last {
			connector = "└── "
		}
		suffix := ""
		if info.isDir {
			suffix = "/"
		}
		lines = append(lines, prefix+connector+info.name+suffix)
		if info.isDir && !info.isSymlink {
			extension := "│   "
			if last {
				extension = "    "
			}
			lines = append(lines, walk(filepath.Join(path, info.name), prefix+extension, depth+1)...)
		}
	}
	return lines
}

func main() {
	lines := []string{WORKSPACE}
	lines = append(lines, walk(WORKSPACE, "", 0)...)
	body := strings.Join(lines, "\n") + "\n"
	now := time.Now()
	timestamp := now.Format("2006-01-02T15:04:05")
	if now.Nanosecond() != 0 {
		timestamp += fmt.Sprintf(".%06d", now.Nanosecond()/1000)
	}
	header := fmt.Sprintf("# OpenClaw Workspace Tree\n# Generiert: %s\n# Fallback (tree binary nicht verfuegbar), Tiefe %d\n# Diese Datei wird automatisch von db-maintainer aktualisiert\n\n", timestamp, DEPTH)
	outPath := filepath.Join(WORKSPACE, "important", "openclaw-tree.txt")
	if err := os.MkdirAll(filepath.Dir(outPath), 0755); err != nil {
		fmt.Fprintf(os.Stderr, "Error creating directory: %v\n", err)
		os.Exit(1)
	}
	if err := os.WriteFile(outPath, []byte(header+body), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "Error writing file: %v\n", err)
		os.Exit(1)
	}
	fmt.Printf("openclaw-tree.txt aktualisiert (Fallback): %s (%d Eintraege)\n", outPath, len(lines))
}
