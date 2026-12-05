// abstraction-provenance: {"artifact_sha256": "d74644c095329aba603a8763047ebd362e54d485c9287af4cebdb3994122fd26", "source_sha256": "1a472288a0369d1ab50d7682ef1fd8fb0f3252b751dcc14dceeea89b1522ec52", "target_language": "go"}
// ABSTRACTIONS_MANAGER.py — portiert nach go
// Quelle: python, OpenClaw@gateway2:skills/script-abstractions-manager/scripts/ABSTRACTIONS_MANAGER.py
// Erzeugt: 2026-12-05 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"fmt"
	"os"
	"os/exec"
)

// Kanonischer Pfad zum Abstractions Manager.
const kanonischerManager = "/home/openclaw/.openclaw/workspace/abstractions/ABSTRACTIONS_MANAGER.py"

func main() {
	// Entspricht Path.is_file(): existiert und ist keine Verzeichnis.
	info, err := os.Stat(kanonischerManager)
	if err != nil || info.IsDir() {
		fmt.Fprintf(os.Stderr, "Kanonischer Abstractions Manager fehlt: %s\n", kanonischerManager)
		os.Exit(1)
	}

	// Entspricht runpy.run_path(..., run_name="__main__"): Skript als Hauptprogramm ausfuehren.
	cmd := exec.Command("python3", kanonischerManager)
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr

	if err := cmd.Run(); err != nil {
		if exitErr, ok := err.(*exec.ExitError); ok {
			os.Exit(exitErr.ExitCode())
		}
		fmt.Fprintf(os.Stderr, "%v\n", err)
		os.Exit(1)
	}
}
