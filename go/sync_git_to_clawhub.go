// abstraction-provenance: {"artifact_sha256": "75ddcde1cee75a8d35f92955c4a4753044e1481cbb50523ad602c8c22eb847aa", "source_sha256": "6e59b459db4fb36ac761c1c0efd5b719de1cb0a62c0e628aa8274f5ef6a1056c", "target_language": "go"}
// sync_git_to_clawhub.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:scripts/sync_git_to_clawhub.py
// Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"io"
	"os"
	"path/filepath"
	"time"
)

const (
	gitPath     = "/home/openclaw/.openclaw/workspace/git"
	clawhubPath = "/home/openclaw/.openclaw/workspace/clawhub"
)

// log gibt eine Nachricht mit Zeitstempel aus.
func log(msg string) {
	fmt.Printf("[%s] %s\n", time.Now().Format("2006-01-02 15:04:05"), msg)
}

// syncToClawhub synchronisiert ein Repository von Git zu ClawHub.
func syncToClawhub(repo string, dryRun bool) error {
	src := filepath.Join(gitPath, repo)
	dst := filepath.Join(clawhubPath, repo)

	if dryRun {
		log(fmt.Sprintf("[dry-run] Wuerde %s nach %s synchronisieren", src, dst))
		return nil
	}

	if err := os.MkdirAll(dst, 0755); err != nil {
		return err
	}

	return copyDir(src, dst)
}

// copyDir kopiert ein Verzeichnis rekursiv.
func copyDir(src, dst string) error {
	return filepath.Walk(src, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		rel, err := filepath.Rel(src, path)
		if err != nil {
			return err
		}
		target := filepath.Join(dst, rel)
		if info.IsDir() {
			return os.MkdirAll(target, info.Mode())
		}
		return copyFile(path, target, info.Mode())
	})
}

// copyFile kopiert eine einzelne Datei.
func copyFile(src, dst string, mode os.FileMode) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()

	out, err := os.OpenFile(dst, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, mode)
	if err != nil {
		return err
	}
	defer out.Close()

	_, err = io.Copy(out, in)
	return err
}

func main() {
	// Nur aktive Skill-Repositories synchronisieren.
	gitRepos := []string{
		"sub-agents-utils",
		"multi-nodes-utils",
	}

	// Pruefen, ob in git/
	for _, repo := range gitRepos {
		if _, err := os.Stat(filepath.Join(gitPath, repo)); err == nil {
			log(fmt.Sprintf("Syncing %s from Git to ClawHub...", repo))
			if err := syncToClawhub(repo, false); err != nil {
				log(fmt.Sprintf("Fehler beim Synchronisieren von %s: %v", repo, err))
				continue
			}
			log(fmt.Sprintf("✅ %s synced to ClawHub", repo))
		}
	}
}
