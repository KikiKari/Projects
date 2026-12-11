// abstraction-provenance: {"artifact_sha256": "c65b4e34988e74136268da6fc6e149003d6e2ea24840ff29944faa5aacd7194e", "source_sha256": "6dcc2c07911eedad64d93e999a1605091bebc0ed6eadad479df838626620545d", "target_language": "go"}
// sync_agent_cron.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_cron.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_cron.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

//usr/bin/env go run "$0" "$@"; exit $?

// ClawHub ↔ Git Sync Agent - Cron Version mit Dry-Run + Auto-Sync
//
// Ersetzt sync_agent_cron.py; die dort importierten Funktionen aus
// sync_clawhub_git (sync_to_git, sync_to_clawhub, log, validate_skill) sind
// hier als Go-Funktionen enthalten, logFunc spielt die überschriebene
// log-Funktion des Moduls.
package main

import (
	"encoding/json"
	"fmt"
	"io"
	"math"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

const (
	clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
	gitDir     = "/home/openclaw/.openclaw/workspace/git/skills"
	logFile    = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"
	stateFile  = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
)

// logFunc entspricht dem Überschreiben von sync_clawub_git.log durch write_to_log.
var logFunc = func(message string) { writeToLog(message) }

// Änderung eines Skills mit Zeitunterschied in Sekunden.
type SkillDiff struct {
	Skill string  `json:"skill"`
	Diff  float64 `json:"diff"`
}

// Ergebnis des Dry-Runs.
type ChangesDetected struct {
	NewInClawhub []string    `json:"new_in_clawhub"`
	NewInGit     []string    `json:"new_in_git"`
	ClawhubNewer []SkillDiff `json:"clawhub_newer"`
	GitNewer     []SkillDiff `json:"git_newer"`
	Synced       []string    `json:"synced"`
}

// Zusammenfassung der echten Synchronisation.
type SyncResults struct {
	SyncedToGit     []string `json:"synced_to_git"`
	SyncedToClawhub []string `json:"synced_to_clawhub"`
	UpToDate        []string `json:"up_to_date"`
	Errors          []string `json:"errors"`
}

// Eintrag des Zustands-JSON, Reihenfolge wie im Original.
type State struct {
	LastRun         string       `json:"last_run"`
	Results         SyncResults  `json:"results"`
	ChangesDetected ChangesCount `json:"changes_detected"`
}

type ChangesCount struct {
	NewInClawhub int `json:"new_in_clawhub"`
	NewInGit     int `json:"new_in_git"`
	ClawhubNewer int `json:"clawhub_newer"`
	GitNewer     int `json:"git_newer"`
	Synced       int `json:"synced"`
}

func writeToLog(message string, level ...string) {
	lvl := "INFO"
	if len(level) > 0 {
		lvl = level[0]
	}
	timestamp := time.Now().Format("2006-01-02 15:04:05")
	entry := fmt.Sprintf("[%s] [%s] %s", timestamp, lvl, message)
	fmt.Println(entry)
	f, err := os.OpenFile(logFile, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0644)
	if err != nil {
		fmt.Fprintf(os.Stderr, "ERROR: Log-Datei %s nicht schreibbar: %v\n", logFile, err)
		os.Exit(1)
	}
	defer f.Close()
	if _, err := f.WriteString(entry + "\n"); err != nil {
		fmt.Fprintf(os.Stderr, "ERROR: Schreiben in %s fehlgeschlagen: %v\n", logFile, err)
		os.Exit(1)
	}
}

// Neueste Datei-mtime (Unix-Sekunden) im Verzeichnis, .git-Pfade ignoriert.
func fileMtime(path string) float64 {
	var maxMtime float64
	err := filepath.Walk(path, func(p string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		if strings.Contains(p, ".git") {
			if info.IsDir() {
				return filepath.SkipDir
			}
			return nil
		}
		if info.IsDir() {
			return nil
		}
		m := float64(info.ModTime().UnixNano()) / 1e9
		if m > maxMtime {
			maxMtime = m
		}
		return nil
	})
	if err != nil {
		return 0
	}
	return maxMtime
}

// Skill-Namen (Verzeichnisse ohne führenden Punkt)
