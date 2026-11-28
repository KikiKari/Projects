// abstraction-provenance: {"artifact_sha256": "e41560564580b573ecfedd5bc800108eb316daee4d0402752b47f045d3b54458", "source_sha256": "35c6a650bdc5195a41139262f744b408f233414f4d7c10d1f8e5c64246f71695", "target_language": "go"}
// sandbox-vpn.sh — portiert nach go
// Quelle: shell, Onboarding@main:scripts/sandbox-vpn.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"time"
)

// Bringt die Sandbox reproduzierbar in das Tailscale-Tailnet des Nutzers —
// als Brücke am Agent-MITM-Proxy vorbei (sauberer Egress via SOCKS5) und mit
// Tailscale-SSH, damit die eigenen Geräte des Nutzers in die Sandbox kommen.
//
// Nutzt den WIEDERVERWENDBAREN Auth-Key aus der .env (nichts committet).
// userspace-networking: verändert NICHT die Host-Routen/den Agent-Proxy dieser
// Session; stellt einen SOCKS5-Proxy auf localhost:1055 bereit.
//
// Aufruf: scripts/sandbox-vpn.sh   (idempotent; No-op ohne Auth-Key/tailscale)

func main() {
	// Change to the parent directory
	err := os.Chdir(filepath.Join(filepath.Dir(os.Args[0]), ".."))
	if err != nil {
		log.Fatalf("Failed to change directory: %v", err)
	}

	// Read Auth-Key from .env (without sourcing entire .env)
	key := ""
	if _, err := os.Stat(".env"); err == nil {
		file, err := os.Open(".env")
		if err != nil {
			log.Printf("WARNING: Could not open .env file: %v", err)
		} else {
			defer file.Close()
			scanner := bufio.NewScanner(file)
			for scanner.Scan() {
				line := scanner.Text()
				if strings.HasPrefix(line, `TAILSCALE_AUTH_KEY="`) {
					key = strings.TrimPrefix(line, `TAILSCALE_AUTH_KEY="`)
					key = strings.TrimSuffix(key, `"`)
					break
				}
			}
		}
	}

	if key == "" {
		fmt.Println("[sandbox-vpn] kein TAILSCALE_AUTH_KEY in .env — überspringe VPN")
		os.Exit(0)
	}

	// Install Tailscale if not present
	if !commandExists("tailscale") {
		fmt.Println("[sandbox-vpn] installiere Tailscale …")
		installTailscale()
	}

	// Start tailscaled in userspace mode (SOCKS5 + HTTP-Proxy for Tailnet-Egress)
	if !isTailscaleRunning() {
		fmt.Println("[sandbox-vpn] starte tailscaled (userspace, SOCKS5 localhost:1055) …")
		startTailscaled()
		time.Sleep(4 * time.Second)
	}

	// Join Tailnet with Tailscale-SSH enabled
	if !isInTailnet() {
		fmt.Println("[sandbox-vpn] tailscale up (hostname=claude-sandbox, --ssh) …")
		runCommand("tailscale", "up", "--authkey="+key, "--hostname=claude-sandbox", "--ssh", "--accept-routes")
	} else {
		runCommand("tailscale", "set", "--ssh")
	}

	if isTailscaleRunning() {
		ip := getTailscaleIP()
		fmt.Printf("[sandbox-vpn] im Tailnet: claude-sandbox %s · SSH aktiv · SOCKS5 localhost:1055\n", ip)
	}
	os.Exit(0)
}

func commandExists(cmd string) bool {
	_, err := exec.LookPath(cmd)
	return err == nil
}

func installTailscale() {
	// Download and run the Tailscale install script
	resp, err := http.Get("https://tailscale.com/install.sh")
	if err != nil {
		fmt.Printf("[sandbox-vpn] WARNUNG: Tailscale-Install fehlgeschlagen: %v\n", err)
		os.Exit(0)
	}
	defer resp.Body.Close()

	// Save the script to a temporary file
	tmpFile, err := os.CreateTemp("", "install-tailscale-*.sh")
	if err != nil {
		fmt.Printf("[sandbox-vpn] WARNUNG: Tailscale-Install fehlgeschlagen: %v\n", err)
		os.Exit(0)
	}
	defer os.Remove(tmpFile.Name())

	_, err = io.Copy(tmpFile, resp.Body)
	if err != nil {
		fmt.Printf("[sandbox-vpn] WARNUNG: Tailscale-Install fehlgeschlagen: %v\n", err)
		os.Exit(0)
	}
	tmpFile.Close()

	// Make it executable and run it
	if runtime.GOOS != "windows" {
		os.Chmod(tmpFile.Name(), 0755)
		cmd := exec.Command("sh", tmpFile.Name())
		cmd.Stdout = os.Stdout
		cmd.Stderr = os.Stderr
		err = cmd.Run()
		if err != nil {
			fmt.Printf("[sandbox-vpn] WARNUNG: Tailscale-Install fehlgeschlagen: %v\n", err)
			os.Exit(0)
		}
	}
}

func isTailscaleRunning() bool {
	cmd := exec.Command("tailscale", "status")
	err := cmd.Run()
	return err == nil
}

func startTailscaled() {
	// Create state directory
	os.MkdirAll("/var/lib/tailscale", 0755)

	// Start tailscaled in background
	cmd := exec.Command("tailscaled",
		"--tun=userspace-networking",
		"--socks5-server=localhost:1055",
		"--outbound-http-proxy-listen=localhost:1056",
		"--statedir=/var/lib/tailscale")

	// Redirect output to log file
	logFile, _ := os.Create("/tmp/tailscaled.log")
	cmd.Stdout = logFile
	cmd.Stderr = logFile

	// Run in background
	cmd.Start()
}

func isInTailnet() bool {
	cmd := exec.Command("tailscale", "status")
	output, err := cmd.Output()
	if err != nil {
		return false
	}
	return strings.Contains(string(output), "claude-sandbox")
}

func runCommand(name string, args ...string) {
	cmd := exec.Command(name, args...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	err := cmd.Run()
	if err != nil {
		fmt.Printf("[sandbox-vpn] WARNUNG: %s fehlgeschlagen\n", name)
	}
}

func getTailscaleIP() string {
	cmd := exec.Command("tailscale", "ip", "-4")
	output, err := cmd.Output()
	if err != nil {
		return "?"
	}
	lines := strings.Split(strings.TrimSpace(string(output)), "\n")
	if len(lines) > 0 {
		return strings.TrimSpace(lines[0])
	}
	return "?"
}
