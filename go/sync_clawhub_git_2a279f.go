// abstraction-provenance: {"artifact_sha256": "123a6349aaa8203bafbdd79409688e3b5e93f65c3c7bef6b9c8716f4fee0a9c8", "source_sha256": "2a279f44187e822afbb6a0af5593a2890c8e99b41f885f5d063355b6ea20b921", "target_language": "go"}
// sync_clawhub_git.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:scripts/sync_clawhub_git.py
// auch in: Projects@clawhub:clawhub/Skills/sync_clawhub_git.py
// Erzeugt: 2026-12-23 durch ABSTRACTIONS_MANAGER.py

//#!/usr/bin/env go run

package main

import (
	"crypto/sha256"
	"flag"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"time"
)

var (
	workspaceRoot string
	clawhubDir    string
	gitDir        string
	backupDir     string
	logFile       string
	ignoredNames  = map[string]bool{
		".git": true, ".clawhub": true, "node_modules": true,
		"__pycache__": true, ".pytest_cache": true,
	}
	reservedSkillNames = map[string]bool{
		"github-clones": true, "skills": true, "backups": true,
		".restore": true, "git": true, "Abstraktionen": true,
	}
)

func init() {
	_, sourceFile, _, ok := runtime.Caller(0)
	if !ok {
		sourceFile, _ = os.Executable()
	}
	absSource, err := filepath.Abs(sourceFile)
	if err != nil {
		absSource = sourceFile
	}
	workspaceRoot = filepath.Dir(filepath.Dir(absSource))
	clawhubDir = filepath.Join(workspaceRoot, "skills")
	gitDir = filepath.Join(workspaceRoot, "git", "skills")
	backupDir = filepath.Join(workspaceRoot, "backups", "sync")
	logFile = filepath.Join(workspaceRoot, "logs", "sync-agent.log")
}

func logMessage(message, level string) {
	entry := fmt.Sprintf("[%s] [%s] %s", time.Now().Format("2006-01-02 15:04:05"), level, message)
	fmt.Println(entry)

	f, err := os.OpenFile(logFile, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0666)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		return
	}
	_, err = fmt.Fprintln(f, entry)
	closeErr := f.Close()
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
	}
	if closeErr != nil {
		fmt.Fprintln(os.Stderr, closeErr)
	}
}

func setupDirectories() error {
	for _, dir := range []string{gitDir, backupDir, filepath.Dir(logFile)} {
		if err := os.MkdirAll(dir, 0777); err != nil {
			return err
		}
	}
	return nil
}

func validateSkill(skillDir string) bool {
	name := filepath.Base(skillDir)
	if reservedSkillNames[name] {
		logMessage(fmt.Sprintf("Validation failed: %s is reserved and must not be synced as a skill", name), "ERROR")
		return false
	}
	if _, err := os.Stat(filepath.Join(skillDir, "SKILL.md")); err != nil {
		logMessage(fmt.Sprintf("Validation failed: %s missing SKILL.md", name), "ERROR")
		return false
	}
	return true
}

func isIgnoredPath(path string) bool {
	for _, part := range strings.Split(filepath.ToSlash(path), "/") {
		if ignoredNames[part] {
			return true
		}
	}
	return filepath.Ext(path) == ".pyc"
}

func isGeneratedDuplicatePath(root, relPath string) bool {
	parts := strings.Split(filepath.ToSlash(relPath), "/")
	if len(parts) == 0 || parts[0] == "." || parts[0] == "" {
		return false
	}
	if parts[0] == filepath.Base(root) {
		return true
	}
	for i := 1; i < len(parts); i++ {
		if parts[i] == parts[i-1] {
			return true
		}
	}
	return false
}

type syncFile struct {
	path string
	rel  string
}

func iterSyncFiles(root string) ([]syncFile, error) {
	var result []syncFile

	err := filepath.WalkDir(root, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		rel, err := filepath.Rel(root, path)
		if err != nil {
			return err
		}

		if entry.IsDir() {
			if path == root {
				return nil
			}
			name := entry.Name()
			if ignoredNames[name] || strings.HasPrefix(name, "__pycache__") {
				return filepath.SkipDir
			}
			if isGeneratedDuplicatePath(root, rel) {
				return filepath.SkipDir
			}
			if isIgnoredPath(rel) {
				return filepath.SkipDir
			}
			return nil
		}

		name := entry.Name()
		if ignoredNames[name] || strings.HasSuffix(name, ".pyc") || isIgnoredPath(rel) {
			return nil
		}
		if isGeneratedDuplicatePath(root, rel) {
			return nil
		}
		if name == "SKILL.md" && rel != "SKILL.md" {
			return nil
		}

		info, err := os.Stat(path)
		if err != nil {
			return err
		}
		if !info.Mode().IsRegular() {
			return nil
		}
		result = append(result, syncFile{path: path, rel: rel})
		return nil
	})
	return result, err
}

func copyFile(src, dst string) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	info, err := in.Stat()
	if err != nil {
		in.Close()
		return err
	}

	if err := os.MkdirAll(filepath.Dir(dst), 0777); err != nil {
		in.Close()
		return err
	}
	out, err := os.OpenFile(dst, os.O_CREATE|os.O_TRUNC|os.O_WRONLY, info.Mode().Perm())
	if err != nil {
		in.Close()
		return err
	}
	_, copyErr := io.Copy(out, in)
	inErr := in.Close()
	outErr := out.Close()
	if copyErr != nil {
		return copyErr
	}
	if inErr != nil {
		return inErr
	}
	if outErr != nil {
		return outErr
	}
	if err := os.Chmod(dst, info.Mode().Perm()); err != nil {
		return err
	}
	return os.Chtimes(dst, info.ModTime(), info.ModTime())
}

func resetSyncTarget(target string) error {
	if err := os.MkdirAll(target, 0777); err != nil {
		return err
	}
	children, err := os.ReadDir(target)
	if err != nil {
		return err
	}
	for _, child := range children {
		if ignoredNames[child.Name()] {
			continue
		}
		if err := os.RemoveAll(filepath.Join(target, child.Name())); err != nil {
			return err
		}
	}
	return nil
}

func copySyncFiles(source, target string) error {
	if err := resetSyncTarget(target); err != nil {
		return err
	}
	files, err := iterSyncFiles(source)
	if err != nil {
		return err
	}
	for _, file := range files {
		if err := copyFile(file.path, filepath.Join(target, file.rel)); err != nil {
			return err
		}
	}
	return nil
}

func copyBackupTree(source, target string) error {
	return filepath.WalkDir(source, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		rel, err := filepath.Rel(source, path)
		if err != nil {
			return err
		}
		if rel == "." {
			return os.MkdirAll(target, 0777)
		}

		name := entry.Name()
		if ignoredNames[name] || strings.HasSuffix(name, ".pyc") {
			if entry.IsDir() {
				return filepath.SkipDir
			}
			return nil
		}

		dest := filepath.Join(target, rel)
		if entry.IsDir() {
			return os.MkdirAll(dest, 0777)
		}
		info, err := os.Stat(path)
		if err != nil {
			return err
		}
		if info.IsDir() {
			return nil
		}
		return copyFile(path, dest)
	})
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

	if err := copyBackupTree(source, backupPath); err != nil {
		logMessage(fmt.Sprintf("Backup failed: %v", err), "ERROR")
		return false
	}
	logMessage(fmt.Sprintf("Backup created: %s", backupPath), "INFO")
	return true
}

func getFileHash(filePath string) string {
	info, err := os.Stat(filePath)
	if err != nil || !info.Mode().IsRegular() {
		return ""
	}
	f, err := os.Open(filePath)
	if err != nil {
		logMessage(fmt.Sprintf("Failed to hash %s: %v", filePath, err), "ERROR")
		return ""
	}
	defer f.Close()

	hasher := sha256.New()
	if _, err := io.Copy(hasher, f); err != nil {
		logMessage(fmt.Sprintf("Failed to hash %s: %v", filePath, err), "ERROR")
		return ""
	}
	return fmt.Sprintf("%x", hasher.Sum(nil))
}

func syncSkill(skillName string, dryRun bool, toGit bool) bool {
	var source, target string
	if toGit {
		source = filepath.Join(clawhubDir, skillName)
		target = filepath.Join(gitDir, skillName)
	} else {
		source = filepath.Join(gitDir, skillName)
		target = filepath.Join(clawhubDir, skillName)
	}

	if !validateSkill(source) {
		return false
	}

	if !dryRun {
		if _, err := os.Stat(target); err == nil {
			createBackup(target, skillName)
		}
	}

	files, err := iterSyncFiles(source)
	if err != nil {
		logMessage(fmt.Sprintf("Failed to enumerate sync files: %v", err), "ERROR")
		return false
	}

	var changes []string
	for _, file := range files {
		targetFile := filepath.Join(target, file.rel)
		if _, err := os.Stat(targetFile); err != nil {
			if os.IsNotExist(err) {
				changes = append(changes, "ADD "+file.rel)
				continue
			}
			logMessage(fmt.Sprintf("Failed to inspect %s: %v", targetFile, err), "ERROR")
			return false
		}
		if getFileHash(file.path) != getFileHash(targetFile) {
			changes = append(changes, "UPDATE "+file.rel)
		}
	}

	if dryRun {
		logMessage(fmt.Sprintf("DRY-RUN: %s - %d changes", skillName, len(changes)), "INFO")
		for _, change := range changes {
			logMessage("  "+change, "INFO")
		}
		return true
	}

	logMessage(fmt.Sprintf("SYNC: %s - Applying %d changes", skillName, len(changes)), "INFO")
	if err := copySyncFiles(source, target); err != nil {
		logMessage(fmt.Sprintf("Sync failed: %v", err), "ERROR")
		return false
	}
	logMessage(fmt.Sprintf("SYNC: %s - Complete", skillName), "INFO")
	return true
}

func main() {
	if err := setupDirectories(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	flags := flag.NewFlagSet(os.Args[0], flag.ContinueOnError)
	flags.SetOutput(os.Stderr)
	skill := flags.String("skill", "", "Skill name")
	direction := flags.String("direction", "", "Sync direction: to-git or to-clawhub")
	dryRun := flags.Bool("dry-run", false, "Nur Änderungen anzeigen")
	_ = flags.Bool("force", false, "Ohne Backup")

	if err := flags.Parse(os.Args[1:]); err != nil {
		os.Exit(2)
	}
	if *skill == "" {
		fmt.Fprintln(os.Stderr, "required argument --skill")
		os.Exit(2)
	}
	if *direction != "to-git" && *direction != "to-clawhub" {
		fmt.Fprintln(os.Stderr, "argument --direction: invalid choice")
		os.Exit(2)
	}

	logMessage(fmt.Sprintf("Starting sync: %s (%s)", *skill, *direction), "INFO")

	success := syncSkill(*skill, *dryRun, *direction == "to-git")
	if !success {
		logMessage("Sync failed", "ERROR")
		os.Exit(1)
	}
	logMessage("Sync completed", "INFO")
}
