// abstraction-provenance: {"artifact_sha256": "a790cb5fe8737e7eff904d33417c4f99cded389fe1b32fd2d7da69d3db01a5f6", "source_sha256": "608898d3550bce910de6fb0858418c63a5929290a52ba93e7f19f6be370b8c25", "target_language": "go"}
// tree_indexer.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer.py
// auch in: OpenClaw@gateway2:scripts/tree_indexer.py
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

//usr/bin/env go run "$0" "$@"; exit
// Tree Indexer - Scannt Verzeichnisbäume und speichert in tree.db
//
// Da Go keine SQLite-Bibliothek in der Standardbibliothek mitbringt,
// wird tree.db als einfache JSON-Datei realisiert, die dieselben
// Tabellen (tree_scans, tree_entries) und Spalten abbildet.

package main

import (
	"context"
	"encoding/csv"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

const (
	WORKSPACE = "/home/openclaw/.openclaw/workspace"
	DB_DIR     = WORKSPACE + "/db"
)

// Spalten von tree_entries (in Tabellenreihenfolge, wie im Original)
var treeEntryColumns = []string{
	"root_path",
	"relative_path",
	"name",
	"type",
	"depth",
	"parent_path",
	"size",
}

// Eintrag in tree_entries
type TreeEntry struct {
	RootPath     string `json:"root_path"`
	RelativePath string `json:"relative_path"`
	Name         string `json:"name"`
	Type         string `json:"type"`
	Depth        int    `json:"depth"`
	ParentPath   string `json:"parent_path"`
	Size         int64  `json:"size"`
}

// Eintrag in tree_scans
type TreeScan struct {
	ID            int64  `json:"id"`
	RootPath      string `json:"root_path"`
	MaxDepth      int    `json:"max_depth"`
	TotalFiles    int    `json:"total_files"`
	TotalDirs     int    `json:"total_dirs"`
	TotalSymlinks int    `json:"total_symlinks"`
}

// Abbildung der Datenbank tree.db
type TreeDB struct {
	NextScanID int64       `json:"next_scan_id"`
	Scans      []TreeScan  `json:"tree_scans"`
	Entries    []TreeEntry `json:"tree_entries"`
}

// TreeIndexer entspricht der gleichnamigen Python-Klasse
type TreeIndexer struct {
	DBPath string
}

func NewTreeIndexer() *TreeIndexer {
	return &TreeIndexer{
		DBPath: filepath.Join(DB_DIR, "tree.db"),
	}
}

// connect öffnet bzw. legt tree.db an und liefert die Datenbank zurück
func (t *TreeIndexer) connect() (*TreeDB, error) {
	db := &TreeDB{NextScanID: 1}

	data, err := os.ReadFile(t.DBPath)
	if err != nil {
		if os.IsNotExist(err) {
			// Noch keine Datenbank -> leere Datenbank
			return db, nil
		}
		return nil, err
	}
	if len(data) == 0 {
		return db, nil
	}
	if err := json.Unmarshal(data, db); err != nil {
		return nil, fmt.Errorf("tree.db konnte nicht gelesen werden: %w", err)
	}
	if db.NextScanID == 0 {
		db.NextScanID = 1
	}
	return db, nil
}

// commit schreibt die Datenbank zurück nach tree.db
func (t *TreeIndexer) commit(db *TreeDB) error {
	if err := os.MkdirAll(filepath.Dir(t.DBPath), 0o755); err != nil {
		return err
	}
	data, err := json.MarshalIndent(db, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(t.DBPath, data, 0o644)
}

// runTree führt tree -a -L {depth} aus und liefert die Ausgabe zurück.
// Entspricht run_tree: bei Fehler wird eine Fehlermeldung ausgegeben
// und ein leerer String (Python: None) geliefert.
func (t *TreeIndexer) runTree(rootPath string, maxDepth int) string {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	cmd := exec.CommandContext(ctx, "tree", "-a", "-L", strconv.Itoa(maxDepth), rootPath)
	stdout, err := cmd.Output()
	if err != nil {
		fmt.Printf("❌ Fehler bei tree %s: %v\n", rootPath, err)
		return ""
	}
	return string(stdout)
}

// geparster tree-Eintrag (entspricht dem dict aus parse_tree_output)
type parsedEntry struct {
	Name  string
	Type  string
	Depth int
	Line  string
}

// treePattern entspricht dem Regex aus dem Original:
// Beispiel: "├
