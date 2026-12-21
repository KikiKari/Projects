// abstraction-provenance: {"artifact_sha256": "b591fcd9d93c0e931b1e033686bd5d8ea8178dc78771ab90cdb6d18e5f2f3572", "source_sha256": "4f1a200d00a9dbd2b5a27f5f10302d5ebe3400d1f678d6b707c20e14d270c616", "target_language": "go"}
// update_docs_db.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:scripts/update_docs_db.py
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"database/sql"
	"encoding/csv"
	"encoding/json"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"strings"
	"time"
	"unicode/utf8"

	_ "github.com/mattn/go-sqlite3"
)

const workspace = "/home/openclaw/.openclaw/workspace"

var dbPath = filepath.Join(workspace, "db", "docs.db")

type document struct {
	name        string
	path        string
	category    string
	description string
	docType     string
	hasSymlink  bool
	symlinkPath any
	lastUpdate  string
}

func globMarkdown(dir string) []string {
	matches, err := filepath.Glob(filepath.Join(dir, "*.md"))
	if err != nil {
		log.Fatal(err)
	}
	return matches
}

func scanDocumentations() []document {
	var docs []document

	for _, mdFile := range globMarkdown(workspace) {
		info, err := os.Lstat(mdFile)
		if err != nil {
			continue
		}
		if info.Mode()&os.ModeSymlink != 0 {
			continue
		}
		targetInfo, err := os.Stat(mdFile)
		if err != nil || !targetInfo.Mode().IsRegular() {
			continue
		}

		docs = append(docs, document{
			name:        filepath.Base(mdFile),
			path:        "/",
			category:    "main",
			description: getDescription(mdFile),
			docType:     "doc",
			hasSymlink:  false,
			symlinkPath: nil,
			lastUpdate:  getMtime(mdFile),
		})
	}

	websearchDir := filepath.Join(workspace, "websearch")
	if _, err := os.Stat(websearchDir); err == nil {
		for _, mdFile := range globMarkdown(websearchDir) {
			name := filepath.Base(mdFile)
			docType := "config"
			if strings.Contains(name, "GUIDE") {
				docType = "guide"
			}
			docs = append(docs, document{
				name:        name,
				path:        "websearch/",
				category:    "websearch",
				description: getDescription(mdFile),
				docType:     docType,
				hasSymlink:  true,
				symlinkPath: "websearch/" + name,
				lastUpdate:  getMtime(mdFile),
			})
		}
	}

	mcpDir := filepath.Join(workspace, "mcp")
	if _, err := os.Stat(mcpDir); err == nil {
		for _, mdFile := range globMarkdown(mcpDir) {
			name := filepath.Base(mdFile)
			info, err := os.Lstat(mdFile)
			isSymlink := err == nil && info.Mode()&os.ModeSymlink != 0

			var symlinkPath any
			docType := "guide"
			if isSymlink {
				target, err := os.Readlink(mdFile)
				if err == nil {
					symlinkPath = target
				}
				docType = "symlink"
			}

			docs = append(docs, document{
				name:        name,
				path:        "mcp/",
				category:    "mcp",
				description: getDescription(mdFile),
				docType:     docType,
				hasSymlink:  isSymlink,
				symlinkPath: symlinkPath,
				lastUpdate:  getMtime(mdFile),
			})
		}
	}

	docsDir := filepath.Join(workspace, "docs")
	if _, err := os.Stat(docsDir); err == nil {
		entries, err := os.ReadDir(docsDir)
		if err != nil {
			log.Fatal(err)
		}
		for _, entry := range entries {
			subdir := filepath.Join(docsDir, entry.Name())
			info, err := os.Stat(subdir)
			if err != nil || !info.IsDir() {
				continue
			}
			for _, mdFile := range globMarkdown(subdir) {
				docs = append(docs, document{
					name:        filepath.Base(mdFile),
					path:        "docs/" + entry.Name() + "/",
					category:    entry.Name(),
					description: getDescription(mdFile),
					docType:     "doc",
					hasSymlink:  false,
					symlinkPath: nil,
					lastUpdate:  getMtime(mdFile),
				})
			}
		}
	}

	for _, category := range []string{"cluster", "memory", "reports", "skills"} {
		catDir := filepath.Join(workspace, category)
		if _, err := os.Stat(catDir); err != nil {
			continue
		}
		for _, mdFile := range globMarkdown(catDir) {
			docs = append(docs, document{
				name:        filepath.Base(mdFile),
				path:        category + "/",
				category:    category,
				description: getDescription(mdFile),
				docType:     "doc",
				hasSymlink:  false,
				symlinkPath: nil,
				lastUpdate:  getMtime(mdFile),
			})
		}
	}

	return docs
}

func getDescription(mdFile string) string {
	data, err := os.ReadFile(mdFile)
	if err != nil {
		return "Dokumentation"
	}
	firstLine := string(data)
	if i := strings.IndexByte(firstLine, '\n'); i >= 0 {
		firstLine = firstLine[:i]
	}
	firstLine = strings.TrimSpace(firstLine)
	if strings.HasPrefix(firstLine, "#") {
		return strings.TrimSpace(strings.TrimLeft(firstLine, "#"))
	}

	if utf8.RuneCountInString(firstLine) > 50 {
		runes := []rune(firstLine)
		return string(runes[:50]) + "..."
	}
	return firstLine
}

func getMtime(mdFile string) string {
	info, err := os.Stat(mdFile)
	if err != nil {
		return "2026-04-18"
	}
	return info.ModTime().Local().Format("2006-01-02")
}

func updateDatabase(docs []document) int {
	conn, err := sql.Open("sqlite3", dbPath)
	if err != nil {
		log.Fatal(err)
	}
	defer conn.Close()

	if _, err := conn.Exec("DELETE FROM documents WHERE category != 'config'"); err != nil {
		log.Fatal(err)
	}

	inserted := 0
	for _, doc := range docs {
		_, err := conn.Exec(`
			INSERT INTO documents
			(name, path, category, description, type, has_symlink, symlink_path, last_update)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?)
		`, doc.name, doc.path, doc.category, doc.description, doc.docType, doc.hasSymlink, doc.symlinkPath, doc.lastUpdate)
		if err != nil {
			log.Fatal(err)
		}
		inserted++
	}
	return inserted
}

func exportAll() {
	conn, err := sql.Open("sqlite3", dbPath)
	if err != nil {
		log.Fatal(err)
	}
	defer conn.Close()

	for _, table := range []string{"documents", "skills", "symlinks"} {
		rows, err := conn.Query("SELECT * FROM " + table)
		if err != nil {
			log.Fatal(err)
		}

		columns, err := rows.Columns()
		if err != nil {
			rows.Close()
			log.Fatal(err)
		}

		var data []map[string]any
		var csvRows [][]string
		for rows.Next() {
			values := make([]any, len(columns))
			valuePointers := make([]any, len(columns))
			for i := range values {
				valuePointers[i] = &values[i]
			}
			if err := rows.Scan(valuePointers...); err != nil {
				rows.Close()
				log.Fatal(err)
			}

			record := make(map[string]any, len(columns))
			csvRecord := make([]string, len(columns))
			for i, column := range columns {
				value := values[i]
				if bytes, ok := value.([]byte); ok {
					value = string(bytes)
				}
				record[column] = value
				if value != nil {
					csvRecord[i] = fmt.Sprint(value)
				}
			}
			data = append(data, record)
			csvRows = append(csvRows, csvRecord)
		}
		if err := rows.Err(); err != nil {
			rows.Close()
			log.Fatal(err)
		}
		if err := rows.Close(); err != nil {
			log.Fatal(err)
		}

		jsonPath := filepath.Join(workspace, "db_"+table+".json")
		jsonFile, err := os.Create(jsonPath)
		if err != nil {
			log.Fatal(err)
		}
		encoder := json.NewEncoder(jsonFile)
		encoder.SetIndent("", "  ")
		if err := encoder.Encode(data); err != nil {
			jsonFile.Close()
			log.Fatal(err)
		}
		if err := jsonFile.Close(); err != nil {
			log.Fatal(err)
		}
		fmt.Printf("✅ %s\n", jsonPath)

		csvPath := filepath.Join(workspace, "db_"+table+".csv")
		csvFile, err := os.Create(csvPath)
		if err != nil {
			log.Fatal(err)
		}
		writer := csv.NewWriter(csvFile)
		if err := writer.Write(columns); err != nil {
			csvFile.Close()
			log.Fatal(err)
		}
		for _, record := range csvRows {
			if err := writer.Write(record); err != nil {
				csvFile.Close()
				log.Fatal(err)
			}
		}
		writer.Flush()
		if err := writer.Error(); err != nil {
			csvFile.Close()
			log.Fatal(err)
		}
		if err := csvFile.Close(); err != nil {
			log.Fatal(err)
		}
		fmt.Printf("✅ %s\n", csvPath)
	}
}

func main() {
	fmt.Println(strings.Repeat("=", 60))
	fmt.Println("DOCS.DB UPDATER")
	fmt.Println(strings.Repeat("=", 60))

	fmt.Println("\n--- Scanne Dokumentationen ---")
	docs := scanDocumentations()
	fmt.Printf("Gefunden: %d Dokumente\n", len(docs))

	fmt.Println("\n--- Aktualisiere docs.db ---")
	inserted := updateDatabase(docs)
	fmt.Printf("✅ %d Dokumente in docs.db aktualisiert\n", inserted)

	fmt.Println("\n--- Erstelle Exporte ---")
	exportAll()

	fmt.Println("\n" + strings.Repeat("=", 60))
	fmt.Println("DOCS.DB AKTUALISIERT")
	fmt.Println(strings.Repeat("=", 60))

	_ = time.Local
}
