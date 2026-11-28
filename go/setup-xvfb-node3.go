// abstraction-provenance: {"artifact_sha256": "a22fabc6c1b7647282552d0315a683c8ff38a392f83d56eb4b9c9f8c6721a91c", "source_sha256": "f85931ea8f1a58309ac3ba2c5899fd4b8f2c55777f90b132269efd74bb35362b", "target_language": "go"}
// setup-xvfb-node3.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node3.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node3.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Xvfb Setup für Node 3 (xNetX VPS)
// Erstellt: 2026-04-09
// Hinweis: Altes VNC-Setup wird entfernt

package main

import (
	"fmt"
	"log"
	"os"
	"os/exec"
	"strings"
)

func main() {
	fmt.Println("=== Xvfb + Chromium Setup für Node 3 ===")
	fmt.Println("=== Entferne altes VNC-Setup ===")

	// Altes VNC stoppen & entfernen (falls vorhanden)
	runCommandIgnoreError("sudo", "systemctl", "stop", "vncserver@*")
	runCommandIgnoreError("sudo", "systemctl", "disable", "vncserver@*")
	runCommandIgnoreError("sudo", "apt-get", "remove", "-y", "tightvncserver", "tigervnc-standalone-server")
	
	// Entferne VNC Dateien
	os.RemoveAll(os.Getenv("HOME") + "/.vnc")
	os.RemoveAll("/tmp/.X11-unix/X*")

	fmt.Println("=== Installiere Xvfb + Chromium ===")

	// Update & Install
	runCommand("sudo", "apt-get", "update")
	
	packages := []string{
		"xvfb",
		"chromium",
		"chromium-driver",
		"fonts-liberation",
		"libappindicator3-1",
		"libasound2",
		"libatk-bridge2.0-0",
		"libatk1.0-0",
		"libcups2",
		"libgtk-3-0",
		"libnspr4",
		"libnss3",
		"libxss1",
		"xdg-utils",
	}
	
	args := append([]string{"apt-get", "install", "-y"}, packages...)
	runCommand("sudo", args...)

	// Xvfb Systemd Service erstellen
	xvfbServiceContent := `[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
`

	err := os.WriteFile("/etc/systemd/system/xvfb.service", []byte(xvfbServiceContent), 0644)
	if err != nil {
		log.Fatalf("Fehler beim Schreiben der xvfb.service Datei: %v", err)
	}

	// Service aktivieren
	runCommand("sudo", "systemctl", "daemon-reload")
	runCommand("sudo", "systemctl", "enable", "xvfb")
	runCommand("sudo", "systemctl", "start", "xvfb")

	fmt.Println("=== Xvfb läuft auf DISPLAY :99 ===")
	fmt.Println("Chromium Version:")

	cmd := exec.Command("chromium", "--version")
	output, err := cmd.Output()
	if err != nil {
		fmt.Println("Chromium nicht gefunden")
	} else {
		fmt.Print(string(output))
	}

	fmt.Println("=== Setup abgeschlossen ===")
	fmt.Println("=== Altes VNC-Setup wurde entfernt ===")
}

func runCommand(name string, arg ...string) {
	cmd := exec.Command(name, arg...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	
	err := cmd.Run()
	if err != nil {
		log.Fatalf("Fehler beim Ausführen von %s %s: %v", name, strings.Join(arg, " "), err)
	}
}

func runCommandIgnoreError(name string, arg ...string) {
	cmd := exec.Command(name, arg...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	cmd.Run() // Ignoriere Fehler
}
