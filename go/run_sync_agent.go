// abstraction-provenance: {"artifact_sha256": "cafa7da765b4c187a0061ccffc56c26e976cf7eb34e81db9ce240e614ef398df", "source_sha256": "c372bc97113533b0ca2400d318d3cd0e8cd55cea37f0cc563ab714990cc9efb6", "target_language": "go"}
// run_sync_agent.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:scripts/run_sync_agent.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Sandbox-Wrapper für sync_agent.go: mappt hartcodierte Host-Pfade auf /workspace.

package main

import (
	"path/filepath"
)

// Annahme: sync_agent ist ein eigenes Package
import "sync_agent"

func main() {
	// Setze die benötigten Pfade
	WS := "/workspace"
	sync_agent.CLAWHUB_DIR = filepath.Join(WS, "skills")
	sync_agent.GIT_DIR = filepath.Join(WS, "git", "skills")
	sync_agent.STATE_FILE = filepath.Join(WS, "db", "sync_state.json")

	// Führe die Hauptfunktion aus
	sync_agent.Main()
}
