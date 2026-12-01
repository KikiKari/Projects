// abstraction-provenance: {"artifact_sha256": "43af0af366ccbc6dfd0d3606fe40880ab9b61df302aefd59d472af57248baf3c", "source_sha256": "6b261a50fe632846e59e96b1c3e1f6787ffd534f7204d14bd7df8784873ac691", "target_language": "go"}
// test_package_skill.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_package_skill.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_package_skill.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"archive/zip"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
)

// Fake quick validate function
func fakeValidateSkill(path string) (bool, string) {
	return true, "Skill is valid!"
}

// Helper functions to mimic Python's Path operations
func createTempDir(pattern string) string {
	tempDir, err := os.MkdirTemp("", pattern)
	if err != nil {
		panic(err)
	}
	return tempDir
}

func removeTempDir(dir string) {
	os.RemoveAll(dir)
}

func createSkill(dir, name string) string {
	skillDir := filepath.Join(dir, name)
	os.MkdirAll(skillDir, 0755)
	
	skillMdPath := filepath.Join(skillDir, "SKILL.md")
	skillMdContent := "---\nname: test-skill\ndescription: test\n---\n"
	os.WriteFile(skillMdPath, []byte(skillMdContent), 0644)
	
	scriptPath := filepath.Join(skillDir, "script.py")
	scriptContent := "print('ok')\n"
	os.WriteFile(scriptPath, []byte(scriptContent), 0644)
	
	return skillDir
}

func fileExists(path string) bool {
	_, err := os.Stat(path)
	return !os.IsNotExist(err)
}

func getZipEntries(zipPath string) (map[string]bool, error) {
	entries := make(map[string]bool)
	
	reader, err := zip.OpenReader(zipPath)
	if err != nil {
		return entries, err
	}
	defer reader.Close()
	
	for _, file := range reader.File {
		entries[file.Name] = true
	}
	
	return entries, nil
}

func TestPackagesNormalFiles(t *testing.T) {
	tempDir := createTempDir("test_skill_")
	defer removeTempDir(tempDir)
	
	skillDir := createSkill(tempDir, "normal-skill")
	outDir := filepath.Join(tempDir, "out")
	os.Mkdir(outDir, 0755)
	
	result := packageSkill(skillDir, outDir)
	if result == "" {
		t.Fatal("Expected non-nil result")
	}
	
	skillFile := filepath.Join(outDir, "normal-skill.skill")
	if !fileExists(skillFile) {
		t.Fatal("Skill file was not created")
	}
	
	names, err := getZipEntries(skillFile)
	if err != nil {
		t.Fatalf("Error reading zip: %v", err)
	}
	
	if !names["normal-skill/SKILL.md"] {
		t.Error("Missing SKILL.md in archive")
	}
	if !names["normal-skill/script.py"] {
		t.Error("Missing script.py in archive")
	}
}

func TestSkipsSymlinkToExternalFile(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("Symlinks not fully supported on Windows")
	}
	
	tempDir := createTempDir("test_skill_")
	defer removeTempDir(tempDir)
	
	skillDir := createSkill(tempDir, "symlink-file-skill")
	outside := filepath.Join(tempDir, "outside-secret.txt")
	os.WriteFile(outside, []byte("super-secret\n"), 0644)
	link := filepath.Join(skillDir, "loot.txt")
	outDir := filepath.Join(tempDir, "out")
	os.Mkdir(outDir, 0755)
	
	err := os.Symlink(outside, link)
	if err != nil {
		t.Skip("Symlink unsupported on this platform")
	}
	
	result := packageSkill(skillDir, outDir)
	if result == "" {
		t.Fatal("Expected non-nil result")
	}
	
	skillFile := filepath.Join(outDir, "symlink-file-skill.skill")
	if !fileExists(skillFile) {
		t.Fatal("Skill file was not created")
	}
	
	names, err := getZipEntries(skillFile)
	if err != nil {
		t.Fatalf("Error reading zip: %v", err)
	}
	
	if !names["symlink-file-skill/SKILL.md"] {
		t.Error("Missing SKILL.md in archive")
	}
	if !names["symlink-file-skill/script.py"] {
		t.Error("Missing script.py in archive")
	}
	if names["symlink-file-skill/loot.txt"] {
		t.Error("Should not include symlinked file from outside")
	}
}

func TestSkipsSymlinkDirectory(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("Symlinks not fully supported on Windows")
	}
	
	tempDir := createTempDir("test_skill_")
	defer removeTempDir(tempDir)
	
	skillDir := createSkill(tempDir, "symlink-dir-skill")
	outsideDir := filepath.Join(tempDir, "outside")
	os.Mkdir(outsideDir, 0755)
	secretPath := filepath.Join(outsideDir, "secret.txt")
	os.WriteFile(secretPath, []byte("secret\n"), 0644)
	link := filepath.Join(skillDir, "docs")
	outDir := filepath.Join(tempDir, "out")
	os.Mkdir(outDir, 0755)
	
	err := os.Symlink(outsideDir, link)
	if err != nil {
		t.Skip("Symlink unsupported on this platform")
	}
	
	result := packageSkill(skillDir, outDir)
	if result == "" {
		t.Fatal("Expected non-nil result")
	}
	
	skillFile := filepath.Join(outDir, "symlink-dir-skill.skill")
	names, err := getZipEntries(skillFile)
	if err != nil {
		t.Fatalf("Error reading zip: %v", err)
	}
	
	if !names["symlink-dir-skill/SKILL.md"] {
		t.Error("Missing SKILL.md in archive")
	}
	if !names["symlink-dir-skill/script.py"] {
		t.Error("Missing script.py in archive")
	}
	if names["symlink-dir-skill/docs/secret.txt"] {
		t.Error("Should not include files from symlinked directory")
	}
}

func TestRejectsResolvedPathOutsideSkillRoot(t *testing.T) {
	tempDir := createTempDir("test_skill_")
	defer removeTempDir(tempDir)
	
	skillDir := createSkill(tempDir, "escape-skill")
	outDir := filepath.Join(tempDir, "out")
	os.Mkdir(outDir, 0755)
	
	// Save original function and replace with mock
	originalIsWithin := isWithinFunc
	isWithinFunc = func(pathObj, root string) bool {
		if filepath.Base(pathObj) == "script.py" {
			return false
		}
		return originalIsWithin(pathObj, root)
	}
	defer func() {
		isWithinFunc = originalIsWithin
	}()
	
	result := packageSkill(skillDir, outDir)
	if result != "" {
		t.Fatal("Expected nil result when path validation fails")
	}
}

func TestAllowsNestedRegularFiles(t *testing.T) {
	tempDir := createTempDir("test_skill_")
	defer removeTempDir(tempDir)
	
	skillDir := createSkill(tempDir, "nested-skill")
	nested := filepath.Join(skillDir, "lib", "helpers")
	os.MkdirAll(nested, 0755)
	utilPath := filepath.Join(nested, "util.py")
	utilContent := "def run():\n    return 1\n"
	os.WriteFile(utilPath, []byte(utilContent), 0644)
	outDir := filepath.Join(tempDir, "out")
	os.Mkdir(outDir, 0755)
	
	result := packageSkill(skillDir, outDir)
	if result == "" {
		t.Fatal("Expected non-nil result")
	}
	
	skillFile := filepath.Join(outDir, "nested-skill.skill")
	names, err := getZipEntries(skillFile)
	if err != nil {
		t.Fatalf("Error reading zip: %v", err)
	}
	
	if !names["nested-skill/lib/helpers/util.py"] {
		t.Error("Missing nested util.py in archive")
	}
}

func TestSkipsOutputArchiveWhenOutputDirIsSkillDir(t *testing.T) {
	tempDir := createTempDir("test_skill_")
	defer removeTempDir(tempDir)
	
	skillDir := createSkill(tempDir, "self-output-skill")
	
	result := packageSkill(skillDir, skillDir)
	if result == "" {
		t.Fatal("Expected non-nil result")
	}
	
	skillFile := filepath.Join(skillDir, "self-output-skill.skill")
	if !fileExists(skillFile) {
		t.Fatal("Skill file was not created")
	}
	
	names, err := getZipEntries(skillFile)
	if err != nil {
		t.Fatalf("Error reading zip: %v", err)
	}
	
	if !names["self-output-skill/SKILL.md"] {
		t.Error("Missing SKILL.md in archive")
	}
	if !names["self-output-skill/script.py"] {
		t.Error("Missing script.py in archive")
	}
	if names["self-output-skill/self-output-skill.skill"] {
		t.Error("Should not include output archive in itself")
	}
}

// Main package skill implementation
func packageSkill(skillPath, outputPath string) string {
	// Validate skill first
	valid, msg := fakeValidateSkill(skillPath)
	if !valid {
		fmt.Printf("Skill validation failed: %s\n", msg)
		return ""
	}
	
	// Create output directory if it doesn't exist
	os.MkdirAll(outputPath, 0755)
	
	// Get skill name from directory
	skillName := filepath.Base(skillPath)
	outputFile := filepath.Join(outputPath, skillName+".skill")
	
	// If output path is the same as skill path, we need to be careful
	// not to include the output file in itself
	var excludeFile string
	if outputPath == skillPath {
		excludeFile = outputFile
	}
	
	// Create zip archive
	zipFile, err := os.Create(outputFile)
	if err != nil {
		fmt.Printf("Failed to create output file: %v\n", err)
		return ""
	}
	defer zipFile.Close()
	
	zipWriter := zip.NewWriter(zipFile)
	defer zipWriter.Close()
	
	// Walk through skill directory and add files to archive
	err = filepath.Walk(skillPath, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		
		// Skip directories
		if info.IsDir() {
			return nil
		}
		
		// Skip symlinks
		if info.Mode()&os.ModeSymlink != 0 {
			return nil
		}
		
		// Skip the output file itself if it would be in the skill dir
		if path == excludeFile {
			return nil
		}
		
		// Check if path is within skill root (security check)
		if !isWithin(path, skillPath) {
			return fmt.Errorf("path escapes skill root: %s", path)
		}
		
		// Open file
		file, err := os.Open(path)
		if err != nil {
			return err
		}
		defer file.Close()
		
		// Get relative path for archive entry
		relPath, err := filepath.Rel(skillPath, path)
		if err != nil {
			return err
		}
		
		// Create zip header
		header, err := zip.FileInfoHeader(info, "")
		if err != nil {
			return err
		}
		header.Name = filepath.ToSlash(filepath.Join(skillName, relPath))
		
		// Add file to archive
		writer, err := zipWriter.CreateHeader(header)
		if err != nil {
			return err
		}
		
		_, err = io.Copy(writer, file)
		return err
	})
	
	if err != nil {
		fmt.Printf("Failed to create archive: %v\n", err)
		return ""
	}
	
	return outputFile
}

// Security function to check if a path is within a root directory
var isWithinFunc = isWithin

func isWithin(path, root string) bool {
	// Convert to absolute paths
	pathAbs, err := filepath.Abs(path)
	if err != nil {
		return false
	}
	
	rootAbs, err := filepath.Abs(root)
	if err != nil {
		return false
	}
	
	// Resolve any symlinks
	pathClean, err := filepath.EvalSymlinks(pathAbs)
	if err != nil {
		// If we can't resolve symlinks, use cleaned path
		pathClean = filepath.Clean(pathAbs)
	}
	
	rootClean, err := filepath.EvalSymlinks(rootAbs)
	if err != nil {
		// If we can't resolve symlinks, use cleaned path
		rootClean = filepath.Clean(rootAbs)
	}
	
	// Check if pathClean is within rootClean
	return strings.HasPrefix(pathClean, rootClean+string(filepath.Separator)) || pathClean == rootClean
}

func main() {
	// Run tests
	tests := []testing.InternalTest{
		{"TestPackagesNormalFiles", TestPackagesNormalFiles},
		{"TestSkipsSymlinkToExternalFile", TestSkipsSymlinkToExternalFile},
		{"TestSkipsSymlinkDirectory", TestSkipsSymlinkDirectory},
		{"TestRejectsResolvedPathOutsideSkillRoot", TestRejectsResolvedPathOutsideSkillRoot},
		{"TestAllowsNestedRegularFiles", TestAllowsNestedRegularFiles},
		{"TestSkipsOutputArchiveWhenOutputDirIsSkillDir", TestSkipsOutputArchiveWhenOutputDirIsSkillDir},
	}
	
	testing.Main(
		func(pat, str string) (bool, error) { return true, nil },
		tests,
		nil,
		nil,
	)
}
