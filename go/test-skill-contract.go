// abstraction-provenance: {"artifact_sha256": "39fdcd6e52733027ca1949745bc48327029643c72e9e9619dfd03eef0e04ed23", "source_sha256": "52709dca38d61501a989fba7ce5eedd4fbb1040b9b9c198b0a023780aebacf80", "target_language": "go"}
// test-skill-contract.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:skills/tiktok-live-mon/scripts/test-skill-contract.py
// Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

// Regression checks for /tiktok_live_mon routing and monitor actions.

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
	SKILL       = filepath.Join(filepath.Dir(os.Args[0]), "..", "SKILL.md")
	DISPATCHER  = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok_dispatch.py url @name --quality auto --json"
	CONTROLLER  = "/home/openclaw/.openclaw/workspace/tiktok-monitor/tiktok-monitorctl.sh"
	text        string
	normalizedText string
)

func init() {
	data, err := ioutil.ReadFile(SKILL)
	if err != nil {
		panic(fmt.Sprintf("Failed to read SKILL.md: %v", err))
	}
	text = string(data)
	normalizedText = strings.Join(strings.Fields(text), " ")
}

func TestBareHandleUsesDispatcherAsFirstToolCall(t *testing.T) {
	if !strings.Contains(normalizedText, "dispatcher exec must be the first tool call") {
		t.Error("Missing: dispatcher exec must be the first tool call")
	}
	if !strings.Contains(text, DISPATCHER) {
		t.Errorf("Missing: %s", DISPATCHER)
	}
	if !strings.Contains(text, "A bare handle never starts a daemon") {
		t.Error("Missing: A bare handle never starts a daemon")
	}
}

func TestSlashCommandBypassesTheModel(t *testing.T) {
	expected := []string{
		"command-dispatch: tool",
		"command-tool: tiktok_live_mon_command",
		"command-arg-mode: raw",
	}
	for _, exp := range expected {
		if !strings.Contains(text, exp) {
			t.Errorf("Missing: %s", exp)
		}
	}
}

func TestNoPreliminaryPlaywrightOrDependencyProbe(t *testing.T) {
	expected := []string{
		"Before this dispatcher call, do not invoke or inspect",
		"`tiktok-check-profile.js`",
		"Do not attempt to install or repair browser dependencies",
		"failed preliminary tool call",
	}
	for _, exp := range expected {
		if !strings.Contains(normalizedText, exp) {
			t.Errorf("Missing: %s", exp)
		}
	}
}

func TestDirectExecWithoutShellWrapper(t *testing.T) {
	expected := []string{
		"Invoke that executable directly as the exec command",
		"Do not invoke `bash`",
		"`bash -lc`",
		"wrapper must not be attempted in the first place",
	}
	for _, exp := range expected {
		if !strings.Contains(normalizedText, exp) {
			t.Errorf("Missing: %s", exp)
		}
	}
}

func TestSuccessJsonWinsOverTrailingDiagnostics(t *testing.T) {
	expected := []string{
		"display the final stdout JSON before trailing stderr diagnostics",
		"regardless of its visual position",
		"the tool execution succeeded",
		"Never replace such a result with a generic tool-failure message",
		"`node_available`",
	}
	for _, exp := range expected {
		if !strings.Contains(normalizedText, exp) {
			t.Errorf("Missing: %s", exp)
		}
	}
}

func TestRunningDispatcherIsPolledWithoutRestart(t *testing.T) {
	expected := []string{
		"Start exactly one dispatcher exec per request",
		"do not rerun exec",
		`sessionId: "NAME"`,
		"Continue polling that same name until completion",
	}
	for _, exp := range expected {
		if !strings.Contains(text, exp) {
			t.Errorf("Missing: %s", exp)
		}
	}
}

func TestMonitorActionsRemainControllerBacked(t *testing.T) {
	actions := []string{"start", "status", "stop"}
	for _, action := range actions {
		expected := fmt.Sprintf("%s %s @name", CONTROLLER, action)
		if !strings.Contains(text, expected) {
			t.Errorf("Missing: %s", expected)
		}
	}
	if !strings.Contains(text, "prevents duplicate active monitors") {
		t.Error("Missing: prevents duplicate active monitors")
	}
	if !strings.Contains(text, "Without the current word `start`") {
		t.Error("Missing: Without the current word `start`")
	}
}

func TestOneShotResponseContractCoversAllStatuses(t *testing.T) {
	legacy := "@<handle> is currently <OFFLINE|RESTRICTED|OVERLOADED|TECHNICAL_ERROR> on TikTok.\nVLC/MPV: not available\nMethod: <method>"
	if !strings.Contains(text, legacy) {
		t.Error("Missing legacy format")
	}
	liveFormat := "@<handle> is currently LIVE on TikTok.\nTitel: <room.title>"
	if !strings.Contains(text, liveFormat) {
		t.Error("Missing live format")
	}
	
	expected := []string{
		"Stream-URLs:",
		"<label> (HLS):",
		"<label> (FLV):",
		"exactly one URL and nothing else",
		"No raw URL appears in plain text",
	}
	normalized := strings.Join(strings.Fields(text), " ")
	for _, exp := range expected {
		if !strings.Contains(normalized, exp) {
			t.Errorf("Missing: %s", exp)
		}
	}
	
	statuses := []string{
		"live", "offline", "restricted", "overloaded",
		"dependency_missing", "technical_error",
	}
	for _, status := range statuses {
		if !strings.Contains(text, status) {
			t.Errorf("Missing status: %s", status)
		}
	}
}

func TestInvalidCurrentInputIsNotTakenFromHistory(t *testing.T) {
	if !strings.Contains(text, "Derive the action, handle, hours, and poll interval only") {
		t.Error("Missing derivation instruction")
	}
	if !strings.Contains(text, "Never take them from") {
		t.Error("Missing history warning")
	}
}

func TestMain(m *testing.M) {
	// Run all tests
	exitCode := m.Run()
	os.Exit(exitCode)
}
