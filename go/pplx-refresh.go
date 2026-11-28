// abstraction-provenance: {"artifact_sha256": "92c96c309274b31e6576a9b3d0d72b34a6e67264925f2fc74318082612a50518", "source_sha256": "47740d82dac30833751ad7e0c569c7c084b01b1468243a6aebaf3f4a526f0a93", "target_language": "go"}
// pplx-refresh.sh — portiert nach go
// Quelle: shell, OpenClaw@main:scripts/pplx-tools/pplx-refresh.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
	"time"
)

func main() {
	here, err := os.Getwd()
	if err != nil {
		fmt.Fprintf(os.Stderr, "✗ failed to get current directory: %v\n", err)
		os.Exit(1)
	}

	cfg := os.Getenv("PERPLEXITY_CONFIG_DIR")
	if cfg == "" {
		cfg = filepath.Join(os.Getenv("HOME"), ".perplexity-mcp")
	}

	profile := os.Getenv("PERPLEXITY_PROFILE")
	if profile == "" {
		profile = "codespace"
	}

	cookieFile := ""
	if len(os.Args) > 1 {
		cookieFile = os.Args[1]
	} else {
		cookieFile = filepath.Join(os.Getenv("HOME"), "pplx-cookies.txt")
	}

	if _, err := os.Stat(cookieFile); os.IsNotExist(err) || isEmptyFile(cookieFile) {
		fmt.Fprintf(os.Stderr, "✗ Cookie file empty/missing: %s\n", cookieFile)
		fmt.Fprintln(os.Stderr, "  Export __Secure-next-auth.session-token from your local browser")
		fmt.Fprintln(os.Stderr, "  (DevTools → Application → Cookies → www.perplexity.ai) into that file.")
		os.Exit(1)
	}

	// 1. ensure the extension daemon has a usable browser (idempotent)
	setupScript := filepath.Join(here, "pplx-setup.sh")
	if err := runCommand("bash", setupScript); err != nil {
		fmt.Fprintf(os.Stderr, "✗ failed to run setup script: %v\n", err)
		os.Exit(1)
	}

	// 2. daemon pid + vault passphrase (never guessed — read from the live daemon)
	lock := filepath.Join(cfg, "daemon.lock")
	if _, err := os.Stat(lock); os.IsNotExist(err) {
		fmt.Fprintf(os.Stderr, "✗ no daemon.lock at %s — is the extension running?\n", lock)
		os.Exit(1)
	}

	pid, err := getDaemonPID(lock)
	if err != nil {
		fmt.Fprintf(os.Stderr, "✗ failed to get daemon PID: %v\n", err)
		os.Exit(1)
	}

	if !isProcessRunning(pid) {
		fmt.Fprintf(os.Stderr, "✗ daemon pid %d not running\n", pid)
		os.Exit(1)
	}

	pass, err := getVaultPassphrase(pid)
	if err != nil {
		fmt.Fprintf(os.Stderr, "✗ failed to get vault passphrase: %v\n", err)
		os.Exit(1)
	}

	if pass == "" {
		fmt.Fprintln(os.Stderr, "✗ no PERPLEXITY_VAULT_PASSPHRASE in daemon env")
		os.Exit(1)
	}

	// 3. locate the perplexity-user-mcp dist (populate npx cache if needed)
	dist, err := findDist()
	if err != nil || dist == "" {
		cmd := exec.Command("npx", "-y", "perplexity-user-mcp", "--version")
		cmd.Stdout = io.Discard
		cmd.Stderr = io.Discard
		_ = cmd.Run()
		
		dist, err = findDist()
		if err != nil || dist == "" {
			fmt.Fprintf(os.Stderr, "✗ failed to locate perplexity-user-mcp dist: %v\n", err)
			os.Exit(1)
		}
	}

	// 4. inject
	env := []string{
		fmt.Sprintf("PERPLEXITY_VAULT_PASSPHRASE=%s", pass),
		fmt.Sprintf("PERPLEXITY_CONFIG_DIR=%s", cfg),
		fmt.Sprintf("PERPLEXITY_PROFILE=%s", profile),
		fmt.Sprintf("PPLX_DIST=%s", dist),
	}
	injectScript := filepath.Join(here, "pplx-inject.mjs")
	if err := runCommandWithEnv(env, "node", injectScript, cookieFile); err != nil {
		fmt.Fprintf(os.Stderr, "✗ failed to inject cookies: %v\n", err)
		os.Exit(1)
	}

	// 5. trigger daemon reinit
	reinitFile := filepath.Join(cfg, "profiles", profile, ".reinit")
	if err := os.WriteFile(reinitFile, []byte(fmt.Sprintf("%d", time.Now().Unix())), 0644); err != nil {
		fmt.Fprintf(os.Stderr, "✗ failed to trigger reinit: %v\n", err)
		os.Exit(1)
	}
	fmt.Println("→ reinit triggered, waiting for daemon...")

	// 6. verify
	stat := filepath.Join(cfg, "profiles", profile, "daemon-status.json")
	for i := 1; i <= 20; i++ {
		time.Sleep(1500 * time.Millisecond)
		
		auth, tier, err := getStatus(stat)
		if err == nil && auth {
			fmt.Printf("✅ authenticated — tier: %s\n", tier)
			os.Exit(0)
		}
	}
	
	fmt.Printf("⚠️  not authenticated yet. Check: tail -20 %s\n", filepath.Join(cfg, "daemon.log"))
	os.Exit(1)
}

func isEmptyFile(path string) bool {
	file, err := os.Open(path)
	if err != nil {
		return true
	}
	defer file.Close()
	
	scanner := bufio.NewScanner(file)
	return !scanner.Scan()
}

func runCommand(name string, args ...string) error {
	cmd := exec.Command(name, args...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	return cmd.Run()
}

func runCommandWithEnv(env []string, name string, args ...string) error {
	cmd := exec.Command(name, args...)
	cmd.Env = append(os.Environ(), env...)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	return cmd.Run()
}

func getDaemonPID(lock string) (int, error) {
	data, err := os.ReadFile(lock)
	if err != nil {
		return 0, err
	}
	
	var lockData map[string]interface{}
	if err := json.Unmarshal(data, &lockData); err != nil {
		return 0, err
	}
	
	pidFloat, ok := lockData["pid"].(float64)
	if !ok {
		return 0, fmt.Errorf("invalid PID in lock file")
	}
	
	return int(pidFloat), nil
}

func isProcessRunning(pid int) bool {
	process, err := os.FindProcess(pid)
	if err != nil {
		return false
	}
	
	err = process.Signal(syscall.Signal(0))
	return err == nil
}

func getVaultPassphrase(pid int) (string, error) {
	environPath := filepath.Join("/proc", strconv.Itoa(pid), "environ")
	file, err := os.Open(environPath)
	if err != nil {
		return "", err
	}
	defer file.Close()
	
	scanner := bufio.NewScanner(file)
	scanner.Split(bufio.ScanLines)
	
	for scanner.Scan() {
		line := scanner.Text()
		if strings.HasPrefix(line, "PERPLEXITY_VAULT_PASSPHRASE=") {
			return strings.TrimPrefix(line, "PERPLEXITY_VAULT_PASSPHRASE="), nil
		}
	}
	
	return "", nil
}

func findDist() (string, error) {
	npxDir := filepath.Join(os.Getenv("HOME"), ".npm", "_npx")
	err := filepath.Walk(npxDir, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return nil // Continue walking despite errors
		}
		
		if info.IsDir() && strings.Contains(path, "perplexity-user-mcp") && strings.HasSuffix(path, "dist") {
			npxDir = path
			return io.EOF // Stop walking
		}
		
		return nil
	})
	
	if err == io.EOF {
		return npxDir, nil
	}
	
	return "", err
}

func getStatus(stat string) (bool, string, error) {
	data, err := os.ReadFile(stat)
	if err != nil {
		return false, "", err
	}
	
	var status map[string]interface{}
	if err := json.Unmarshal(data, &status); err != nil {
		return false, "", err
	}
	
	auth, _ := status["authenticated"].(bool)
	tier, _ := status["tier"].(string)
	
	return auth, tier, nil
}
