// abstraction-provenance: {"artifact_sha256": "a1d2bdf6b48310dcf52581f55f4213222aad01e0755b3c32074ac28b31c22502", "source_sha256": "b3927e58f98ddf4adc441f19026148878d720c096648cfaa83a51fcf8872356a", "target_language": "go"}
// tree_indexer_v2.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-24 durch ABSTRACTIONS_MANAGER.py

//#!/usr/bin/env go run
package main

import (
	"crypto/md5"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"time"

	_ "modernc.org/sqlite"
)

const workspace = "/home/openclaw/.openclaw/workspace"
const dbDir = workspace + "/db"

type TreeIndexerV2 struct {
	dbPath string
}

type Entry struct {
	FileID         string
	RootPath       string
	RelativePath   string
	Name           string
	Type           string
	Depth          int
	ParentPath     string
	SizeBytes      int64
	MtimeTimestamp float64
	MtimeISO       any
}

func NewTreeIndexerV2() *TreeIndexerV2 {
	return &TreeIndexerV2{dbPath: filepath.Join(dbDir, "tree.db")}
}

func (t *TreeIndexerV2) connect() (*sql.DB, error) {
	return sql.Open("sqlite", t.dbPath)
}

func (t *TreeIndexerV2) initSchemaV2() error {
	conn, err := t.connect()
	if err != nil {
		return err
	}
	defer conn.Close()

	statements := []string{
		`CREATE TABLE IF NOT EXISTS tree_entries_v2 (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			file_id TEXT UNIQUE,
			root_path TEXT NOT NULL,
			relative_path TEXT NOT NULL,
			name TEXT NOT NULL,
			type TEXT CHECK(type IN ('file', 'directory', 'symlink')),
			depth INTEGER,
			parent_path TEXT,
			size_bytes INTEGER,
			previous_size_bytes INTEGER,
			size_change_bytes INTEGER,
			mtime_timestamp REAL,
			mtime_iso TEXT,
			first_seen_timestamp REAL,
			last_seen_timestamp REAL,
			change_type TEXT CHECK(change_type IN ('NEW', 'MODIFIED', 'MOVED', 'RENAMED', 'UNCHANGED', 'DELETED')),
			original_name TEXT,
			original_path TEXT,
			previous_path TEXT,
			content_hash TEXT,
			created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
			updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
		)`,
		`CREATE TABLE IF NOT EXISTS file_history (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			file_id TEXT NOT NULL,
			timestamp REAL NOT NULL,
			change_type TEXT NOT NULL,
			old_path TEXT,
			new_path TEXT,
			old_size INTEGER,
			new_size INTEGER,
			FOREIGN KEY (file_id) REFERENCES tree_entries_v2(file_id)
		)`,
		`CREATE INDEX IF NOT EXISTS idx_file_id ON tree_entries_v2(file_id)`,
		`CREATE INDEX IF NOT EXISTS idx_path ON tree_entries_v2(relative_path)`,
		`CREATE INDEX IF NOT EXISTS idx_mtime ON tree_entries_v2(mtime_timestamp)`,
		`CREATE INDEX IF NOT EXISTS idx_change_type ON tree_entries_v2(change_type)`,
	}

	for _, statement := range statements {
		if _, err := conn.Exec(statement); err != nil {
			return err
		}
	}

	fmt.Println("✅ tree.db Schema v2 erstellt/aktualisiert")
	return nil
}

func fileID(relativePath string) string {
	sum := md5.Sum([]byte(relativePath))
	return hex.EncodeToString(sum[:])[:16]
}

func metadata(path string) (int64, float64, any) {
	info, err := os.Stat(path)
	if err != nil {
		return 0, 0, nil
	}
	mtime := info.ModTime()
	seconds := float64(mtime.UnixNano()) / 1e9
	microseconds := mtime.Truncate(time.Microsecond)
	iso := microseconds.Format("2006-01-02T15:04:05.999999")
	return info.Size(), seconds, iso
}

func (t *TreeIndexerV2) scanDirectoryDetailed(rootPath string, maxDepth int) ([]Entry, error) {
	root, err := filepath.Abs(rootPath)
	if err != nil {
		return nil, err
	}

	var entries []Entry
	err = filepath.WalkDir(root, func(path string, d fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return nil
		}
		if path == root {
			return nil
		}

		relativePath, err := filepath.Rel(root, path)
		if err != nil {
			return nil
		}
		depth := len(strings.Split(relativePath, string(os.PathSeparator)))
		if depth > maxDepth {
			return nil
		}

		size, mtime, mtimeISO := metadata(path)
		entryType := "file"
		if info, err := os.Stat(path); err == nil && info.IsDir() {
			entryType = "directory"
		} else if info, err := os.Lstat(path); err == nil && info.Mode()&os.ModeSymlink != 0 {
			entryType = "symlink"
		}

		parent := filepath.Dir(relativePath)
		if parent == "." {
			parent = ""
		}

		entries = append(entries, Entry{
			FileID:         fileID(relativePath),
			RootPath:       rootPath,
			RelativePath:   relativePath,
			Name:           filepath.Base(path),
			Type:           entryType,
			Depth:          depth,
			ParentPath:     parent,
			SizeBytes:      size,
			MtimeTimestamp: mtime,
			MtimeISO:       mtimeISO,
		})
		return nil
	})
	return entries, err
}

func intValue(value any) int64 {
	if value == nil {
		return 0
	}
	switch v := value.(type) {
	case int64:
		return v
	case float64:
		return int64(v)
	case []byte:
		var n int64
		fmt.Sscan(string(v), &n)
		return n
	case string:
		var n int64
		fmt.Sscan(v, &n)
		return n
	}
	return 0
}

func floatValue(value any) float64 {
	if value == nil {
		return 0
	}
	switch v := value.(type) {
	case float64:
		return v
	case int64:
		return float64(v)
	case []byte:
		var n float64
		fmt.Sscan(string(v), &n)
		return n
	case string:
		var n float64
		fmt.Sscan(v, &n)
		return n
	}
	return 0
}

func (t *TreeIndexerV2) updateDatabase(entries []Entry) (map[string]int, error) {
	conn, err := t.connect()
	if err != nil {
		return nil, err
	}
	defer conn.Close()

	nowTimestamp := float64(time.Now().UnixNano()) / 1e9
	if _, err := conn.Exec(`UPDATE tree_entries_v2 SET change_type = NULL`); err != nil {
		return nil, err
	}

	stats := map[string]int{"new": 0, "modified": 0, "unchanged": 0, "moved": 0}

	for _, entry := range entries {
		var oldMtime any
		var oldSize any
		var oldPath string
		err := conn.QueryRow(
			`SELECT mtime_timestamp, size_bytes, relative_path FROM tree_entries_v2 WHERE file_id = ?`,
			entry.FileID,
		).Scan(&oldMtime, &oldSize, &oldPath)

		if err == nil {
			oldSizeValue := intValue(oldSize)
			sizeChange := entry.SizeBytes - oldSizeValue

			changeType := "UNCHANGED"
			switch {
			case oldPath != entry.RelativePath:
				changeType = "MOVED"
				stats["moved"]++
			case floatValue(oldMtime) != entry.MtimeTimestamp || oldSizeValue != entry.SizeBytes:
				changeType = "MODIFIED"
				stats["modified"]++
			default:
				stats["unchanged"]++
			}

			var previousPath, originalPath any
			if changeType == "MOVED" {
				previousPath, originalPath = oldPath, oldPath
			}

			_, err = conn.Exec(`UPDATE tree_entries_v2 SET
				size_bytes = ?, previous_size_bytes = ?, size_change_bytes = ?,
				mtime_timestamp = ?, mtime_iso = ?, last_seen_timestamp = ?,
				change_type = ?, previous_path = ?,
				original_path = COALESCE(original_path, ?),
				updated_at = CURRENT_TIMESTAMP
				WHERE file_id = ?`,
				entry.SizeBytes, oldSizeValue, sizeChange,
				entry.MtimeTimestamp, entry.MtimeISO, nowTimestamp,
				changeType, previousPath, originalPath, entry.FileID,
			)
			if err != nil {
				return nil, err
			}

			if changeType == "MODIFIED" || changeType == "MOVED" {
				if _, err := conn.Exec(`INSERT INTO file_history
					(file_id, timestamp, change_type, old_path, new_path, old_size, new_size)
					VALUES (?, ?, ?, ?, ?, ?, ?)`,
					entry.FileID, nowTimestamp, changeType, oldPath,
					entry.RelativePath, oldSizeValue, entry.SizeBytes,
				); err != nil {
					return nil, err
				}
			}
			continue
		}
		if err != sql.ErrNoRows {
			return nil, err
		}

		stats["new"]++
		_, err = conn.Exec(`INSERT INTO tree_entries_v2
			(file_id, root_path, relative_path, name, type, depth, parent_path,
			 size_bytes, previous_size_bytes, size_change_bytes,
			 mtime_timestamp, mtime_iso, first_seen_timestamp, last_seen_timestamp,
			 change_type, content_hash)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
			entry.FileID, entry.RootPath, entry.RelativePath, entry.Name,
			entry.Type, entry.Depth, entry.ParentPath,
			entry.SizeBytes, entry.SizeBytes, 0,
			entry.MtimeTimestamp, entry.MtimeISO, nowTimestamp, nowTimestamp,
			"NEW", nil,
		)
		if err != nil {
			return nil, err
		}
	}

	rows, err := conn.Query(`SELECT file_id FROM tree_entries_v2
		WHERE change_type IS NULL OR last_seen_timestamp < ?`, nowTimestamp-3600)
	if err != nil {
		return nil, err
	}
	var deletedIDs []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			rows.Close()
			return nil, err
		}
		deletedIDs = append(deletedIDs, id)
	}
	if err := rows.Err(); err != nil {
		rows.Close()
		return nil, err
	}
	rows.Close()

	for _, id := range deletedIDs {
		if _, err := conn.Exec(`UPDATE tree_entries_v2
			SET change_type = 'DELETED', updated_at = CURRENT_TIMESTAMP WHERE file_id = ?`, id); err != nil {
			return nil, err
		}
	}
	stats["deleted"] = len(deletedIDs)

	if err := conn.Close(); err != nil {
		return nil, err
	}
	return stats, nil
}

func (t *TreeIndexerV2) exportChanges(sinceHours int) (string, error) {
	conn, err := t.connect()
	if err != nil {
		return "", err
	}
	defer conn.Close()

	since := float64(time.Now().UnixNano())/1e9 - float64(sinceHours*3600)
	rows, err := conn.Query(`SELECT * FROM tree_entries_v2
		WHERE change_type IN ('NEW', 'MODIFIED', 'MOVED', 'DELETED')
		AND last_seen_timestamp > ?
		ORDER BY last_seen_timestamp DESC`, since)
	if err != nil {
		return "", err
	}
	defer rows.Close()

	columns, err := rows.Columns()
	if err != nil {
		return "", err
	}

	var changes []map[string]any
	for rows.Next() {
		values := make([]any, len(columns))
		destinations := make([]any, len(columns))
		for i := range values {
			destinations[i] = &values[i]
		}
		if err := rows.Scan(destinations...); err != nil {
			return "", err
		}

		record := make(map[string]any, len(columns))
		for i, column := range columns {
			switch value := values[i].(type) {
			case []byte:
				record[column] = string(value)
			default:
				record[column] = value
			}
		}
		changes = append(changes, record)
	}
	if err := rows.Err(); err != nil {
		return "", err
	}

	exportFile := filepath.Join(workspace, fmt.Sprintf("tree_changes_last_%dh.json", sinceHours))
	data, err := json.MarshalIndent(changes, "", "  ")
	if err != nil {
		return "", err
	}
	if err := os.WriteFile(exportFile, data, 0644); err != nil {
		return "", err
	}

	fmt.Printf("✅ Änderungen exportiert: %s (%d Einträge)\n", exportFile, len(changes))
	return exportFile, nil
}

func run() error {
	fmt.Println(strings.Repeat("=", 60))
	fmt.Println("TREE INDEXER v2 - Erweitertes Tracking")
	fmt.Println(strings.Repeat("=", 60))

	indexer := NewTreeIndexerV2()
	if err := indexer.initSchemaV2(); err != nil {
		return err
	}

	fmt.Println("\n--- Scanning Workspace ---")
	entries, err := indexer.scanDirectoryDetailed("/home/openclaw/.openclaw/workspace/", 8)
	if err != nil {
		return err
	}
	fmt.Printf("Gefunden: %d Einträge\n", len(entries))

	fmt.Println("\n--- Aktualisiere Datenbank ---")
	stats, err := indexer.updateDatabase(entries)
	if err != nil {
		return err
	}
	fmt.Println("Statistiken:")
	fmt.Printf("  NEU:        %d\n", stats["new"])
	fmt.Printf("  MODIFIED:   %d\n", stats["modified"])
	fmt.Printf("  MOVED:      %d\n", stats["moved"])
	fmt.Printf("  UNCHANGED:  %d\n", stats["unchanged"])
	fmt.Printf("  DELETED:    %d\n", stats["deleted"])

	fmt.Println("\n--- Exportiere Änderungen (24h) ---")
	if _, err := indexer.exportChanges(24); err != nil {
		return err
	}

	fmt.Println("\n" + strings.Repeat("=", 60))
	fmt.Println("TREE INDEXING ABGESCHLOSSEN")
	fmt.Println(strings.Repeat("=", 60))
	return nil
}

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
