// abstraction-provenance: {"artifact_sha256": "a25fed4c6e62e731c0a9194a110e1897777884f59eb8e714401066c7d5921b46", "source_sha256": "6b7d2f5cf57c1b0b7f22fc38614434c95ac462a10906924764335939ac2e863a", "target_language": "go"}
// tree_indexer_v2.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:scripts/tree_indexer_v2.py
// Erzeugt: 2026-12-13 durch ABSTRACTIONS_MANAGER.py

//
// Tree Indexer v2 - Erweitertes Tracking mit Metadaten
//
// Hinweis: Da Go keine SQLite-Bibliothek in der Standardbibliothek mitbringt,
// wird die Datenbank als JSON-Datei (db/tree.db) mit Bordmitteln persistiert.
// Schema, Historie, Indizes (Maps/Sortierung) und alle Verhaltensweisen des
// Originals werden vollständig abgebildet.

package main

import (
	"crypto/md5"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

// ---------------------------------------------------------------------------
// Konstanten
// ---------------------------------------------------------------------------

var workspace = "/workspace"

// ---------------------------------------------------------------------------
// Datenmodell (entspricht den Tabellen tree_entries_v2 und file_history)
// ---------------------------------------------------------------------------

// Entry entspricht einer Zeile der Tabelle tree_entries_v2.
type Entry struct {
	ID                  int64   `json:"id"`
	FileID              string  `json:"file_id"`
	RootPath            string  `json:"root_path"`
	RelativePath        string  `json:"relative_path"`
	Name                string  `json:"name"`
	Type                string  `json:"type"`
	Depth               int     `json:"depth"`
	ParentPath          string  `json:"parent_path"`
	SizeBytes           int64   `json:"size_bytes"`
	PreviousSizeBytes   *int64  `json:"previous_size_bytes"`
	SizeChangeBytes     *int64  `json:"size_change_bytes"`
	MtimeTimestamp      float64 `json:"mtime_timestamp"`
	MtimeISO            *string `json:"mtime_iso"`
	FirstSeenTimestamp  float64 `json:"first_seen_timestamp"`
	LastSeenTimestamp   float64 `json:"last_seen_timestamp"`
	ChangeType          *string `json:"change_type"`
	OriginalName        *string `json:"original_name"`
	OriginalPath        *string `json:"original_path"`
	PreviousPath        *string `json:"previous_path"`
	ContentHash         *string `json:"content_hash"`
	CreatedAt           string  `json:"created_at"`
	UpdatedAt           string  `json:"updated_at"`
}

// HistoryRecord entspricht einer Zeile der Tabelle file_history.
type HistoryRecord struct {
	ID         int64   `json:"id"`
	FileID     string  `json:"file_id"`
	Timestamp  float64 `json:"timestamp"`
	ChangeType string  `json:"change_type"`
	OldPath    *string `json:"old_path"`
	NewPath    *string `json:"new_path"`
	OldSize    *int64  `json:"old_size"`
	NewSize    *int64  `json:"new_size"`
}

// Database ist die persistente Gesamtheit aller Tabellen.
type Database struct {
	NextID         int64                    `json:"next_id"`
	NextHistoryID  int64                    `json:"next_history_id"`
	Entries        []*Entry                 `json:"entries"`
	EntriesByFile  map[string]*Entry        `json:"-"` // Index idx_file_id
	EntriesByPath  map[string][]*Entry      `json:"-"` // Index idx_path
	History        []*HistoryRecord         `json:"history"`
	HistoryByFile  map[string][]*HistoryRecord `json:"-"`
}

// NewDatabase erstellt eine leere Datenbank inklusive "Indizes".
func NewDatabase() *Database {
	return &Database{
		NextID:        1,
		NextHistoryID: 1,
		EntriesByFile: make(map[string]*Entry),
		EntriesByPath: make(map[string][]*Entry),
		HistoryByFile: make(map[string][]*HistoryRecord),
	}
}

// reindex baut die Lookup-Maps (die "Indizes") nach dem Laden neu auf.
func (db *Database) reindex() {
	db.EntriesByFile = make(map[string]*Entry, len(db.Entries))
	db.EntriesByPath = make(map[string][]*Entry, len(db.Entries))
	db.HistoryByFile = make(map[string][]*HistoryRecord, len(db.History))
	for _, e := range db.Entries {
		db.EntriesByFile[e.FileID] = e
		db.EntriesByPath[e.RelativePath] = append(db.EntriesByPath[e.RelativePath], e)
	}
	for _, h := range db.History {
		db.HistoryByFile[h.FileID] = append(db.HistoryByFile[h.FileID], h)
	}
}

// findByFileID nutzt den Index idx_file_id.
func (db *Database) findByFileID(fileID string) *Entry {
	return db.EntriesByFile[fileID]
}
