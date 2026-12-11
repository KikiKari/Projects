// abstraction-provenance: {"artifact_sha256": "48281c5a9ba80cf962e93bd860745bae912d6a8b468b986db1dbf0726d3401bf", "source_sha256": "7012bf54a442a99950a2c73407058fd2f7330b956a58bc3b2698e87ee308dec9", "target_language": "go"}
// sync_agent_run.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:scripts/sync_agent_run.py
// auch in: OpenClaw@gateway2:scripts/sync_agent_run.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

//usr/bin/env go run "$0" "$@"; exit
package main

import (
	"encoding/json"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

// ClawHub ↔ Git Sync Agent - Produktionslauf
// Äquivalente der ursprünglich importierten Helferfunktionen aus
// sync_clawhub_git.py, hier mit Bordmitteln von Go umgesetzt.

const (
	clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
	gitDir     = "/home/openclaw/.openclaw/workspace/git/skills"
	stateFile  = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
)

// log schreibt eine zeitstempelnde, level-kodierte Meldung (Default-Level: INFO).
func log(msg string, level ...string) {
	lvl := "INFO"
	if len(level) > 0 {
		lvl = level[0]
	}
	fmt.Printf("%s [%s] %s\n", time.Now().Format("2006-01-02 15:04:05"), lvl, msg)
}

// gitCommand führt git im übergebenen Verzeichnis aus; Ausgaben werden
// unterdrückt (entspricht `... 2>/dev/null`), Fehler wie im Original ignoriert.
func gitCommand(dir string, args ...string) {
	cmd := exec.Command("git", args...)
	cmd.Dir = dir
	cmd.Stdout = nil
	cmd.Stderr = nil
	_ = cmd.Run()
}

// syncDir spiegelt den Verzeichnisbaum src nach dst (reguläre Dateien,
// keine `.git`-Anteile). Liefert true bei Erfolg.
func syncDir(src, dst string, dryRun bool) bool {
	if _, err := os.Stat(src); err != nil {
		return false
	}
	_ = dryRun // Dry-Run wird im Aufrufpfad nie mit true benutzt
	err := filepath.Walk(src, func(p string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		rel, rerr := filepath.Rel(src, p)
		if rerr != nil {
			return rerr
		}
		if info.IsDir() {
			if info.Name() == ".git" {
				return filepath.SkipDir
			}
			if rel != "." {
				return os.MkdirAll(filepath.Join(dst, rel), 0755)
			}
			return os.MkdirAll(dst, 0755)
		}
		target := filepath.Join(dst, rel)
		if err := copyFile(p, target); err != nil {
			return err
		}
		return nil
	})
	return err == nil
}

// copyFile kopiert eine Datei inklusive Zugriffsrechten.
func copyFile(src, dst string) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	info, err := in.Stat()
	if err != nil {
		return err
	}
	out, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, info.Mode())
	if err != nil {
		return err
	}
	if _, err = io.Copy(out, in); err != nil {
		out.Close()
		return err
	}
	return out.Close()
}

// syncToGit überträgt einen Skill von ClawHub nach Git.
func syncToGit(skill string, dryRun bool) bool {
	return syncDir(filepath.Join(clawhubDir, skill), filepath.Join(gitDir, skill), dryRun)
}

// syncToClawhub überträgt einen Skill von Git nach ClawHub.
func syncToClawhub(skill string, dryRun bool) bool {
	return syncDir(filepath.Join(gitDir, skill), filepath.Join(clawhubDir, skill), dryRun)
}

// validateSkill prüft, ob ein Skill-Verzeichnis existiert und Dateien enthält.
func validateSkill(path string) bool {
	info, err := os.Stat(path)
	if err != nil || !info.IsDir() {
		return false
	}
	found := false
	_ = filepath.Walk(path, func(p string, fi os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		if fi.IsDir() && fi.Name() == ".git" {
			return filepath.SkipDir
		}
		if !fi.IsDir() && !strings.HasPrefix(fi.Name(), ".") {
			found = true
		}
		return nil
	})
	return found
}

// fileMTime liefert den neuesten Datei
