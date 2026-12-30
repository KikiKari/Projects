// abstraction-provenance: {"artifact_sha256": "a0cd87b2a75e9297f6fe0dacaacc49910bbfe546a3d3bd814ee7bc8d9064b8b1", "source_sha256": "47064dbc7b32c01d57d42222f8cc3ac7caf9c8d82b98029dc5fc6ecb0d32f2c9", "target_language": "go"}
// collect_ist_gateway_a.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/collect_ist_gateway_a.sh
// Erzeugt: 2026-12-30 durch ABSTRACTIONS_MANAGER.py

// collect_ist_gateway_a.go - Port of collect_ist_gateway_a.sh to Go
package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"time"
)

func main() {
	if err := run(); err != nil {
		fmt.Fprintf(os.Stderr, "Fehler: %v\n", err)
		os.Exit(1)
	}
}

func run() error {
	homeDir, err := os.UserHomeDir()
	if err != nil {
		return fmt.Errorf("Home-Verzeichnis ermitteln: %w", err)
	}

	baseDir := filepath.Join(homeDir, ".openclaw")
	outDir := filepath.Join(baseDir, "workspace", "vscode")

	now := time.Now()
	nowUTC := now.UTC().Format("2006-01-02T15:04:05Z")
	nowLocal := now.Format("2006-01-02 15:04:05 MST")
	ts := now.Format("20060102-150405")

	if err := os.MkdirAll(outDir, 0o755); err != nil {
		return fmt.Errorf("Ausgabeverzeichnis erstellen: %w", err)
	}

	istFile := filepath.Join(outDir, "IST-ZUSTAND_GATEWAY-A_NODE1.md")
	invFile := filepath.Join(outDir, "ARTEFAKT-INVENTAR_GATEWAY-A_NODE1.md")
	cfgFile := filepath.Join(outDir, "OPENCLAW-CONFIG-SNAPSHOT_GATEWAY-A_NODE1.md")
	envFile := filepath.Join(outDir, "ENV-STATUS_GATEWAY-A_NODE1.md")
	runFile := filepath.Join(outDir, fmt.Sprintf("RUN-%s.md", ts))

	openclawJSON := filepath.Join(baseDir, "openclaw.json")
	envDot := filepath.Join(baseDir, ".env")
	envSystemd := filepath.Join(baseDir, "gateway.systemd.env")
	vscodeDir := filepath.Join(baseDir, ".vscode")

	// Systeminformationen sammeln
	sysInfo, err := collectSystemInfo()
	if err != nil {
		return fmt.Errorf("Systeminformationen sammeln: %w", err)
	}

	// IST-Datei schreiben
	if err := writeISTFile(istFile, nowLocal, nowUTC, sysInfo, baseDir, vscodeDir, outDir, openclawJSON, envDot, envSystemd); err != nil {
		return fmt.Errorf("IST-Datei schreiben: %w", err)
	}

	// Inventar-Datei schreiben
	if err := writeInvFile(invFile, nowLocal, baseDir, vscodeDir); err != nil {
		return fmt.Errorf("Inventar-Datei schreiben: %w", err)
	}

	// Config-Snapshot schreiben
	if err := writeCfgFile(cfgFile, nowLocal, openclawJSON); err != nil {
		return fmt.Errorf("Config-Snapshot schreiben: %w", err)
	}

	// ENV-Status schreiben
	if err := writeEnvFile(envFile, nowLocal, envDot, envSystemd); err != nil {
		return fmt.Errorf("ENV-Status schreiben: %w", err)
	}

	// Laufprotokoll schreiben
	scriptPath, _ := os.Executable()
	if err := writeRunFile(runFile, nowLocal, nowUTC, scriptPath, istFile, invFile, cfgFile, envFile); err != nil {
		return fmt.Errorf("Laufprotokoll schreiben: %w", err)
	}

	fmt.Println("OK: IST-Zustand erfasst.")
	files, _ := os.ReadDir(outDir)
	for _, f := range files {
		fmt.Printf("- %s\n", f.Name())
	}
	return nil
}

type SystemInfo struct {
	HostnameFQDN   string
	HostnameShort  string
	Arch           string
	Kernel         string
	OSPretty       string
	IPv4All        string
	PublicIP       string
	TailscaleIP    string
	OpenClawVer    string
	NodeVer        string
}

func collectSystemInfo() (SystemInfo, error) {
	var info SystemInfo

	// Hostname FQDN
	if out, err := exec.Command("hostname", "-f").Output(); err == nil {
		info.HostnameFQDN = strings.TrimSpace(string(out))
	} else {
		if out, err := exec.Command("hostname").Output(); err == nil {
			info.HostnameFQDN = strings.TrimSpace(string(out))
		}
	}

	// Hostname short
	if out, err := exec.Command("hostname").Output(); err == nil {
		info.HostnameShort = strings.TrimSpace(string(out))
	}

	// Architektur
	info.Arch = runtime.GOARCH

	// Kernel
	if out, err := exec.Command("uname", "-r").Output(); err == nil {
		info.Kernel = strings.TrimSpace(string(out))
	}

	// OS Pretty Name
	if content, err := os.ReadFile("/etc/os-release"); err == nil {
		for _, line := range strings.Split(string(content), "\n") {
			if strings.HasPrefix(line, "PRETTY_NAME=") {
				val := strings.TrimPrefix(line, "PRETTY_NAME=")
				info.OSPretty = strings.Trim(val, "\"")
				break
			}
		}
	}

	// IPv4 lokal
	if out, err := exec.Command("hostname", "-I").Output(); err == nil {
		info.IPv4All = strings.TrimSpace(string(out))
	}

	// Public IP via curl
	ctx, cancel := context.WithTimeout(context.Background(), 4*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "curl", "-4", "-s", "--max-time", "4", "ifconfig.me")
	if out, err := cmd.Output(); err == nil {
		info.PublicIP = strings.TrimSpace(string(out))
	}
	if info.PublicIP == "" {
		info.PublicIP = "(nicht ermittelt)"
	}

	// Tailscale IP
	if out, err := exec.Command("tailscale", "ip", "-4").Output(); err == nil {
		lines := strings.Split(strings.TrimSpace(string(out)), "\n")
		if len(lines) > 0 {
			info.TailscaleIP = strings.TrimSpace(lines[0])
		}
	}
	if info.TailscaleIP == "" {
		info.TailscaleIP = "(nicht ermittelt)"
	}

	// OpenClaw Version
	if out, err := exec.Command("openclaw", "--version").Output(); err == nil {
		info.OpenClawVer = strings.TrimSpace(string(out))
	}
	if info.OpenClawVer == "" {
		info.OpenClawVer = "(nicht ermittelt)"
	}

	// Node.js Version
	if out, err := exec.Command("node", "-v").Output(); err == nil {
		info.NodeVer = strings.TrimSpace(string(out))
	}
	if info.NodeVer == "" {
		info.NodeVer = "(nicht ermittelt)"
	}

	return info, nil
}

func writeISTFile(path, nowLocal, nowUTC string, info SystemInfo, baseDir, vscodeDir, outDir, openclawJSON, envDot, envSystemd string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()

	w := bufio.NewWriter(f)
	defer w.Flush()

	fmt.Fprintf(w, "# IST-Zustand: Gateway A / Node 1\n\n")
	fmt.Fprintf(w, "Stand (lokal): %s  \n", nowLocal)
	fmt.Fprintf(w, "Stand (UTC): %s\n\n", nowUTC)

	fmt.Fprintf(w, "## 1) Identitaet & System\n\n")
	fmt.Fprintf(w, "- Gateway: **A**\n")
	fmt.Fprintf(w, "- Node: **1**\n")
	fmt.Fprintf(w, "- Hostname (short): `%s`\n", info.HostnameShort)
	fmt.Fprintf(w, "- Hostname (FQDN): `%s`\n", info.HostnameFQDN)
	fmt.Fprintf(w, "- Architektur: `%s`\n", info.Arch)
	fmt.Fprintf(w, "- Kernel: `%s`\n", info.Kernel)
	fmt.Fprintf(w, "- OS: `%s`\n", info.OSPretty)
	fmt.Fprintf(w, "- IPv4 (lokal): `%s`\n", info.IPv4All)
	fmt.Fprintf(w, "- Public IPv4: `%s`\n", info.PublicIP)
	fmt.Fprintf(w, "- Tailscale IPv4: `%s`\n", info.TailscaleIP)
	fmt.Fprintf(w, "- OpenClaw Version: `%s`\n", info.OpenClawVer)
	fmt.Fprintf(w, "- Node.js Version: `%s`\n\n", info.NodeVer)

	fmt.Fprintf(w, "## 2) Arbeitsverzeichnisse\n\n")
	fmt.Fprintf(w, "- Basis: `%s`\n", baseDir)
	fmt.Fprintf(w, "- Funktionell VSCode: `%s`\n", vscodeDir)
	fmt.Fprintf(w, "- Workspace Doku: `%s`\n\n", outDir)

	fmt.Fprintf(w, "## 3) Kernartefakte (Existenz)\n\n")
	checkFile := func(p string) string {
		if _, err := os.Stat(p); err == nil {
			return "vorhanden"
		}
		return "fehlt"
	}
	checkDir := func(p string) string {
		if info, err := os.Stat(p); err == nil && info.IsDir() {
			return "vorhanden"
		}
		return "fehlt"
	}

	fmt.Fprintf(w, "- `%s`: %s\n", openclawJSON, checkFile(openclawJSON))
	fmt.Fprintf(w, "- `%s`: %s\n", envDot, checkFile(envDot))
	fmt.Fprintf(w, "- `%s`: %s\n", envSystemd, checkFile(envSystemd))
	fmt.Fprintf(w, "- `%s/plugins/installs.json`: %s\n", baseDir, checkFile(filepath.Join(baseDir, "plugins", "installs.json")))
	fmt.Fprintf(w, "- `%s/plugin-skills`: %s\n", baseDir, checkDir(filepath.Join(baseDir, "plugin-skills")))

	return nil
}

func writeInvFile(path, nowLocal, baseDir, vscodeDir string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()

	w := bufio.NewWriter(f)
	defer w.Flush()

	fmt.Fprintf(w, "# Artefakt-Inventar: Gateway A / Node 1\n\n")
	fmt.Fprintf(w, "Stand: %s\n\n", nowLocal)

	// Top-Level
	fmt.Fprintf(w, "## Top-Level in ~/.openclaw\n\n")
	fmt.Fprintf(w, "```text\n")
	entries, _ := os.ReadDir(baseDir)
	for _, e := range entries {
		fmt.Fprintf(w, "%s\n", e.Name())
	}
	fmt.Fprintf(w, "```\n\n")

	// .vscode
	fmt.Fprintf(w, "## ~/.openclaw/.vscode\n\n")
	fmt.Fprintf(w, "```text\n")
	if info, err := os.Stat(vscodeDir); err == nil && info.IsDir() {
		entries, _ := os.ReadDir(vscodeDir)
		for _, e := range entries {
			info, _ := e.Info()
			fmt.Fprintf(w, "%s %s %s\n", info.Mode(), info.ModTime().Format("2006-01-02 15:04"), e.Name())
		}
	} else {
		fmt.Fprintf(w, "(nicht vorhanden)\n")
	}
	fmt.Fprintf(w, "```\n\n")

	// plugin-skills
	fmt.Fprintf(w, "## plugin-skills/\n\n")
	fmt.Fprintf(w, "```text\n")
	pluginSkillsDir := filepath.Join(baseDir, "plugin-skills")
	if info, err := os.Stat(pluginSkillsDir); err == nil && info.IsDir() {
		entries, _ := os.ReadDir(pluginSkillsDir)
		for _, e := range entries {
			fmt.Fprintf(w, "%s\n", e.Name())
		}
	} else {
		fmt.Fprintf(w, "(nicht vorhanden)\n")
	}
	fmt.Fprintf(w, "```\n\n")

	// openclaw.json Backups
	fmt.Fprintf(w, "## openclaw.json Backups\n\n")
	fmt.Fprintf(w, "```text\n")
	matches, _ := filepath.Glob(filepath.Join(baseDir, "openclaw.json.bak*"))
	if len(matches) > 0 {
		for _, m := range matches {
			fmt.Fprintf(w, "%s\n", filepath.Base(m))
		}
	} else {
		fmt.Fprintf(w, "(keine gefunden)\n")
	}
	fmt.Fprintf(w, "```\n")

	return nil
}

func writeCfgFile(path, nowLocal, openclawJSON string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()

	w := bufio.NewWriter(f)
	defer w.Flush()

	fmt.Fprintf(w, "# OpenClaw Config Snapshot: Gateway A / Node 1\n\n")
	fmt.Fprintf(w, "Stand: %s\n\n", nowLocal)

	// Schlüsselpositionen (grep)
	fmt.Fprintf(w, "## Schluesselpositionen (grep)\n\n")
	fmt.Fprintf(w, "```text\n")
	if content, err := os.ReadFile(openclawJSON); err == nil {
		lines := strings.Split(string(content), "\n")
		keywords := []string{"gateway", "session", "dmScope", "auth", "secrets", "tools", "plugins", "profile", "alsoAllow", "denyCommands"}
		for i, line := range lines {
			for _, kw := range keywords {
				if strings.Contains(line, kw) {
					fmt.Fprintf(w, "%d:%s\n", i+1, line)
					break
				}
			}
		}
	} else {
		fmt.Fprintf(w, "openclaw.json fehlt\n")
	}
	fmt.Fprintf(w, "```\n\n")

	// Ausschnitt gateway/session/auth (Zeilen 580-780)
	fmt.Fprintf(w, "## Ausschnitt gateway/session/auth\n\n")
	fmt.Fprintf(w, "```json\n")
	if content, err := os.ReadFile(openclawJSON); err == nil {
		lines := strings.Split(string(content), "\n")
		start := 579 // 0-basiert für Zeile 580
		end := 779   // 0-basiert für Zeile 780
		if start < len(lines) {
			if end >= len(lines) {
				end = len(lines) - 1
			}
			for i := start; i <= end; i++ {
				fmt.Fprintf(w, "%s\n", lines[i])
			}
		}
	} else {
		fmt.Fprintf(w, `{ "error": "openclaw.json fehlt" }`)
	}
	fmt.Fprintf(w, "```\n")

	return nil
}

func writeEnvFile(path, nowLocal, envDot, envSystemd string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()

	w := bufio.NewWriter(f)
	defer w.Flush()

	fmt.Fprintf(w, "# ENV-Status: Gateway A / Node 1\n\n")
	fmt.Fprintf(w, "Stand: %s\n\n", nowLocal)

	// Dateien
	fmt.Fprintf(w, "## Dateien\n\n")
	fmt.Fprintf(w, "```text\n")
	for _, p := range []string{envDot, envSystemd} {
		if info, err := os.Stat(p); err == nil {
			fmt.Fprintf(w, "%s %d %s %s\n", info.Mode(), info.Size(), info.ModTime().Format("2006-01-02 15:04"), p)
		} else {
			fmt.Fprintf(w, "%s: nicht gefunden\n", p)
		}
	}
	fmt.Fprintf(w, "```\n\n")

	// .env vollständig
	fmt.Fprintf(w, "## .env (vollstaendig)\n\n")
	fmt.Fprintf(w, "```dotenv\n")
	if content, err := os.ReadFile(envDot); err == nil {
		fmt.Fprintf(w, "%s", string(content))
		if !strings.HasSuffix(string(content), "\n") {
			fmt.Fprintf(w, "\n")
		}
	} else {
		fmt.Fprintf(w, "# .env fehlt\n")
	}
	fmt.Fprintf(w, "```\n\n")

	// gateway.systemd.env vollständig
	fmt.Fprintf(w, "## gateway.systemd.env (vollstaendig)\n\n")
	fmt.Fprintf(w, "```dotenv\n")
	if content, err := os.ReadFile(envSystemd); err == nil {
		fmt.Fprintf(w, "%s", string(content))
		if !strings.HasSuffix(string(content), "\n") {
			fmt.Fprintf(w, "\n")
		}
	} else {
		fmt.Fprintf(w, "# gateway.systemd.env fehlt\n")
	}
	fmt.Fprintf(w, "```\n")

	return nil
}

func writeRunFile(path, nowLocal, nowUTC, scriptPath, istFile, invFile, cfgFile, envFile string) error {
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()

	w := bufio.NewWriter(f)
	defer w.Flush()

	fmt.Fprintf(w, "# Laufprotokoll Gateway A / Node 1\n\n")
	fmt.Fprintf(w, "- Zeit (lokal): %s\n", nowLocal)
	fmt.Fprintf(w, "- Zeit (UTC): %s\n", nowUTC)
	fmt.Fprintf(w, "- Script: %s\n\n", scriptPath)

	fmt.Fprintf(w, "## Erzeugte Dateien\n\n")
	for _, p := range []string{istFile, invFile, cfgFile, envFile} {
		fmt.Fprintf(w, "- %s\n", filepath.Base(p))
	}

	return nil
}
