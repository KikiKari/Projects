// abstraction-provenance: {"artifact_sha256": "cf7b55f54bc39be8c64fdd909f89384b8d2c141b5ad5df6e5bcebc80d326ad5c", "source_sha256": "580708ba8136a21db9caeff52911141c9a4f2ed6daed6f9b9dacaaf4beae3f0b", "target_language": "go"}
// setup-xvfb-node2.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/setup-xvfb-node2.sh
// auch in: OpenClaw@gateway2:scripts/setup-xvfb-node2.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Xvfb Setup für Node 2 (Netcup VPS)
// Erstellt: 2026-04-09

package main

import (
	"fmt"
	"log"
	"os"
	"os/exec"
	"strings"
)

func main() {
	fmt.Println("=== Xvfb + Chromium Setup für Node 2 ===")

	// Update & Install
	if err := runCommand("sudo", "apt-get", "update"); err != nil {
		log.Fatal(err)
	}

	packages := []string{
		"xvfb",
		"chromium-browser",
		"chromium-chromedriver",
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
	if err := runCommand("sudo", args...); err != nil {
		log.Fatal(err)
	}

	// Xvfb Systemd Service erstellen
	xvfbService := `[Unit]
Description=X Virtual Framebuffer
After=network.target

[Service]
Type=simple
User=openclaw
ExecStart=/usr/bin/Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
`

	if err := os.WriteFile("/etc/systemd/system/xvfb.service", []byte(xvfbService), 0644); err != nil {
		log.Fatal(err)
	}

	// Service aktivieren
	if err := runCommand("sudo", "systemctl", "daemon-reload"); err != nil {
		log.Fatal(err)
	}

	if err := runCommand("sudo", "systemctl", "enable", "xvfb"); err != nil {
		log.Fatal(err)
	}

	if err := runCommand("sudo", "systemctl", "start", "xvfb"); err != nil {
		log.Fatal(err)
	}

	fmt.Println("=== Xvfb läuft auf DISPLAY :99 ===")
	fmt.Println("Chromium Version:")

	cmd := exec.Command("chromium-browser", "--version")
	output, err := cmd.CombinedOutput()
	if err != nil {
		fmt.Println("Chromium nicht gefunden")
	} else {
		fmt.Print(string(output))
	}

	fmt.Println("=== Setup abgeschlossen ===")
}

func runCommand(name string, args ...string) error {
	cmd := exec.Command(name, args...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	return cmd.Run()
}
