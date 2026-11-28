// abstraction-provenance: {"artifact_sha256": "174d8c9b723e7aa83b423afe1649cdea4667abbf3b5558344ee65feef4670d17", "source_sha256": "7b2c2cb6fd7efb0ae2db61fbe33805abf06e72ace6dee56ecc1c14b6e6bcf9cf", "target_language": "go"}
// sandbox-setup.sh — portiert nach go
// Quelle: shell, Onboarding@main:scripts/sandbox-setup.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"fmt"
	"io"
	"log"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

func main() {
	skipHeavy := len(os.Args) > 1 && os.Args[1] == "--skip-heavy"

	if err := os.Chdir(filepath.Join(filepath.Dir(os.Args[0]), "..")); err != nil {
		log.Fatalf("cd failed: %v", err)
	}

	logger := func(msg string, args ...interface{}) {
		fmt.Printf("[sandbox-setup] %s\n", fmt.Sprintf(msg, args...))
	}

	logger("Node-Dependencies (npm install) …")
	if err := runCmd("npm", "install", "--no-audit", "--no-fund"); err != nil {
		logger("FEHLER: npm install fehlgeschlagen")
		os.Exit(1)
	}

	logger("Python-Dependencies (backend/requirements-dev.txt) …")
	if err := runCmd("pip3", "install", "--quiet", "-r", "backend/requirements-dev.txt"); err != nil {
		logger("FEHLER: pip install fehlgeschlagen")
		os.Exit(1)
	}

	aptUpdated := false
	aptInstall := func(pkg, bin string) {
		if _, err := exec.LookPath(bin); err == nil {
			out, _ := exec.Command(bin, "-version").CombinedOutput()
			scanner := bufio.NewScanner(strings.NewReader(string(out)))
			var firstLine string
			if scanner.Scan() {
				firstLine = scanner.Text()
			}
			logger("%s bereits vorhanden (%s)", pkg, firstLine)
			return
		}
		logger("Installiere %s …", pkg)
		if !aptUpdated {
			if err := runCmdSilent("apt-get", "update", "-qq"); err != nil {
				logger("WARNUNG: apt-get update fehlgeschlagen")
				return
			}
			aptUpdated = true
		}
		if err := runCmdSilent("apt-get", "install", "-y", "-qq", pkg); err != nil {
			logger("WARNUNG: %s konnte nicht installiert werden (Netzwerk-Policy?) — Medien-Schritte ggf. eingeschraenkt", pkg)
		}
	}

	aptInstall("ffmpeg", "ffmpeg")
	aptInstall("imagemagick", "convert")
	if !skipHeavy {
		aptInstall("gimp", "gimp")
		aptInstall("blender", "blender")
	}

	aptInstall("xvfb", "Xvfb")
	aptInstall("x11-utils", "xdpyinfo")
	aptInstall("libnss3-tools", "certutil")

	if _, err := exec.LookPath("google-chrome-stable"); err != nil {
		logger("Installiere Google Chrome Stable …")
		tmpDeb := filepath.Join(os.TempDir(), "chrome.deb")
		defer os.Remove(tmpDeb)
		if err := downloadFile("https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb", tmpDeb); err != nil {
			logger("WARNUNG: Chrome-Download fehlgeschlagen (Netzwerk-Policy?)")
		} else {
			if err := runCmdSilent("apt-get", "install", "-y", "-qq", tmpDeb); err != nil {
				logger("WARNUNG: Chrome-Installation fehlgeschlagen")
			} else {
				out, _ := exec.Command("google-chrome-stable", "--version").CombinedOutput()
				logger("Chrome installiert: %s", strings.TrimSpace(string(out)))
			}
		}
	}

	if _, err := exec.LookPath("certutil"); err == nil {
		caBundle := "/root/.ccr/ca-bundle.crt"
		if _, err := os.Stat(caBundle); err == nil {
			nssdb := filepath.Join(os.Getenv("HOME"), ".pki/nssdb")
			os.MkdirAll(nssdb, 0755)
			exec.Command("certutil", "-d", "sql:"+nssdb, "-N", "--empty-password").Run()
			out, _ := exec.Command("certutil", "-d", "sql:"+nssdb, "-L").CombinedOutput()
			if !strings.Contains(string(out), "ccr-proxy-ca") {
				if err := runCmdSilent("certutil", "-d", "sql:"+nssdb, "-A", "-t", "C,,", "-n", "ccr-proxy-ca", "-i", caBundle); err != nil {
					logger("Proxy-CA in Chrome-NSS-Store importiert")
				}
			}
		}
	}

	if _, err := os.Stat("node_modules"); err == nil {
		if _, statErr := os.Stat("node_modules/playwright"); os.IsNotExist(statErr) {
			if _, lookErr := exec.LookPath("npm"); lookErr == nil {
				if err := runCmdSilent("npm", "install", "--no-audit", "--no-fund", "--no-save", "playwright"); err != nil {
					logger("WARNUNG: Playwright-npm-Install fehlgeschlagen")
				} else {
					logger("Playwright (Node) installiert")
				}
			}
		}
	}

	if _, err := exec.LookPath("git"); err == nil {
		if out, err := exec.Command("git", "rev-parse", "--is-inside-work-tree").CombinedOutput(); err == nil && strings.Contains(string(out), "true") {
			pwd, _ := os.Getwd()
			credHelper := filepath.Join(pwd, ".claude/git-credential-pat.sh")
			exec.Command("git", "config", "credential.https://x-access-token@github.com.helper", "!"+credHelper).Run()
			exec.Command("git", "remote", "set-url", "--push", "origin", "https://x-access-token@github.com/KikiKari/Onboarding.git").Run()
			logger("Git-Push-Route: direkt zu github.com (PAT via Credential-Helper)")
		}
	}

	if _, err := exec.LookPath("dockerd"); err == nil {
		if out, _ := exec.Command("docker", "info").CombinedOutput(); !strings.Contains(string(out), "Server:") {
			logger("Starte Docker-Daemon (Registry-Mirror: mirror.gcr.io) …")
			os.MkdirAll("/etc/docker", 0755)
			if _, err := os.Stat("/etc/docker/daemon.json"); os.IsNotExist(err) {
				os.WriteFile("/etc/docker/daemon.json", []byte(`{"registry-mirrors":["https://mirror.gcr.io"]}`), 0644)
			}
			go func() {
				cmd := exec.Command("dockerd")
				cmd.Stdout = os.Stdout
				cmd.Stderr = os.Stderr
				cmd.Run()
			}()
			for i := 0; i < 15; i++ {
				if _, err := exec.Command("docker", "info").CombinedOutput(); err == nil {
					break
				}
				time.Sleep(time.Second)
			}
			if out, _ := exec.Command("docker", "info").CombinedOutput(); strings.Contains(string(out), "Server:") {
				logger("Docker-Daemon laeuft")
			} else {
				logger("WARNUNG: Docker-Daemon nicht gestartet")
			}
		}
	}

	logger("Fertig. Versionen:")
	if out, err := exec.Command("node", "--version").CombinedOutput(); err == nil {
		logger("  node %s", strings.TrimSpace(string(out)))
	}
	if out, err := exec.Command("python3", "--version").CombinedOutput(); err == nil {
		logger("  %s", strings.TrimSpace(string(out)))
	}
	if _, err := exec.LookPath("ffmpeg"); err == nil {
		if out, err := exec.Command("ffmpeg", "-version").CombinedOutput(); err == nil {
			scanner := bufio.NewScanner(strings.NewReader(string(out)))
			if scanner.Scan() {
				logger("  %s", scanner.Text())
			}
		}
	}
	if _, err := exec.LookPath("convert"); err == nil {
		if out, err := exec.Command("convert", "-version").CombinedOutput(); err == nil {
			scanner := bufio.NewScanner(strings.NewReader(string(out)))
			if scanner.Scan() {
				logger("  %s", scanner.Text())
			}
		}
	}
	if _, err := exec.LookPath("gimp"); err == nil {
		if out, err := exec.Command("gimp", "--version").CombinedOutput(); err == nil {
			scanner := bufio.NewScanner(strings.NewReader(string(out)))
			if scanner.Scan() {
				logger("  %s", scanner.Text())
			}
		}
	}
	if _, err := exec.LookPath("blender"); err == nil {
		if out, err := exec.Command("blender", "--version").CombinedOutput(); err == nil {
			scanner := bufio.NewScanner(strings.NewReader(string(out)))
			if scanner.Scan() {
				logger("  %s", scanner.Text())
			}
		}
	}
	os.Exit(0)
}

func runCmd(name string, arg ...string) error {
	cmd := exec.Command(name, arg...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	return cmd.Run()
}

func runCmdSilent(name string, arg ...string) error {
	cmd := exec.Command(name, arg...)
	cmd.Stdout = io.Discard
	cmd.Stderr = io.Discard
	return cmd.Run()
}

func downloadFile(url, filepath string) error {
	out, err := os.Create(filepath)
	if err != nil {
		return err
	}
	defer out.Close()

	resp, err := http.Get(url)
	if err != nil {
		return err
	}
	defer resp.Body.Close()

	_, err = io.Copy(out, resp.Body)
	return err
}
