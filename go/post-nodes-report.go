// abstraction-provenance: {"artifact_sha256": "36b4baa169717817dcaa55db96e054d46560f1d2654e11b8eef628f9a7a27ae3", "source_sha256": "04afaeaf031d1de3a9c71606dba8c1d6ea78b3b575d8ecf94af9256d4dc3886d", "target_language": "go"}
// post-nodes-report.js — portiert nach go
// Quelle: javascript, OpenClaw@gateway1:scripts/post-nodes-report.js
// auch in: OpenClaw@gateway2:scripts/post-nodes-report.js
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"fmt"
	"io/ioutil"
	"log"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

// Pfade
var (
	DASHBOARD_PATH = filepath.Join("..", "dashboards", "nodes-overview.md")
	REPORT_LOG     = filepath.Join("..", "logs", "nodes-report.log")
)

// Farbcodes
const (
	green  = "\033[32m"
	yellow = "\033[33m"
	red    = "\033[31m"
	reset  = "\033[0m"
)

func postReport() {
	// Lese den Inhalt der Dashboard-Datei
	content, err := ioutil.ReadFile(DASHBOARD_PATH)
	if err != nil {
		fmt.Printf("%s❌ Fehler beim Lesen der Dashboard-Datei:%s %v\n", red, reset, err)
		return
	}

	// Bereite den Inhalt für die Nachricht vor
	escapedContent := strings.ReplaceAll(string(content), "\n", "\\n")
	escapedContent = strings.ReplaceAll(escapedContent, "\"", "\\\"")

	// Erstelle den OpenClaw-Befehl
	messageCmd := fmt.Sprintf("openclaw message send --target=main --message \"%s\"", escapedContent)

	// Führe den Befehl aus
	cmd := exec.Command("sh", "-c", messageCmd)
	output, err := cmd.CombinedOutput()

	// Protokolliere das Ergebnis
	timestamp := time.Now().Format(time.RFC3339)
	if err != nil {
		fmt.Printf("%s❌ Fehler beim Senden der Nachricht:%s %s\n", red, reset, string(output))
		logToFile(fmt.Sprintf("[%s] Failed to post: %s\n", timestamp, err.Error()))
	} else {
		fmt.Printf("%s✅ Report erfolgreich im 'main'-Channel gepostet.%s\n", green, reset)
		logToFile(fmt.Sprintf("[%s] Report posted.\n", timestamp))
	}
}

func logToFile(entry string) {
	file, err := os.OpenFile(REPORT_LOG, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0644)
	if err != nil {
		log.Printf("Fehler beim Öffnen der Log-Datei: %v", err)
		return
	}
	defer file.Close()

	if _, err := file.WriteString(entry); err != nil {
		log.Printf("Fehler beim Schreiben in die Log-Datei: %v", err)
	}
}

func main() {
	fmt.Printf("%s📤 Sende Nodes-Übersicht in 'main'...%s\n", yellow, reset)
	postReport()
}
