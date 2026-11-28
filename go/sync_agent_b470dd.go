// abstraction-provenance: {"artifact_sha256": "8d8a05214696e8c0d65d86160987246bc590053b39950cfa73b6146c97bcc4ae", "source_sha256": "b470dd345a01d0a6c2fec8e2dd8ccd0a3b59e67f44ce1aa0e6f4d9c34420b355", "target_language": "go"}
// sync_agent.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

/*
Permanenter ClawHub ↔ Git Sync Agent
Multi-Node fähig, stündliche Ausführung
*/

package main

import (
	"crypto/md5"
	"encoding/json"
	"fmt"
	"io"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

const (
	CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
	GIT_DIR     = "/home/openclaw/.openclaw/workspace/git/skills"
	STATE_FILE  = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
)

var RESERVED_SKILL_NAMES = map[string]bool{
	"common": true,
	"shared": true,
	"lib":    true,
	"utils":  true,
}

type State struct {
	SyncHistory []SyncHistory `json:"sync_history"`
	Pending     []interface{} `json:"pending"`
}

type SyncHistory struct {
	Timestamp string            `json:"timestamp"`
	Results   map[string][]string `json:"results"`
}

type Results struct {
	SyncedToGit      []string
	SyncedToClawhub  []string
	UpdatedGit       []string
	UpdatedClawhub   []string
	NoChange         []string
	Errors           []string
}

func log(message string, level ...string) {
	lvl := "INFO"
	if len(level) > 0 {
		lvl = level[0]
	}
	fmt.Printf("[%s] %s\n", lvl, message)
}

func loadState() State {
	var state State
	if _, err := os.Stat(STATE_FILE); os.IsNotExist(err) {
		return State{SyncHistory: []SyncHistory{}, Pending: []interface{}{}}
	}

	data, err := os.ReadFile(STATE_FILE)
	if err != nil {
		log(fmt.Sprintf("Fehler beim Lesen der State-Datei: %v", err), "ERROR")
		return State{SyncHistory: []SyncHistory{}, Pending: []interface{}{}}
	}

	if err := json.Unmarshal(data, &state); err != nil {
		log(fmt.Sprintf("Fehler beim Parsen der State-Datei: %v", err), "ERROR")
		return State{SyncHistory: []SyncHistory{}, Pending: []interface{}{}}
	}

	return state
}

func saveState(state State) {
	os.MkdirAll(filepath.Dir(STATE_FILE), 0755)
	file, err := os.Create(STATE_FILE)
	if err != nil {
		log(fmt.Sprintf("Fehler beim Erstellen der State-Datei: %v", err), "ERROR")
		return
	}
	defer file.Close()

	encoder := json.NewEncoder(file)
	encoder.SetIndent("", "  ")
	if err := encoder.Encode(state); err != nil {
		log(fmt.Sprintf("Fehler beim Schreiben der State-Datei: %v", err), "ERROR")
	}
}

func getAllSkills() map[string]bool {
	skills := make(map[string]bool)

	// ClawHub Skills
	clawhubEntries, _ := os.ReadDir(CLAWHUB_DIR)
	for _, entry := range clawhubEntries {
		if entry.IsDir() && !strings.HasPrefix(entry.Name(), ".") && !RESERVED_SKILL_NAMES[entry.Name()] {
			skillPath := filepath.Join(CLAWHUB_DIR, entry.Name(), "SKILL.md")
			if _, err := os.Stat(skillPath); err == nil {
				skills[entry.Name()] = true
			}
		}
	}

	// Git Skills
	gitEntries, _ := os.ReadDir(GIT_DIR)
	for _, entry := range gitEntries {
		if entry.IsDir() && !strings.HasPrefix(entry.Name(), ".") && !RESERVED_SKILL_NAMES[entry.Name()] {
			skillPath := filepath.Join(GIT_DIR, entry.Name(), "SKILL.md")
			if _, err := os.Stat(skillPath); err == nil {
				skills[entry.Name()] = true
			}
		}
	}

	return skills
}

func initGitRepo(skillPath string, skillName string) {
	gitDir := filepath.Join(skillPath, ".git")
	if _, err := os.Stat(gitDir); os.IsNotExist(err) {
		os.Chdir(skillPath)
		exec.Command("git", "init").Run()
		exec.Command("git", "add", ".").Run()
		exec.Command("git", "commit", "-m", fmt.Sprintf("Initial commit: %s skill", skillName)).Run()
		log(fmt.Sprintf("Git initialized for %s", skillName))
	}
}

func validateSkill(skillPath string) bool {
	// Placeholder implementation - replace with actual validation logic
	return true
}

func getFileHash(filePath string) string {
	file, err := os.Open(filePath)
	if err != nil {
		return ""
	}
	defer file.Close()

	hash := md5.New()
	if _, err := io.Copy(hash, file); err != nil {
		return ""
	}

	return fmt.Sprintf("%x", hash.Sum(nil))
}

func iterSyncFiles(skillDir string) ([][2]string, error) {
	var files [][2]string
	err := filepath.WalkDir(skillDir, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if !d.IsDir() && d.Name() != ".DS_Store" && !strings.HasPrefix(d.Name(), ".") {
			relPath, _ := filepath.Rel(skillDir, path)
			files = append(files, [2]string{path, relPath})
		}
		return nil
	})
	return files, err
}

func previewChanges(sourceDir string, targetDir string) []string {
	var changes []string
	
	sourceFiles, _ := iterSyncFiles(sourceDir)
	
	for _, filePair := range sourceFiles {
		srcFile := filePair[0]
		relPath := filePair[1]
		tgtFile := filepath.Join(targetDir, relPath)
		
		if _, err := os.Stat(tgtFile); os.IsNotExist(err) {
			changes = append(changes, fmt.Sprintf("ADD %s", relPath))
		} else {
			srcHash := getFileHash(srcFile)
			tgtHash := getFileHash(tgtFile)
			if srcHash != tgtHash {
				changes = append(changes, fmt.Sprintf("UPDATE %s", relPath))
			}
		}
	}
	
	return changes
}

func newestMtime(skillDir string) float64 {
	maxMtime := 0.0
	
	files, _ := iterSyncFiles(skillDir)
	
	for _, filePair := range files {
		fileInfo, _ := os.Stat(filePair[0])
		mtime := float64(fileInfo.ModTime().Unix())
		if mtime > maxMtime {
			maxMtime = mtime
		}
	}
	
	return maxMtime
}

func copyDir(src string, dst string) error {
	return filepath.Walk(src, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		
		relPath, err := filepath.Rel(src, path)
		if err != nil {
			return err
		}
		
		dstPath := filepath.Join(dst, relPath)
		
		if info.IsDir() {
			return os.MkdirAll(dstPath, info.Mode())
		} else {
			srcFile, err := os.Open(path)
			if err != nil {
				return err
			}
			defer srcFile.Close()
			
			dstFile, err := os.Create(dstPath)
			if err != nil {
				return err
			}
			defer dstFile.Close()
			
			_, err = io.Copy(dstFile, srcFile)
			if err != nil {
				return err
			}
			
			return os.Chmod(dstPath, info.Mode())
		}
	})
}

func syncToGit(skillName string, dryRun bool) bool {
	clawhubPath := filepath.Join(CLAWHUB_DIR, skillName)
	gitPath := filepath.Join(GIT_DIR, skillName)
	
	if !dryRun {
		os.RemoveAll(gitPath)
		err := copyDir(clawhubPath, gitPath)
		return err == nil
	}
	return true
}

func syncToClawhub(skillName string, dryRun bool) bool {
	clawhubPath := filepath.Join(CLAWHUB_DIR, skillName)
	gitPath := filepath.Join(GIT_DIR, skillName)
	
	if !dryRun {
		os.RemoveAll(clawhubPath)
		err := copyDir(gitPath, clawhubPath)
		return err == nil
	}
	return true
}

func syncSkillBidirectional(skillName string) string {
	clawhubPath := filepath.Join(CLAWHUB_DIR, skillName)
	gitPath := filepath.Join(GIT_DIR, skillName)
	
	// Fall 1: Nur in ClawHub → zu Git
	if _, err := os.Stat(clawhubPath); err == nil {
		if _, err := os.Stat(gitPath); os.IsNotExist(err) {
			log(fmt.Sprintf("NEW in ClawHub: %s → syncing to Git", skillName))
			if syncToGit(skillName, false) {
				initGitRepo(gitPath, skillName)
				return "synced_to_git"
			}
		}
	}
	
	// Fall 2: Nur in Git → zu ClawHub
	if _, err := os.Stat(gitPath); err == nil {
		if _, err := os.Stat(clawhubPath); os.IsNotExist(err) {
			log(fmt.Sprintf("NEW in Git: %s → syncing to ClawHub", skillName))
			if syncToClawhub(skillName, false) {
				return "synced_to_clawhub"
			}
			log(fmt.Sprintf("Failed to sync %s to ClawHub after content diff", skillName), "ERROR")
			return "error"
		}
	}
	
	// Fall 3: In beiden vorhanden
	if _, err1 := os.Stat(clawhubPath); err1 == nil {
		if _, err2 := os.Stat(gitPath); err2 == nil {
			if !validateSkill(clawhubPath) {
				log(fmt.Sprintf("Validation failed for ClawHub skill: %s", skillName), "ERROR")
				return "error"
			}
			if !validateSkill(gitPath) {
				log(fmt.Sprintf("Validation failed for Git skill: %s", skillName), "ERROR")
				return "error"
			}

			clawhubChanges := previewChanges(clawhubPath, gitPath)
			gitChanges := previewChanges(gitPath, clawhubPath)

			if len(clawhubChanges) == 0 && len(gitChanges) == 0 {
				log(fmt.Sprintf("Content is identical for: %s", skillName))
				return "no_change"
			}

			if len(clawhubChanges) > 0 && len(gitChanges) == 0 {
				log(fmt.Sprintf("Content difference detected for: %s", skillName))
				log(fmt.Sprintf("UPDATE: %s ClawHub content is newer or different → syncing to Git", skillName))
				if syncToGit(skillName, false) {
					os.Chdir(gitPath)
					exec.Command("git", "add", ".").Run()
					exec.Command("git", "commit", "-m", fmt.Sprintf("Sync from ClawHub content diff: %s", time.Now().Format("2006-01-02 15:04"))).Run()
					return "updated_git"
				}
				log(fmt.Sprintf("Failed to sync %s to Git after content diff", skillName), "ERROR")
				return "error"
			}

			if len(gitChanges) > 0 && len(clawhubChanges) == 0 {
				log(fmt.Sprintf("Content difference detected for: %s", skillName))
				log(fmt.Sprintf("UPDATE: %s Git content is newer or different → syncing to ClawHub", skillName))
				if syncToClawhub(skillName, false) {
					return "updated_clawhub"
				}
				log(fmt.Sprintf("Failed to sync %s to ClawHub after content diff", skillName), "ERROR")
				return "error"
			}

			log(fmt.Sprintf("Content difference detected for: %s", skillName))
			if newestMtime(clawhubPath) >= newestMtime(gitPath) {
				log(fmt.Sprintf("UPDATE: %s ClawHub content is newer or different → syncing to Git", skillName))
				if syncToGit(skillName, false) {
					os.Chdir(gitPath)
					exec.Command("git", "add", ".").Run()
					exec.Command("git", "commit", "-m", fmt.Sprintf("Sync from ClawHub content diff: %s", time.Now().Format("2006-01-02 15:04"))).Run()
					return "updated_git"
				}
			} else {
				log(fmt.Sprintf("UPDATE: %s Git content is newer or different → syncing to ClawHub", skillName))
				if syncToClawhub(skillName, false) {
					return "updated_clawhub"
				}
			}

			log(fmt.Sprintf("Failed to resolve content diff for %s", skillName), "ERROR")
			return "error"
		}
	}
	
	return "no_change"
}

func main() {
	log("=== ClawHub ↔ Git Sync Agent gestartet ===")
	
	// Load previous state
	state := loadState()
	allSkillsMap := getAllSkills()
	var allSkills []string
	for skill := range allSkillsMap {
		allSkills = append(allSkills, skill)
	}
	sort.Strings(allSkills)
	log(fmt.Sprintf("Gefundene Skills: %d", len(allSkills)))
	
	// Dry-Run Phase: only report changes, no actual modifications
	log("--- Dry-Run Phase Start ---")
	for _, skill := range allSkills {
		// Perform dry-run sync in both directions to capture potential changes
		syncToGit(skill, true)
		syncToClawhub(skill, true)
	}
	log("--- Dry-Run Phase End ---")
	
	results := Results{
		SyncedToGit:      []string{},
		SyncedToClawhub:  []string{},
		UpdatedGit:       []string{},
		UpdatedClawhub:   []string{},
		NoChange:         []string{},
		Errors:           []string{},
	}
	
	// Actual Sync Phase
	for _, skill := range allSkills {
		func() {
			defer func() {
				if r := recover(); r != nil {
					log(fmt.Sprintf("ERROR syncing %s: %v", skill, r), "ERROR")
					results.Errors = append(results.Errors, skill)
				}
			}()
			
			result := syncSkillBidirectional(skill)
			switch result {
			case "synced_to_git":
				results.SyncedToGit = append(results.SyncedToGit, skill)
			case "synced_to_clawhub":
				results.SyncedToClawhub = append(results.SyncedToClawhub, skill)
			case "updated_git":
				results.UpdatedGit = append(results.UpdatedGit, skill)
			case "updated_clawhub":
				results.UpdatedClawhub = append(results.UpdatedClawhub, skill)
			case "no_change":
				results.NoChange = append(results.NoChange, skill)
			case "error":
				results.Errors = append(results.Errors, skill)
			}
		}()
	}
	
	// Zusammenfassung
	log("\n=== SYNC ZUSAMMENFASSUNG ===")
	log(fmt.Sprintf("Neu in Git: %d - %v", len(results.SyncedToGit), results.SyncedToGit))
	log(fmt.Sprintf("Neu in ClawHub: %d - %v", len(results.SyncedToClawhub), results.SyncedToClawhub))
	log(fmt.Sprintf("Git aktualisiert: %d - %v", len(results.UpdatedGit), results.UpdatedGit))
	log(fmt.Sprintf("ClawHub aktualisiert: %d - %v", len(results.UpdatedClawhub), results.UpdatedClawhub))
	log(fmt.Sprintf("Keine Änderung: %d", len(results.NoChange)))
	log(fmt.Sprintf("Fehler: %d - %v", len(results.Errors), results.Errors))
	
	// State speichern
	if state.SyncHistory == nil {
		state.SyncHistory = []SyncHistory{}
	}
	
	resultsMap := map[string][]string{
		"synced_to_git":      results.SyncedToGit,
		"synced_to_clawhub":  results.SyncedToClawhub,
		"updated_git":        results.UpdatedGit,
		"updated_clawhub":    results.UpdatedClawhub,
		"no_change":          results.NoChange,
		"errors":             results.Errors,
	}
	
	state.SyncHistory = append(state.SyncHistory, SyncHistory{
		Timestamp: time.Now().Format(time.RFC3339),
		Results:   resultsMap,
	})
	
	// Nur letzte 100 Einträge behalten
	if len(state.SyncHistory) > 100 {
		state.SyncHistory = state.SyncHistory[len(state.SyncHistory)-100:]
	}
	
	saveState(state)
	
	log("=== Sync Agent beendet ===\n")
}
