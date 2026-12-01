// abstraction-provenance: {"artifact_sha256": "257999786997d1980dfd631eb59d9aab81176ae12b214eab3b63c03c8366e196", "source_sha256": "64297ef9b400250b2cfb53d75e35daf204c220029d88245275060a187eff771e", "target_language": "go"}
// test-skill-contract.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

/* Regression checks for the documented /tiktok_live normal flow. */

package main

import (
	"fmt"
	"io/ioutil"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

var (
	SKILL           string
	CANONICAL_COMMAND string
	NODE_COMMAND      string
)

func init() {
	// Initialize constants similar to Python's class-level variables
	ex, err := os.Executable()
	if err != nil {
		panic(err)
	}
	exPath := filepath.Dir(ex)
	SKILL = filepath.Join(exPath, "..", "SKILL.md")
	CANONICAL_COMMAND = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @handle --quality auto --json"
	NODE_COMMAND = CANONICAL_COMMAND
}

type SkillContractTests struct {
	text           string
	normalizedText string
}

func (sct *SkillContractTests) setup() error {
	content, err := ioutil.ReadFile(SKILL)
	if err != nil {
		return err
	}
	sct.text = string(content)
	sct.normalizedText = strings.Join(strings.Fields(sct.text), " ")
	return nil
}

func TestDispatcherIsTheDocumentedFirstAction(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	if !strings.Contains(sct.text, "Make the existing dispatcher the first action") {
		t.Error("Missing 'Make the existing dispatcher the first action'")
	}
	if !strings.Contains(sct.normalizedText, "first tool call of the request") {
		t.Error("Missing 'first tool call of the request'")
	}
	count := strings.Count(sct.text, CANONICAL_COMMAND)
	if count != 2 {
		t.Errorf("Expected 2 occurrences of CANONICAL_COMMAND, got %d", count)
	}
}

func TestSlashCommandBypassesTheModel(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	expected := []string{
		"command-dispatch: tool",
		"command-tool: tiktok_live_command",
		"command-arg-mode: raw",
	}

	for _, exp := range expected {
		if !strings.Contains(sct.text, exp) {
			t.Errorf("Missing '%s'", exp)
		}
	}
}

func TestNoPreliminaryPlaywrightOrDependencyProbe(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	expected := []string{
		"Before this dispatcher call, do not invoke or inspect",
		"`tiktok-check-profile.js`",
		"Do not attempt to install or repair browser dependencies",
		"failed preliminary tool call",
	}

	for _, exp := range expected {
		if !strings.Contains(sct.normalizedText, exp) {
			t.Errorf("Missing '%s'", exp)
		}
	}
}

func TestDirectExecWithoutShellWrapper(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	expected := []string{
		"Invoke that executable directly as the exec command",
		"Do not invoke `bash`",
		"`bash -lc`",
		"wrapper must not be attempted in the first place",
	}

	for _, exp := range expected {
		if !strings.Contains(sct.normalizedText, exp) {
			t.Errorf("Missing '%s'", exp)
		}
	}
}

func TestSuccessJsonWinsOverTrailingDiagnostics(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	expected := []string{
		"display the final stdout JSON before trailing stderr diagnostics",
		"regardless of its visual position",
		"the tool execution succeeded",
		"Never replace such a result with a generic tool-failure message",
		"`node_available`",
	}

	for _, exp := range expected {
		if !strings.Contains(sct.normalizedText, exp) {
			t.Errorf("Missing '%s'", exp)
		}
	}
}

func TestAutoHostAndBoundedNodeFallback(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	expected := []string{
		"tools.exec.host=auto",
		"omit both the `host` and `node` fields",
		"retry exactly once",
		"least-loaded connected paired node",
		"host=node",
		NODE_COMMAND,
		"Never replace it with",
	}

	for _, exp := range expected {
		if !strings.Contains(sct.text, exp) {
			t.Errorf("Missing '%s'", exp)
		}
	}

	if !strings.Contains(sct.normalizedText, "`technical_error`, `dependency_missing`, or `overloaded`") {
		t.Error("Missing technical error types")
	}

	if strings.Contains(sct.text, "host=gateway") {
		t.Error("Found unexpected 'host=gateway'")
	}

	if !strings.Contains(sct.text, "Never start a second node retry") {
		t.Error("Missing 'Never start a second node retry'")
	}

	if !strings.Contains(sct.text, "never\nchange the global exec host") {
		t.Error("Missing 'never change the global exec host'")
	}

	if !strings.Contains(sct.text, "runtime block occurs before the Node allowlist") {
		t.Error("Missing runtime block statement")
	}

	count := strings.Count(sct.text, CANONICAL_COMMAND)
	if count != 2 {
		t.Errorf("Expected 2 occurrences of CANONICAL_COMMAND, got %d", count)
	}
}

func TestPublicContractCoversLegacyAndRichFormats(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	legacy := "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <validated method>"
	if !strings.Contains(sct.text, legacy) {
		t.Error("Missing legacy format")
	}

	liveFormat := "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"
	if !strings.Contains(sct.text, liveFormat) {
		t.Error("Missing live format")
	}

	expected := []string{
		"Stream-URLs:",
		"<label> (HLS):",
		"<label> (FLV):",
		"Live seit: <HH:MM UTC> (<Xh Ym>)",
		"exactly one URL and nothing else",
		"degrades to the legacy three lines including the `VLC/MPV:` URL",
		"No raw URL appears in plain text",
	}

	for _, exp := range expected {
		if !strings.Contains(sct.normalizedText, exp) {
			t.Errorf("Missing '%s'", exp)
		}
	}
}

func TestExistingCapabilitiesArePreserved(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	capabilities := []string{
		"Node", "browser", "file", "directory", "configuration",
		"dependency", "diagnostic tools remain available",
	}

	for _, capability := range capabilities {
		if !strings.Contains(sct.text, capability) {
			t.Errorf("Missing capability '%s'", capability)
		}
	}
}

func TestNoResponseFlagIsDocumented(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	if strings.Contains(sct.text, "--response") {
		t.Error("Found unexpected '--response' flag")
	}
}

func TestAtomicOutputAndSynchronizedAudio(t *testing.T) {
	sct := &SkillContractTests{}
	if err := sct.setup(); err != nil {
		t.Fatalf("Failed to read file: %v", err)
	}

	expected := []string{
		"send it atomically",
		"Preserve every returned URL byte-for-byte",
		"channel voice output set to `always`",
		"Do not invoke the `tts` tool",
		"do not emit `[[tts:text]]` wrappers",
		"visible text remains the authoritative source",
	}

	for _, exp := range expected {
		if !strings.Contains(sct.normalizedText, exp) {
			t.Errorf("Missing '%s'", exp)
		}
	}
}

func main() {
	// Run all tests
	tests := []struct {
		name string
		fn   func(*testing.T)
	}{
		{"TestDispatcherIsTheDocumentedFirstAction", TestDispatcherIsTheDocumentedFirstAction},
		{"TestSlashCommandBypassesTheModel", TestSlashCommandBypassesTheModel},
		{"TestNoPreliminaryPlaywrightOrDependencyProbe", TestNoPreliminaryPlaywrightOrDependencyProbe},
		{"TestDirectExecWithoutShellWrapper", TestDirectExecWithoutShellWrapper},
		{"TestSuccessJsonWinsOverTrailingDiagnostics", TestSuccessJsonWinsOverTrailingDiagnostics},
		{"TestAutoHostAndBoundedNodeFallback", TestAutoHostAndBoundedNodeFallback},
		{"TestPublicContractCoversLegacyAndRichFormats", TestPublicContractCoversLegacyAndRichFormats},
		{"TestExistingCapabilitiesArePreserved", TestExistingCapabilitiesArePreserved},
		{"TestNoResponseFlagIsDocumented", TestNoResponseFlagIsDocumented},
		{"TestAtomicOutputAndSynchronizedAudio", TestAtomicOutputAndSynchronizedAudio},
	}

	for _, tt := range tests {
		t := &testing.T{}
		fmt.Printf("Running %s...\n", tt.name)
		tt.fn(t)
		if t.Failed() {
			fmt.Printf("FAIL: %s\n", tt.name)
			os.Exit(1)
		}
	}
	fmt.Println("All tests passed!")
}
