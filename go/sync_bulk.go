// abstraction-provenance: {"artifact_sha256": "b6713c7b42f316d26b3bd8e0fe2c008f70ca0aedb80227e5cd47f9b9649527ee", "source_sha256": "e86a7b42e9bd3c3d2f9321883c9d29b0e6b2774e4eb99056dd5093ca64b5b5c8", "target_language": "go"}
// sync_bulk.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/sync-utils/scripts/sync_bulk.py
// auch in: OpenClaw@gateway2:skills/sync-utils/scripts/sync_bulk.py
// Erzeugt: 2026-12-11 durch ABSTRACTIONS_MANAGER.py

// Bulk Sync - Synchronisiert alle Skills
package main

import (
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

// Verzeichnisse (entsprechen CLAWHUB_DIR / GIT_DIR)
const (
	clawhubDir = "/home/openclaw/.openclaw/workspace/skills"
	gitDir     = "/home/openclaw/.openclaw/workspace/git/skills"
)

// log schreibt eine Log-Zeile mit Zeitstempel und Level.
func log(msg string, level ...string) {
	lvl := "INFO"
	if len(level) > 0 && level[0] != "" {
		lvl = level[0]
	}
	fmt.Printf("[%s] [%s] %s\n", time.Now().Format("2006-01-02 15:04:05"), lvl, msg)
}

// isDir prueft, ob der Pfad ein Verzeichnis ist.
func isDir(path string) bool {
	info, err := os.Stat(path)
	return err == nil && info.IsDir()
}

// validateSkill prueft, ob ein Skill gueltig ist (Verzeichnis mit SKILL.md).
func validateSkill(path string) bool {
	info, err := os.Stat(path)
	if err != nil || !info.IsDir() {
		return false
	}
	skillFile := filepath.Join(path, "SKILL.md")
	fi, err := os.Stat(skillFile)
	if err != nil || fi.IsDir() || fi.Size() == 0 {
		return false
	}
	return true
}

// copyFile kopiert eine einzelne Datei inklusive Rechten und mtime.
func copyFile(src, dst string, info os.FileInfo) error {
	if err := os.MkdirAll(filepath.Dir(dst), 0o755); err != nil {
		return err
	}
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()

	out, err := os.OpenFile(dst, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, info.Mode().Perm())
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		out.Close()
		return err
	}
	if err := out.Close(); err != nil {
		return err
	}
	return os.Chtimes(dst, time.Now(), info.ModTime())
}

// copyTree kopiert ein Verzeichnis rekursiv und ueberspringt .git.
func copyTree(src, dst string) error {
	return filepath.Walk(src, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		rel, err := filepath.Rel(src, path)
		if err != nil {
			return err
		}
		if rel == "." {
			return os.MkdirAll(dst, 0o755)
		}
		if info.IsDir() {
			if info.Name() == ".git" {
				return filepath.SkipDir
			}
			return os.MkdirAll(filepath.Join(dst, rel), info.Mode().Perm())
		}
		if !info.Mode().IsRegular() {
			return nil
		}
		return copyFile(path, filepath.Join(dst, rel), info)
	})
}

// syncToGit synchronisiert einen Skill von ClawHub nach Git.
func syncToGit(skill string, dryRun bool) bool {
	src := filepath.Join(clawhubDir, skill)
	dst := filepath.Join(gitDir, skill)
	if dryRun {
		log(fmt.Sprintf("[DRY-RUN] Wuerde %s synchronisieren: %s -> %s", skill, src, dst))
		return true
	}
	if err := copyTree(src, dst); err != nil {
		log(fmt.Sprintf("Sync nach Git fehlgeschlagen fuer %s: %v", skill, err), "ERROR")
		return false
	}
	log(fmt.Sprintf("%s nach Git synchronisiert", skill))
	return true
}

// syncToClawhub synchronisiert einen Skill von Git nach ClawHub.
func syncToClawhub(skill string, dryRun bool) bool {
	src := filepath.Join(gitDir, skill)
	dst := filepath.Join(clawhubDir, skill)
	if dryRun {
		log(fmt.Sprintf("[DRY-RUN] Wuerde %s synchronisieren: %s -> %s", skill, src, dst))
		return true
	}
	if err := copyTree(src, dst); err != nil {
		log(fmt.Sprintf("Sync nach ClawHub fehlgeschlagen fuer %s: %v", skill, err), "ERROR")
		return false
	}
	log(fmt.Sprintf("%s nach ClawHub synchronisiert", skill))
	return true
}

// maxMtime liefert die groesste mtime aller Dateien unterhalb von root.
// skipGit blendet Pfade aus, die ".git" enthalten.
func maxMtime(root string, skipGit bool) (time.Time, error) {
	var max time.Time
	found := false
	err := filepath.Walk(root, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		if info.IsDir() {
			return nil
		}
		if skipGit && strings.Contains(path, ".git") {
			return nil
		}
		if !found || info.ModTime().After(max) {
			max = info.ModTime()
			found = true
		}
		return nil
	})
	if err != nil {
		return time.Time{}, err
	}
	if !found {
		return time.Time{}, fmt.Errorf("keine Dateien in %s gefunden", root)
	}
	return max, nil
}

// syncResults sammelt die Ergebnisse des Bulk-Syncs.
type syncResults struct {
	synced  []string
	skipped []string
	failed  []string
}

// processSkill verarbeitet einen einzelnen Skill.
func processSkill(skill, clawhubPath, gitPath string, dryRun bool, results *syncResults) error {
	clawhubExists := isDir(clawhubPath)
	gitExists := isDir(gitPath)

	switch {
	// Nur in ClawHub -> zu Git
	case clawhubExists && !gitExists:
		if validateSkill(clawhubPath) {
			log(fmt.Sprintf("Syncing %s to Git...", skill))
			if syncToGit(skill, dryRun) {
				results.synced = append(results.synced, skill+" → Git")
			} else {
				results.failed = append(results.failed, skill)
			}
		} else {
			results.skipped = append(results.skipped, skill+" (validation failed)")
		}

	// Nur in Git -> zu ClawHub
	case gitExists && !clawhubExists:
		if validateSkill(gitPath) {
			log(fmt.Sprintf("Syncing %s to ClawHub...", skill))
			if syncToClawhub(skill, dryRun) {
				results.synced = append(results.synced, skill+" → ClawHub")
			} else {
				results.failed = append(results.failed, skill)
			}
		} else {
			results.skipped = append(results.skipped, skill+" (validation failed)")
		}

	// In beiden - pruefe ob Update noetig
	case clawhubExists && gitExists:
		// Vereinfachte Pruefung
		clawhubMtime, err := maxMtime(clawhubPath, false)
		if err != nil {
			return err
		}
		gitMtime, err := maxMtime(gitPath, true)
		if err != nil {
			return err
		}

		diff := clawhubMtime.Sub(gitMtime)
		if diff > 60*time.Second || diff < -60*time.Second {
			if clawhubMtime.After(gitMtime) {
				log(fmt.Sprintf("Updating %s in Git...", skill))
				if syncToGit(skill, dryRun) {
					results.synced = append(results.synced, skill+" → Git (update)")
				} else {
					results.failed = append(results.failed, skill)
				}
			} else {
				log(fmt.Sprintf("Updating %s in ClawHub...", skill))
				if syncToClawhub(skill, dryRun) {
					results.synced = append(results.synced, skill+" → ClawHub (update)")
				} else {
					results.failed = append(results.failed, skill)
				}
			}
		} else {
			results.skipped = append(results.skipped, skill+" (already synced)")
		}
	}

	return nil
}

// syncAllSkills synchronisiert alle Skills.
func syncAllSkills(dryRun bool) {
	// Alle Skills finden
	allSkills := map[string]struct{}{}
	for _, dir := range []string{clawhubDir, gitDir} {
		entries, err := os.ReadDir(dir)
		if err != nil {
			continue
		}
		for _, e := range entries {
			name := e.Name()
			if strings.HasPrefix(name, ".") {
				continue
			}
			info, err := os.Stat(filepath.Join(dir, name))
			if err != nil || !info.IsDir() {
				continue
			}
			allSkills[name] = struct{}{}
		}
	}

	skills := make([]string, 0, len(allSkills))
	for s := range allSkills {
		skills = append(skills, s)
	}
	sort.Strings(skills)

	log(fmt.Sprintf("Bulk Sync: %d Skills gefunden", len(skills)))

	results := syncResults{
		synced:  []string{},
		skipped: []string{},
		failed:  []string{},
	}

	for _, skill := range skills {
		clawhubPath := filepath.Join(clawhubDir, skill)
		gitPath := filepath.Join(gitDir, skill)

		if err := processSkill(skill, clawhubPath, gitPath, dryRun, &results); err != nil {
			log(fmt.Sprintf("Error processing %s: %v", skill, err), "ERROR")
			results.failed = append(results.failed, skill)
		}
	}

	// Zusammenfassung
	fmt.Println("\n" + strings.Repeat("=", 60))
	mode := "EXECUTED"
	if dryRun {
		mode = "DRY-RUN"
	}
	fmt.Printf("Bulk Sync %s - Zusammenfassung\n", mode)
	fmt.Println(strings.Repeat("=", 60))
	fmt.Printf("✅ Synchronisiert: %d\n", len(results.synced))
	for _, item := range results.synced {
		fmt.Printf("   - %s\n", item)
	}
	fmt.Printf("\n⏭️  Übersprungen: %d\n", len(results.skipped))
	if len(results.skipped) <= 10 {
		for _, item := range results.skipped {
			fmt.Printf("   - %s\n", item)
		}
	} else {
		fmt.Printf("   - %d Skills (bereits synchron oder Validierung fehlgeschlagen)\n", len(results.skipped))
	}
	fmt.Printf("\n❌ Fehlgeschlagen: %d\n", len(results.failed))
	for _, item := range results.failed {
		fmt.Printf("   - %s\n", item)
	}
	fmt.Println(strings.Repeat("=", 60))
}

// main ist die Hauptfunktion.
func main() {
	dryRun := flag.Bool("dry-run", false, "Nur Änderungen anzeigen")
	execute := flag.Bool("execute", false, "Sync ausführen")
	flag.Parse()

	if !*dryRun && !*execute {
		fmt.Println("Bitte --dry-run oder --execute angeben")
		os.Exit(1)
	}

	syncAllSkills(*dryRun)
}
