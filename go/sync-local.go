// abstraction-provenance: {"artifact_sha256": "4094465913ee07ed263d4ad4297e723548c5183882229ac911803da26349f04e", "source_sha256": "b97ad7dc26be724af240b4c0c98ec196e729e0702664b99c65e0e3c435a1b5af", "target_language": "go"}
// sync-local.ps1 — portiert nach go
// Quelle: powershell, Onboarding@main:scripts/sync-local.ps1
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py


// sync-local.go
//
// SYNOPSIS
//   Hält den lokalen Dev-Stack (docker-compose.dev.yml) inkrementell mit GitHub synchron.
//
// DESCRIPTION
//   Pollt origin/<Branch> und zieht neue Commits per Fast-Forward. Danach entscheidet
//   der Diff, was nötig ist:
//     - nur Quellcode geändert            -> nichts tun, Hot-Reload übernimmt
//     - package.json / package-lock.json  -> Frontend-Container neu starten
//                                            (Entrypoint installiert Dependencies nur
//                                            bei geändertem Lockfile-Hash nach)
//     - backend/Dockerfile, requirements* -> Backend-Image gezielt neu bauen
//     - docker-compose.dev.yml            -> Dev-Stack neu erzeugen
//   Es wird nie „blind" der ganze Branch neu gebaut.
//
// EXAMPLES
//   go run scripts/sync-local.go                // Dauerbetrieb, 20-s-Intervall
//   go run scripts/sync-local.go -once          // genau ein Sync-Durchlauf
//   go run scripts/sync-local.go -branch main   // anderen Branch verfolgen

package main

import (
	"bufio"
	"context"
	"flag"
	"fmt"
	"log"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

var (
	branch         = flag.String("branch", "claude/onboarding-persistent-sandbox-vjfmcx", "")
	intervalSecs   = flag.Int("interval", 20, "")
	composeFile    = flag.String("compose-file", "docker-compose.dev.yml", "")
	once           = flag.Bool("once", false, "")
	repoRoot       string
	ctx            = context.Background()
	logger         *log.Logger
)

func init() {
	logger = log.New(os.Stdout, "", 0)
}

func main() {
	flag.Parse()

	var err error
	if repoRoot, err = filepath.Abs("."); err != nil {
		log.Fatalf("Failed to determine repository root: %v", err)
	}

	if err := os.Chdir(repoRoot); err != nil {
		log.Fatalf("Failed to change directory to %s: %v", repoRoot, err)
	}

	Log(fmt.Sprintf("Sync aktiv: origin/%s -> %s (Intervall %ds, Compose: %s)", *branch, repoRoot, *intervalSecs, *composeFile))

	currentBranch, err := gitOutput("rev-parse", "--abbrev-ref", "HEAD")
	if err != nil {
		log.Fatal(err)
	}
	currentBranch = strings.TrimSpace(currentBranch)

	if currentBranch != *branch {
		Log(fmt.Sprintf("Wechsle von '%s' auf '%s' …", currentBranch, *branch))
		if _, err := gitRun("fetch", "origin", *branch); err != nil {
			log.Printf("WARNUNG: Fetch fehlgeschlagen: %v", err)
		}
		if _, err := gitRun("switch", *branch); err != nil {
			if _, err := gitRun("switch", "-c", *branch, "--track", fmt.Sprintf("origin/%s", *branch)); err != nil {
				log.Fatalf("Branch '%s' konnte nicht ausgecheckt werden.", *branch)
			}
		}
	}

	for {
		if _, err := gitRun("fetch", "origin", *branch, "--quiet"); err != nil {
			Log(fmt.Sprintf("Fetch fehlgeschlagen (Netzwerk?) — nächster Versuch in %ds", *intervalSecs))
		} else {
			local, err := gitOutput("rev-parse", "HEAD")
			if err != nil {
				log.Printf("Failed to get local HEAD: %v", err)
				goto sleepOrExit
			}
			local = strings.TrimSpace(local)

			remote, err := gitOutput("rev-parse", fmt.Sprintf("origin/%s", *branch))
			if err != nil {
				log.Printf("Failed to get remote HEAD: %v", err)
				goto sleepOrExit
			}
			remote = strings.TrimSpace(remote)

			if local != remote {
				isAncestor, _ := gitRun("merge-base", "--is-ancestor", local, remote)
				if isAncestor != nil {
					Log("ACHTUNG: Lokaler Stand ist von origin/" + *branch + " abgewichen (lokale Commits?). Kein automatischer Merge — bitte manuell auflösen.")
				} else {
					diffOut, err := gitOutput("diff", "--name-only", local+".."+remote)
					if err != nil {
						log.Printf("Failed to get diff: %v", err)
						goto sleepOrExit
					}

					changedFiles := strings.Split(strings.TrimSpace(diffOut), "\n")
					if len(changedFiles) == 1 && changedFiles[0] == "" {
						changedFiles = []string{}
					}

					if _, err := gitRun("merge", "--ff-only", remote, "--quiet"); err != nil {
						log.Printf("Merge failed: %v", err)
						goto sleepOrExit
					}

					shortLocal := local
					if len(shortLocal) > 7 {
						shortLocal = shortLocal[:7]
					}
					shortRemote := remote
					if len(shortRemote) > 7 {
						shortRemote = shortRemote[:7]
					}
					Log(fmt.Sprintf("Aktualisiert %s -> %s (%d Datei(en))", shortLocal, shortRemote, len(changedFiles)))

					frontendDeps := false
					backendImage := false
					composeChanged := false

					for _, file := range changedFiles {
						if file == "package.json" || file == "package-lock.json" {
							frontendDeps = true
						}
						if strings.HasPrefix(file, "backend/") && (strings.HasSuffix(file, "/Dockerfile") || strings.Contains(file, "requirements")) {
							backendImage = true
						}
						if file == *composeFile {
							composeChanged = true
						}
					}

					if composeChanged {
						Log("Compose-Datei geändert — erzeuge Dev-Stack neu …")
						invokeCompose([]string{"up", "-d"})
					}
					if backendImage {
						Log("Backend-Dependencies/Dockerfile geändert — baue nur das Backend neu …")
						invokeCompose([]string{"up", "-d", "--build", "backend"})
					}
					if frontendDeps {
						Log("Frontend-Dependencies geändert — starte Frontend neu (npm install läuft im Container) …")
						invokeCompose([]string{"restart", "frontend"})
					}
					if !(composeChanged || backendImage || frontendDeps) {
						Log("Nur Quellcode/Assets — Hot-Reload übernimmt, kein Build nötig.")
					}
				}
			}
		}

	sleepOrExit:
		if *once {
			break
		}
		time.Sleep(time.Duration(*intervalSecs) * time.Second)
	}
}

func Log(msg string) {
	timestamp := time.Now().Format("15:04:05")
	fmt.Printf("[%s] %s\n", timestamp, msg)
}

func invokeCompose(args []string) {
	fullArgs := append([]string{"compose", "-f", *composeFile}, args...)
	cmd := exec.CommandContext(ctx, "docker", fullArgs...)
	output, err := cmd.CombinedOutput()
	if err != nil {
		Log(fmt.Sprintf("WARNUNG: docker compose %s fehlgeschlagen (Exit %v): %s", strings.Join(args, " "), err, string(output)))
	}
}

func gitOutput(args ...string) (string, error) {
	cmd := exec.CommandContext(ctx, "git", args...)
	output, err := cmd.Output()
	return string(output), err
}

func gitRun(args ...string) ([]byte, error) {
	cmd := exec.CommandContext(ctx, "git", args...)
	return cmd.CombinedOutput()
}
