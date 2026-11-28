// abstraction-provenance: {"artifact_sha256": "dbe2205c73df9aa9a5a8331ea394a2d070a4192ba2ef3ceb0afab2dae5b8f700", "source_sha256": "94ca1324b379194574325edaa6a3862182f09ae2d497d1200288dad11f17bde2", "target_language": "go"}
// sync-local.sh — portiert nach go
// Quelle: shell, Onboarding@main:scripts/sync-local.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

// Go-Äquivalent zu sync-local.ps1 — inkrementeller Git-Sync für den Dev-Stack.
// Nutzung: go run sync-local.go [--branch <name>] [--interval <s>] [--once]

package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strconv"
	"strings"
	"time"
)

var (
	branch     = "claude/onboarding-persistent-sandbox-vjfmcx"
	interval   = 20
	composeFile = "docker-compose.dev.yml"
	once       = false
)

func main() {
	parseArgs()

	scriptDir := getScriptDir()
	if err := os.Chdir(filepath.Join(scriptDir, "..")); err != nil {
		log.Fatalf("Konnte nicht ins Projektverzeichnis wechseln: %v", err)
	}

	currentBranch := getCurrentBranch()
	if currentBranch != branch {
		logMessage(fmt.Sprintf("Wechsle von '%s' auf '%s' …", currentBranch, branch))
		fetchBranch(branch)
		switchToBranch(branch)
	}

	logMessage(fmt.Sprintf("Sync aktiv: origin/%s -> %s (Intervall %ds, Compose: %s)", branch, getCurrentDir(), interval, composeFile))

	for {
		if err := fetchBranchQuiet(branch); err != nil {
			logMessage(fmt.Sprintf("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in %ds", interval))
		} else {
			localRev := getLocalRevision()
			remoteRev := getRemoteRevision(branch)
			
			if localRev != remoteRev {
				if !isAncestor(localRev, remoteRev) {
					logMessage("ACHTUNG: Lokaler Stand von origin/" + branch + " abgewichen — kein automatischer Merge, bitte manuell auflösen.")
				} else {
					changedFiles := getChangedFiles(localRev, remoteRev)
					mergeFastForward(remoteRev)
					logMessage(fmt.Sprintf("Aktualisiert %s -> %s (%d Datei(en))", 
						shortenCommit(localRev), shortenCommit(remoteRev), len(strings.Split(changedFiles, "\n"))-1))

					needsNone := true
					if strings.Contains(changedFiles, composeFile+"\n") {
						logMessage("Compose-Datei geändert — erzeuge Dev-Stack neu …")
						compose("up", "-d")
						needsNone = false
					}
					
					scanner := bufio.NewScanner(strings.NewReader(changedFiles))
					for scanner.Scan() {
						file := scanner.Text()
						if matchesBackendPattern(file) {
							logMessage("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …")
							compose("up", "-d", "--build", "backend")
							needsNone = false
							break
						}
					}
					
					scanner = bufio.NewScanner(strings.NewReader(changedFiles))
					for scanner.Scan() {
						file := scanner.Text()
						if file == "package.json" || file == "package-lock.json" {
							logMessage("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …")
							compose("restart", "frontend")
							needsNone = false
							break
						}
					}
					
					if needsNone {
						logMessage("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.")
					}
				}
			}
		}
		
		if once {
			break
		}
		time.Sleep(time.Duration(interval) * time.Second)
	}
}

func parseArgs() {
	args := os.Args[1:]
	for i := 0; i < len(args); i++ {
		switch args[i] {
		case "--branch":
			if i+1 < len(args) {
				branch = args[i+1]
				i++
			}
		case "--interval":
			if i+1 < len(args) {
				val, err := strconv.Atoi(args[i+1])
				if err != nil {
					log.Fatalf("Ungültiger Intervallwert: %s", args[i+1])
				}
				interval = val
				i++
			}
		case "--once":
			once = true
		default:
			log.Fatalf("Unbekannte Option: %s", args[i])
		}
	}
}

func getScriptDir() string {
	_, filename, _, _ := runtime.Caller(0)
	return filepath.Dir(filename)
}

func getCurrentDir() string {
	dir, _ := os.Getwd()
	return dir
}

func logMessage(msg string) {
	fmt.Printf("[%s] %s\n", time.Now().Format("15:04:05"), msg)
}

func compose(args ...string) {
	fullArgs := append([]string{"compose", "-f", composeFile}, args...)
	cmd := exec.Command("docker", fullArgs...)
	if err := cmd.Run(); err != nil {
		logMessage(fmt.Sprintf("WARNUNG: docker compose %s fehlgeschlagen", strings.Join(args, " ")))
	}
}

func getCurrentBranch() string {
	cmd := exec.Command("git", "rev-parse", "--abbrev-ref", "HEAD")
	output, err := cmd.Output()
	if err != nil {
		log.Fatal("Konnte aktuellen Branch nicht ermitteln")
	}
	return strings.TrimSpace(string(output))
}

func fetchBranch(branch string) {
	cmd := exec.Command("git", "fetch", "origin", branch)
	if err := cmd.Run(); err != nil {
		logMessage("Fetch fehlgeschlagen")
	}
}

func fetchBranchQuiet(branch string) error {
	cmd := exec.Command("git", "fetch", "origin", branch, "--quiet")
	return cmd.Run()
}

func switchToBranch(branch string) {
	// Try to switch to existing branch first
	cmd := exec.Command("git", "switch", branch)
	if err := cmd.Run(); err != nil {
		// If that fails, create and track the remote branch
		cmd = exec.Command("git", "switch", "-c", branch, "--track", "origin/"+branch)
		if err := cmd.Run(); err != nil {
			logMessage("Konnte nicht zum Branch wechseln")
		}
	}
}

func getLocalRevision() string {
	cmd := exec.Command("git", "rev-parse", "HEAD")
	output, err := cmd.Output()
	if err != nil {
		log.Fatal("Konnte lokale Revision nicht ermitteln")
	}
	return strings.TrimSpace(string(output))
}

func getRemoteRevision(branch string) string {
	cmd := exec.Command("git", "rev-parse", "origin/"+branch)
	output, err := cmd.Output()
	if err != nil {
		log.Fatal("Konnte Remote-Revision nicht ermitteln")
	}
	return strings.TrimSpace(string(output))
}

func isAncestor(ancestor, descendant string) bool {
	cmd := exec.Command("git", "merge-base", "--is-ancestor", ancestor, descendant)
	return cmd.Run() == nil
}

func getChangedFiles(localRev, remoteRev string) string {
	cmd := exec.Command("git", "diff", "--name-only", localRev+".."+remoteRev)
	output, err := cmd.Output()
	if err != nil {
		return ""
	}
	return string(output)
}

func mergeFastForward(remoteRev string) {
	cmd := exec.Command("git", "merge", "--ff-only", remoteRev, "--quiet")
	if err := cmd.Run(); err != nil {
		logMessage("Merge fehlgeschlagen")
	}
}

func shortenCommit(commit string) string {
	if len(commit) > 7 {
		return commit[:7]
	}
	return commit
}

func matchesBackendPattern(file string) bool {
	return strings.HasPrefix(file, "backend/Dockerfile") || 
		   (strings.HasPrefix(file, "backend/") && strings.Contains(file, "requirements") && strings.HasSuffix(file, ".txt"))
}
