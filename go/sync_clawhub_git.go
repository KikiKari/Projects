// abstraction-provenance: {"artifact_sha256": "20bc0f61a7672cdb1bbf57b40683a196af07095cb84586a4c7320128b4bdbd74", "source_sha256": "61022646f18bff569b8abac746e220ff7bb0333624b5b9fe62e2210671ee2acc", "target_language": "go"}
// sync_clawhub_git.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:scripts/sync_clawhub_git.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"crypto/sha256"
	"flag"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"time"
)

const (
	clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
	gitDir     = "/home/openclaw/.openclaw/workspace/git/skills"
	backupDir  = "/home/openclaw/.openclaw/workspace/backups/sync"
	logFile    = "/home/openclaw/.openclaw/workspace/logs/sync-agent.log"
)

func logMessage(message, level string) {
	entry := fmt.Sprintf("[%s] [%s] %s", time.Now().Format("2006-01-02 15:04:05"), level, message)
	fmt.Println(entry)

	f, err := os.OpenFile(logFile, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0666)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		return
	}
	defer f.Close()
	if _, err := fmt.Fprintln(f, entry); err != nil {
		fmt.Fprintln(os.Stderr, err)
	}
}

func validateSkill(skillDir string) bool {
	if _, err := os.Stat(filepath.Join(skillDir, "SKILL.md")); err != nil {
		logMessage(fmt.Sprintf("Validation failed: %s missing SKILL.md", filepath.Base(skillDir)), "ERROR")
		return false
	}
	return true
}

func copyTree(source, target string, ignoreGit bool) error {
	info, err := os.Stat(source)
	if err != nil {
		return err
	}

	if !info.IsDir() {
		return copyFile(source, target, info)
	}

	if err := os.MkdirAll(target, info.Mode().Perm()); err != nil {
		return err
	}

	entries, err := os.ReadDir(source)
	if err != nil {
		return err
	}
	for _, entry := range entries {
		if ignoreGit && entry.Name() == ".git" {
			continue
		}
		if err := copyTree(filepath.Join(source, entry.Name()), filepath.Join(target, entry.Name()), ignoreGit); err != nil {
			return err
		}
	}

	if err := os.Chmod(target, info.Mode().Perm()); err != nil {
		return err
	}
	return os.Chtimes(target, info.ModTime(), info.ModTime())
}

func copyFile(source, target string, info fs.FileInfo) error {
	in, err := os.Open(source)
	if err != nil {
		return err
	}
	defer in.Close()

	if err := os.MkdirAll(filepath.Dir(target), 0777); err != nil {
		return err
	}
	out, err := os.OpenFile(target, os.O_CREATE|os.O_TRUNC|os.O_WRONLY, info.Mode().Perm())
	if err != nil {
		return err
	}
	_, copyErr := io.Copy(out, in)
	closeErr := out.Close()
	if copyErr != nil {
		return copyErr
	}
	if closeErr != nil {
		return closeErr
	}
	if err := os.Chmod(target, info.Mode().Perm()); err != nil {
		return err
	}
	return os.Chtimes(target, info.ModTime(), info.ModTime())
}

func createBackup(source, skillName string) bool {
	timestamp := time.Now().Format("20060102_150405")
	backupPath := filepath.Join(backupDir, skillName+"_"+timestamp)

	if _, err := os.Stat(backupPath); err == nil {
		if err := os.RemoveAll(backupPath); err != nil {
			logMessage(fmt.Sprintf("Failed to remove existing backup %s: %v", backupPath, err), "ERROR")
			return false
		}
		logMessage(fmt.Sprintf("Removed existing backup: %s", backupPath), "INFO")
	}

	if err := copyTree(source, backupPath, false); err != nil {
		logMessage(fmt.Sprintf("Backup failed: %v", err), "ERROR")
		return false
	}
	logMessage(fmt.Sprintf("Backup created: %s", backupPath), "INFO")
	return true
}

func getFileHash(filePath string) (string, error) {
	f, err := os.Open(filePath)
	if err != nil {
		return "", err
	}
	defer f.Close()

	hash := sha256.New()
	if _, err := io.CopyBuffer(hash, f, make([]byte, 4096)); err != nil {
		return "", err
	}
	return fmt.Sprintf("%x", hash.Sum(nil)), nil
}

func fileExists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}

func findChanges(source, target string) ([]string, error) {
	changes := []string{}
	err := filepath.WalkDir(source, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			// os.walk ignores directory traversal errors when no error handler is set.
			return nil
		}
		if entry.IsDir() {
			return nil
		}

		relPath, err := filepath.Rel(source, filepath.Dir(path))
		if err != nil {
			return err
		}
		displayPath := relPath + "/" + entry.Name()
		targetFile := filepath.Join(target, relPath, entry.Name())

		if !fileExists(targetFile) {
			changes = append(changes, "ADD "+displayPath)
			return nil
		}

		sourceHash, err := getFileHash(path)
		if err != nil {
			return err
		}
		targetHash, err := getFileHash(targetFile)
		if err != nil {
			return err
		}
		if sourceHash != targetHash {
			changes = append(changes, "UPDATE "+displayPath)
		}
		return nil
	})
	return changes, err
}

func syncSkills(skillName string, dryRun bool, sourceDir, targetDir string) bool {
	source := filepath.Join(sourceDir, skillName)
	target := filepath.Join(targetDir, skillName)

	if !validateSkill(source) {
		return false
	}

	if !dryRun && fileExists(target) {
		createBackup(target, skillName)
	}

	changes, err := findChanges(source, target)
	if err != nil {
		logMessage(fmt.Sprintf("Sync failed: %v", err), "ERROR")
		return false
	}

	if dryRun {
		logMessage(fmt.Sprintf("DRY-RUN: %s - %d changes", skillName, len(changes)), "INFO")
		for _, change := range changes {
			logMessage("  "+change, "INFO")
		}
		return true
	}

	logMessage(fmt.Sprintf("SYNC: %s - Applying %d changes", skillName, len(changes)), "INFO")
	if err := copyTree(source, target, true); err != nil {
		logMessage(fmt.Sprintf("Sync failed: %v", err), "ERROR")
		return false
	}
	logMessage(fmt.Sprintf("SYNC: %s - Complete", skillName), "INFO")
	return true
}

func main() {
	if err := os.MkdirAll(gitDir, 0777); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	if err := os.MkdirAll(backupDir, 0777); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	if err := os.MkdirAll(filepath.Dir(logFile), 0777); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	skill := flag.String("skill", "", "Skill name")
	direction := flag.String("direction", "", "Sync direction: to-git or to-clawhub")
	dryRun := flag.Bool("dry-run", false, "Nur Änderungen anzeigen")
	_ = flag.Bool("force", false, "Ohne Backup")
	flag.Usage = func() {
		fmt.Fprintf(flag.CommandLine.Output(), "Bidirektionaler Sync ClawHub ↔ Git\n\n")
		flag.PrintDefaults()
	}
	flag.Parse()

	if *skill == "" || *direction == "" {
		flag.Usage()
		os.Exit(2)
	}
	if *direction != "to-git" && *direction != "to-clawhub" {
		fmt.Fprintf(os.Stderr, "invalid choice: %q (choose from 'to-git', 'to-clawhub')\n", *direction)
		os.Exit(2)
	}

	logMessage(fmt.Sprintf("Starting sync: %s (%s)", *skill, *direction), "INFO")

	var success bool
	if *direction == "to-git" {
		success = syncSkills(*skill, *dryRun, clawhubDir, gitDir)
	} else {
		success = syncSkills(*skill, *dryRun, gitDir, clawhubDir)
	}

	if !success {
		logMessage("Sync failed", "ERROR")
		os.Exit(1)
	}
	logMessage("Sync completed", "INFO")
}

var _ = strings.Builder{}
