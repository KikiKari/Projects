// abstraction-provenance: {"artifact_sha256": "2ea4e56b40e1b66d7a8e7eda1d9acce05220f92f3a05c5ce6fd704bcc9dfbf16", "source_sha256": "be15cd76b4061ca27fcb2bd887b2f5b61a487b9a9289549a5015cc720adf6e9e", "target_language": "go"}
// update_docs_db.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bytes"
	"crypto/md5"
	"database/sql"
	"encoding/csv"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"time"
	"unicode/utf8"

	_ "github.com/mattn/go-sqlite3"
)

const workspace = "/workspace"

var dbPath = filepath.Join(workspace, "db", "docs.db")

type document struct {
	path        string
	contentHash string
	lastIndexed float64
	wordCount   int
}

func iterDocs() ([]string, error) {
	var docs []string

	err := filepath.WalkDir(workspace, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if path == workspace {
			return nil
		}

		rel, err := filepath.Rel(workspace, path)
		if err != nil {
			return err
		}
		for _, part := range strings.Split(rel, string(filepath.Separator)) {
			if part == "node_modules" || part == ".git" || part == "backups" {
				if entry.IsDir() {
					return filepath.SkipDir
				}
				return nil
			}
		}

		if entry.Type()&os.ModeSymlink != 0 || entry.IsDir() {
			return nil
		}
		if filepath.Ext(entry.Name()) != ".md" {
			return nil
		}

		info, err := entry.Info()
		if err != nil {
			return err
		}
		if info.Mode().IsRegular() {
			docs = append(docs, path)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return docs, nil
}

func fileHash(path string) (string, error) {
	file, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer file.Close()

	hash := md5.New()
	if _, err := io.CopyBuffer(hash, file, make([]byte, 8192)); err != nil {
		return "", err
	}
	return hex.EncodeToString(hash.Sum(nil)), nil
}

func wordCount(path string) int {
	data, err := os.ReadFile(path)
	if err != nil {
		return 0
	}

	var text strings.Builder
	for len(data) > 0 {
		r, size := utf8.DecodeRune(data)
		if r == utf8.RuneError && size == 1 {
			data = data[1:]
			continue
		}
		text.WriteRune(r)
		data = data[size:]
	}
	return len(strings.Fields(text.String()))
}

func buildRows() ([]document, error) {
	paths, err := iterDocs()
	if err != nil {
		return nil, err
	}

	indexed := float64(time.Now().UnixNano()) / 1e9
	rows := make([]document, 0, len(paths))
	for _, path := range paths {
		hash, err := fileHash(path)
		if err != nil {
			return nil, err
		}
		rel, err := filepath.Rel(workspace, path)
		if err != nil {
			return nil, err
		}
		rows = append(rows, document{
			path:        filepath.ToSlash(rel),
			contentHash: hash,
			lastIndexed: indexed,
			wordCount:   wordCount(path),
		})
	}
	return rows, nil
}

func ensureSchema(db *sql.DB) error {
	statements := []string{
		`CREATE TABLE IF NOT EXISTS documents (
			path TEXT PRIMARY KEY,
			content_hash TEXT,
			last_indexed REAL,
			word_count INTEGER
		)`,
		`CREATE TABLE IF NOT EXISTS tags (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			path TEXT,
			tag TEXT
		)`,
	}
	for _, statement := range statements {
		if _, err := db.Exec(statement); err != nil {
			return err
		}
	}
	return nil
}

func updateDatabase(rows []document) error {
	db, err := sql.Open("sqlite3", dbPath)
	if err != nil {
		return err
	}
	defer db.Close()

	if err := ensureSchema(db); err != nil {
		return err
	}

	tx, err := db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()

	if _, err := tx.Exec(`DELETE FROM documents`); err != nil {
		return err
	}

	stmt, err := tx.Prepare(`INSERT INTO documents (path, content_hash, last_indexed, word_count) VALUES (?, ?, ?, ?)`)
	if err != nil {
		return err
	}
	defer stmt.Close()

	for _, row := range rows {
		if _, err := stmt.Exec(row.path, row.contentHash, row.lastIndexed, row.wordCount); err != nil {
			return err
		}
	}
	return tx.Commit()
}

func sqliteValueString(value any) string {
	if value == nil {
		return ""
	}
	switch v := value.(type) {
	case []byte:
		return string(v)
	case string:
		return v
	case bool:
		if v {
			return "1"
		}
		return "0"
	default:
		return fmt.Sprint(v)
	}
}

func exportTable(table string) error {
	if table != "documents" && table != "tags" {
		return errors.New("invalid table name")
	}

	db, err := sql.Open("sqlite3", dbPath)
	if err != nil {
		return err
	}
	defer db.Close()

	rows, err := db.Query(`SELECT * FROM ` + table)
	if err != nil {
		return err
	}
	defer rows.Close()

	columns, err := rows.Columns()
	if err != nil {
		return err
	}

	data := make([]map[string]any, 0)
	csvRows := make([][]string, 0)
	for rows.Next() {
		values := make([]any, len(columns))
		dest := make([]any, len(columns))
		for i := range values {
			dest[i] = &values[i]
		}
		if err := rows.Scan(dest...); err != nil {
			return err
		}

		record := make(map[string]any, len(columns))
		csvRecord := make([]string, len(columns))
		for i, column := range columns {
			value := values[i]
			if b, ok := value.([]byte); ok {
				value = string(b)
			}
			record[column] = value
			csvRecord[i] = sqliteValueString(value)
		}
		data = append(data, record)
		csvRows = append(csvRows, csvRecord)
	}
	if err := rows.Err(); err != nil {
		return err
	}

	jsonPath := filepath.Join(workspace, "db_"+table+".json")
	var jsonBuffer bytes.Buffer
	encoder := json.NewEncoder(&jsonBuffer)
	encoder.SetIndent("", "  ")
	encoder.SetEscapeHTML(false)
	if err := encoder.Encode(data); err != nil {
		return err
	}
	jsonBytes := bytes.TrimSuffix(jsonBuffer.Bytes(), []byte("\n"))
	if err := os.WriteFile(jsonPath, jsonBytes, 0644); err != nil {
		return err
	}

	csvPath := filepath.Join(workspace, "db_"+table+".csv")
	csvFile, err := os.Create(csvPath)
	if err != nil {
		return err
	}
	writer := csv.NewWriter(csvFile)
	if len(csvRows) > 0 {
		if err := writer.Write(columns); err != nil {
			csvFile.Close()
			return err
		}
		for _, record := range csvRows {
			if err := writer.Write(record); err != nil {
				csvFile.Close()
				return err
			}
		}
	} else if err := writer.Write([]string{}); err != nil {
		csvFile.Close()
		return err
	}
	writer.Flush()
	if err := writer.Error(); err != nil {
		csvFile.Close()
		return err
	}
	return csvFile.Close()
}

func run() error {
	fmt.Println(strings.Repeat("=", 60))
	fmt.Println("DOCS.DB UPDATER")
	fmt.Println(strings.Repeat("=", 60))

	rows, err := buildRows()
	if err != nil {
		return err
	}
	fmt.Printf("Gefunden: %d Dokumente\n", len(rows))

	if err := updateDatabase(rows); err != nil {
		return err
	}
	fmt.Printf("✅ %d Dokumente in docs.db aktualisiert\n", len(rows))

	if err := exportTable("documents"); err != nil {
		return err
	}
	if err := exportTable("tags"); err != nil {
		return err
	}

	fmt.Println("✅ Exporte aktualisiert")
	fmt.Println()
	fmt.Println(strings.Repeat("=", 60))
	fmt.Println("DOCS.DB AKTUALISIERT")
	fmt.Println(strings.Repeat("=", 60))
	return nil
}

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
