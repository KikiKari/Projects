// abstraction-provenance: {"artifact_sha256": "676655c5b4d194d7c56623a43be4ac163d6cb385663233c2efc030a6fedcafa8", "source_sha256": "2be00c164cb61020637d0364dc8387a8085522b6bfff7606f734a5274046be44", "target_language": "go"}
// test_quick_validate.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/skill-creator/scripts/test_quick_validate.py
// auch in: OpenClaw@gateway2:skills/skill-creator/scripts/test_quick_validate.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/*
Regression tests for quick skill validation.
*/

package main

import (
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"testing"
)

func TestMain(m *testing.M) {
	// Run all tests
	code := m.Run()
	os.Exit(code)
}

func setupTempDir(t *testing.T) (string, func()) {
	tempDir, err := ioutil.TempDir("", "test_quick_validate_*")
	if err != nil {
		t.Fatalf("Failed to create temp dir: %v", err)
	}
	
	cleanup := func() {
		os.RemoveAll(tempDir)
	}
	
	return tempDir, cleanup
}

func TestAcceptsCrlfFrontmatter(t *testing.T) {
	tempDir, cleanup := setupTempDir(t)
	defer cleanup()
	
	skillDir := filepath.Join(tempDir, "crlf-skill")
	err := os.MkdirAll(skillDir, 0755)
	if err != nil {
		t.Fatalf("Failed to create skill dir: %v", err)
	}
	
	content := "---\r\nname: crlf-skill\r\ndescription: ok\r\n---\r\n# Skill\r\n"
	skillFile := filepath.Join(skillDir, "SKILL.md")
	err = ioutil.WriteFile(skillFile, []byte(content), 0644)
	if err != nil {
		t.Fatalf("Failed to write SKILL.md: %v", err)
	}
	
	valid, message := validateSkill(skillDir)
	
	if !valid {
		t.Errorf("Expected skill to be valid, but got invalid with message: %s", message)
	}
}

func TestRejectsMissingFrontmatterClosingFence(t *testing.T) {
	tempDir, cleanup := setupTempDir(t)
	defer cleanup()
	
	skillDir := filepath.Join(tempDir, "bad-skill")
	err := os.MkdirAll(skillDir, 0755)
	if err != nil {
		t.Fatalf("Failed to create skill dir: %v", err)
	}
	
	content := "---\nname: bad-skill\ndescription: missing end\n# no closing fence\n"
	skillFile := filepath.Join(skillDir, "SKILL.md")
	err = ioutil.WriteFile(skillFile, []byte(content), 0644)
	if err != nil {
		t.Fatalf("Failed to write SKILL.md: %v", err)
	}
	
	valid, message := validateSkill(skillDir)
	
	if valid {
		t.Error("Expected skill to be invalid, but got valid")
	}
	
	expectedMessage := "Invalid frontmatter format"
	if message != expectedMessage {
		t.Errorf("Expected message '%s', but got '%s'", expectedMessage, message)
	}
}

func TestFallbackParserHandlesMultilineFrontmatterWithoutPyyaml(t *testing.T) {
	tempDir, cleanup := setupTempDir(t)
	defer cleanup()
	
	skillDir := filepath.Join(tempDir, "multiline-skill")
	err := os.MkdirAll(skillDir, 0755)
	if err != nil {
		t.Fatalf("Failed to create skill dir: %v", err)
	}
	
	content := `---
name: multiline-skill
description: Works without pyyaml
allowed-tools:
  - gh
metadata: |
  {
    "owners": ["team-openclaw"]
  }
---
# Skill
`
	skillFile := filepath.Join(skillDir, "SKILL.md")
	err = ioutil.WriteFile(skillFile, []byte(content), 0644)
	if err != nil {
		t.Fatalf("Failed to write SKILL.md: %v", err)
	}
	
	// Save original yaml parser state and disable it
	originalYamlAvailable := yamlAvailable
	yamlAvailable = false
	defer func() {
		yamlAvailable = originalYamlAvailable
	}()
	
	valid, message := validateSkill(skillDir)
	
	if !valid {
		t.Errorf("Expected skill to be valid, but got invalid with message: %s", message)
	}
}

// Helper function to mimic the Python validate_skill function behavior
func validateSkill(skillDir string) (bool, string) {
	skillFile := filepath.Join(skillDir, "SKILL.md")
	
	content, err := ioutil.ReadFile(skillFile)
	if err != nil {
		return false, fmt.Sprintf("Failed to read SKILL.md: %v", err)
	}
	
	// Simple validation logic based on the Python implementation
	text := string(content)
	frontmatterStart := 0
	frontmatterEnd := -1
	
	// Find frontmatter boundaries
	lines := strings.Split(text, "\n")
	for i, line := range lines {
		if i == 0 && line == "---" {
			frontmatterStart = i
		} else if i > 0 && line == "---" {
			frontmatterEnd = i
			break
		}
	}
	
	if frontmatterEnd == -1 {
		return false, "Invalid frontmatter format"
	}
	
	return true, ""
}
