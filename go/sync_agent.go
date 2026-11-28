// abstraction-provenance: {"artifact_sha256": "a4bcf0ea4e41b27def57986311026dbe2e824ba53046cdb6fa5d9999c13c4a95", "source_sha256": "b32d66307e1a3da0f8c6d75edd5baa6dc5d44def64694504db90e3150bc4ac19", "target_language": "go"}
// sync_agent.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/clawhub-git-sync-agent/scripts/sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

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

	"github.com/spf13/cobra"
)

/*
Permanenter ClawHub ↔ Git Sync Agent
Multi-Node fähig, stündliche Ausführung
*/

const (
	CLAWHUB_DIR = "/home/openclaw/.openclaw/workspace/skills"
	GIT_DIR     = "/home/openclaw/.openclaw/workspace/git/skills"
	STATE_FILE  = "/home/openclaw/.openclaw/workspace/db/sync_state.json"
	BACKUP_ROOT = "/home/openclaw/.openclaw/workspace/backups/sync_agent"
)

type State struct {
	SyncHistory []SyncHistoryEntry `json:"sync_history"`
	Pending     []interface{}      `json:"pending"`
}

type SyncHistoryEntry struct {
	Timestamp string                 `json:"timestamp"`
	Results   map[string][]string    `json:"results"`
}

type SyncResult struct {
	SyncedToGit      []string
	SyncedToClawHub  []string
	UpdatedGit       []string
	UpdatedClawHub   []string
	NoChange         []string
	Errors           []string
}

func main() {
	var dryRun bool
	
	rootCmd := &cobra.Command{
		Use:   "sync-agent",
		Short: "ClawHub ↔ Git Sync Agent",
		Run: func(cmd *cobra.Command, args []string) {
			runSyncAgent(dryRun)
		},
	}
	
	rootCmd.Flags().BoolVar(&dryRun, "dry-run", false, "Perform a dry run without making changes.")
	
	if err := rootCmd.Execute(); err != nil {
		fmt.Fprintf(os.Stderr, "Error: %v\n", err)
		os.Exit(1)
	}
}

func runSyncAgent(dryRun bool) {
	log("=== ClawHub ↔ Git Sync Agent gestartet ===")

	state := loadState()
	allSkills := getAllSkills()
	log(fmt.Sprintf("Gefundene Skills: %d", len(allSkills)))

	results := SyncResult{
		SyncedToGit:      []string{},
		SyncedToClawHub:  []string{},
		UpdatedGit:       []string{},
		UpdatedClawHub:   []string{},
		NoChange:         []string{},
		Errors:           []string{},
	}

	for _, skill := range sortStrings(allSkills) {
		func() {
			defer func() {
				if r := recover(); r != nil {
					log(fmt.Sprintf("ERROR syncing %s: %v", skill, r), "ERROR")
					results.Errors = append(results.Errors, skill)
				}
			}()
			
			result := syncSkillBidirectional(skill, dryRun)
			switch result {
			case "synced_to_git":
				results.SyncedToGit = append(results.SyncedToGit, skill)
			case "synced_to_clawhub":
				results.SyncedToClawHub = append(results.SyncedToClawHub, skill)
			case "updated_git":
				results.UpdatedGit = append(results.UpdatedGit, skill)
			case "updated_clawhub":
				results.UpdatedClawHub = append(results.UpdatedClawHub, skill)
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
	log(fmt.Sprintf("Neu in ClawHub: %d - %v", len(results.SyncedToClawHub), results.SyncedToClawHub))
	log(fmt.Sprintf("Git aktualisiert: %d - %v", len(results.UpdatedGit), results.UpdatedGit))
	log(fmt.Sprintf("ClawHub aktualisiert: %d - %v", len(results.UpdatedClawHub), results.UpdatedClawHub))
	log(fmt.Sprintf("Keine Änderung: %d", len(results.NoChange)))
	log(fmt.Sprintf("Fehler: %d - %v", len(results.Errors), results.Errors))

	// Ein Dry-Run bleibt vollständig nicht-mutierend (abgesehen vom Audit-Log).
	if !dryRun {
		entry := SyncHistoryEntry{
			Timestamp: time.Now().Format(time.RFC3339),
			Results: map[string][]string{
				"synced_to_git":      results.SyncedToGit,
				"synced_to_clawhub":  results.SyncedToClawHub,
				"updated_git":        results.UpdatedGit,
				"updated_clawhub":    results.UpdatedClawHub,
				"no_change":          results.NoChange,
				"errors":             results.Errors,
			},
		}
		
		state.SyncHistory = append(state.SyncHistory, entry)
		if len(state.SyncHistory) > 100 {
			state.SyncHistory = state.SyncHistory[len(state.SyncHistory)-100:]
		}
		saveState(state)
	}

	log("=== Sync Agent beendet ===\n")
}

func loadState() State {
	if _, err := os.Stat(STATE_FILE); os.IsNotExist(err) {
		return State{SyncHistory: []SyncHistoryEntry{}, Pending: []interface{}{}}
	}
	
	data, err := os.ReadFile(STATE_FILE)
	if err != nil {
		panic(err)
	}
	
	var state State
	if err := json.Unmarshal(data, &state); err != nil {
		panic(err)
	}
	
	return state
}

func saveState(state State) {
	dir := filepath.Dir(STATE_FILE)
	if err := os.MkdirAll(dir, 0755); err != nil {
		panic(err)
	}
	
	data, err := json.MarshalIndent(state, "", "  ")
	if err != nil {
		panic(err)
	}
	
	if err := os.WriteFile(STATE_FILE, data, 0644); err != nil {
		panic(err)
	}
}

func getAllSkills() []string {
	clawhubSkills := make(map[string]bool)
	gitSkills := make(map[string]bool)
	
	// Get ClawHub skills
	if info, err := os.Stat(CLAWHUB_DIR); err == nil && info.IsDir() {
		entries, _ := os.ReadDir(CLAWHUB_DIR)
		for _, entry := range entries {
			if entry.IsDir() && !strings.HasPrefix(entry.Name(), ".") && !strings.HasPrefix(entry.Name(), "_") {
				skillPath := filepath.Join(CLAWHUB_DIR, entry.Name())
				if _, err := os.Stat(filepath.Join(skillPath, "SKILL.md")); err == nil {
					clawhubSkills[entry.Name()] = true
				}
			}
		}
	}
	
	// Get Git skills
	if info, err := os.Stat(GIT_DIR); err == nil && info.IsDir() {
		entries, _ := os.ReadDir(GIT_DIR)
		for _, entry := range entries {
			if entry.IsDir() && !strings.HasPrefix(entry.Name(), ".") && !strings.HasPrefix(entry.Name(), "_") {
				skillPath := filepath.Join(GIT_DIR, entry.Name())
				if _, err := os.Stat(filepath.Join(skillPath, "SKILL.md")); err == nil {
					gitSkills[entry.Name()] = true
				}
			}
		}
	}
	
	// Union of both sets
	allSkills := make(map[string]bool)
	for skill := range clawhubSkills {
		allSkills[skill] = true
	}
	for skill := range gitSkills {
		allSkills[skill] = true
	}
	
	result := make([]string, 0, len(allSkills))
	for skill := range allSkills {
		result = append(result, skill)
	}
	
	return result
}

func initGitRepo(skillPath string, skillName string) {
	gitDir := filepath.Join(skillPath, ".git")
	if _, err := os.Stat(gitDir); os.IsNotExist(err) {
		oldDir, _ := os.Getwd()
		defer os.Chdir(oldDir)
		
		os.Chdir(skillPath)
		exec.Command("git", "init").Run()
		exec.Command("git", "add", ".").Run()
		exec.Command("git", "commit", "-m", fmt.Sprintf("Initial commit: %s skill", skillName)).Run()
		log(fmt.Sprintf("Git initialized for %s", skillName))
	}
}

func backupSkillDir(skillPath string, skillName string) {
	if _, err := os.Stat(skillPath); os.IsNotExist(err) {
		return
	}
	
	timestamp := time.Now().Format("20060102150405")
	backupDir := filepath.Join(BACKUP_ROOT, timestamp)
	
	if err := os.MkdirAll(backupDir, 0755); err != nil {
		return
	}
	
	archiveName := fmt.Sprintf("%s_%s.tar.gz", skillName, timestamp)
	archivePath := filepath.Join(backupDir, strings.TrimSuffix(archiveName, ".tar.gz"))
	
	oldDir, _ := os.Getwd()
	defer os.Chdir(oldDir)
	
	os.Chdir(filepath.Dir(skillPath))
	
	cmd := exec.Command("tar", "-czf", archivePath, filepath.Base(skillPath))
	cmd.Run()
	
	log(fmt.Sprintf("Backup created for %s at %s", skillName, archivePath))
}

func syncSkillBidirectional(skillName string, dryRun bool) string {
	clawhubPath := filepath.Join(CLAWHUB_DIR, skillName)
	gitPath := filepath.Join(GIT_DIR, skillName)
	
	clawhubExists := pathExists(clawhubPath)
	gitExists := pathExists(gitPath)
	
	// Fall 1: Nur in ClawHub → zu Git
	if clawhubExists && !gitExists {
		log(fmt.Sprintf("NEW in ClawHub: %s → syncing to Git", skillName))
		if !dryRun {
			backupSkillDir(clawhubPath, fmt.Sprintf("%s_clawhub", skillName))
		}
		if syncToGit(skillName, dryRun) {
			if !dryRun {
				initGitRepo(gitPath, skillName)
			}
			return "synced_to_git"
		}
		return "error"
	}
	
	// Fall 2: Nur in Git → zu ClawHub
	if gitExists && !clawhubExists {
		log(fmt.Sprintf("NEW in Git: %s → syncing to ClawHub", skillName))
		if !dryRun {
			backupSkillDir(gitPath, fmt.Sprintf("%s_git", skillName))
		}
		if syncToClawHub(skillName, dryRun) {
			return "synced_to_clawhub"
		}
		return "error"
	}
	
	// Fall 3: In beiden vorhanden → Vergleiche Timestamps
	if clawhubExists && gitExists {
		// Stelle sicher, dass beide als gültige Skills validiert werden
		if !validateSkill(clawhubPath) {
			log(fmt.Sprintf("Validation failed for ClawHub skill: %s", skillName), "ERROR")
			return "error"
		}
		if !validateSkill(gitPath) {
			log(fmt.Sprintf("Validation failed for Git skill: %s", skillName), "ERROR")
			return "error"
		}
		
		// Berechne Hashes für clawhub und git
		clawhubHashes := getHashes(clawhubPath)
		gitHashes := getHashes(gitPath)
		
		if !hashMapsEqual(clawhubHashes, gitHashes) {
			log(fmt.Sprintf("Content difference detected for: %s", skillName))
			
			clawhubInfo, _ := os.Stat(clawhubPath)
			gitInfo, _ := os.Stat(gitPath)
			
			direction := "to-git"
			if clawhubInfo.ModTime().Before(gitInfo.ModTime()) {
				direction = "to-clawhub"
			}
			
			log(fmt.Sprintf("UPDATE: %s → syncing %s", skillName, direction))
			if !dryRun {
				backupSkillDir(clawhubPath, fmt.Sprintf("%s_clawhub", skillName))
				backupSkillDir(gitPath, fmt.Sprintf("%s_git", skillName))
			}
			
			var success bool
			if direction == "to-git" {
				success = syncToGit(skillName, dryRun)
			} else {
				success = syncToClawHub(skillName, dryRun)
			}
			
			if success {
				if !dryRun && direction == "to-git" {
					oldDir, _ := os.Getwd()
					defer os.Chdir(oldDir)
					
					os.Chdir(gitPath)
					exec.Command("git", "add", ".").Run()
					exec.Command("git", "commit", "-m", fmt.Sprintf("Sync from ClawHub content diff: %s", time.Now().Format("2006-01-02 15:04"))).Run()
				}
				if direction == "to-git" {
					return "updated_git"
				}
				return "updated_clawhub"
			} else {
				log(fmt.Sprintf("Failed to sync %s to Git after content diff", skillName), "ERROR")
				return "error"
			}
		} else {
			log(fmt.Sprintf("Content is identical for: %s", skillName))
			return "no_change"
		}
	}
	
	return "no_change"
}

func getHashes(skillDir string) map[string]string {
	hashes := make(map[string]string)
	
	filepath.WalkDir(skillDir, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return nil
		}
		
		// Ignoriere .git Verzeichnisse
		if strings.Contains(path, ".git") {
			if d.IsDir() {
				return filepath.SkipDir
			}
			return nil
		}
		
		if !d.IsDir() {
			relPath, _ := filepath.Rel(skillDir, path)
			hashes[relPath] = getFileHash(path)
		}
		
		return nil
	})
	
	return hashes
}

func hashMapsEqual(a, b map[string]string) bool {
	if len(a) != len(b) {
		return false
	}
	
	for k, v := range a {
		if b[k] != v {
			return false
		}
	}
	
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

func pathExists(path string) bool {
	_, err := os.Stat(path)
	return !os.IsNotExist(err)
}

func sortStrings(slice []string) []string {
	sort.Strings(slice)
	return slice
}

func log(message string, level ...string) {
	levelStr := "INFO"
	if len(level) > 0 {
		levelStr = level[0]
	}
	fmt.Printf("[%s] %s\n", levelStr, message)
}

// Placeholder functions - these would need to be implemented based on actual logic
func syncToGit(skillName string, dryRun bool) bool {
	// Implementation would go here
	return true
}

func syncToClawHub(skillName string, dryRun bool) bool {
	// Implementation would go here
	return true
}

func validateSkill(skillPath string) bool {
	// Implementation would go here
	return true
}
