// abstraction-provenance: {"artifact_sha256": "dcf65a46bb111f0ac976a170e85bee9d04c01cbfeb1c41be03f38290bf597d1b", "source_sha256": "38390e5c16266050829f3193f79ca05d8ec898095dc834f407431d87ecfadeb8", "target_language": "go"}
// server-maintenance.sh — portiert nach go
// Quelle: shell, OpenClaw@gateway1:scripts/server-maintenance.sh
// auch in: OpenClaw@gateway2:scripts/server-maintenance.sh
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py


package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"os/exec"
	"regexp"
	"strconv"
	"strings"
	"time"
)

// ServerMaintenance represents the maintenance script
type ServerMaintenance struct {
	logFile string
	date    string
	host    string
}

// Colors for terminal output
const (
	red    = "\033[0;31m"
	green  = "\033[0;32m"
	yellow = "\033[1;33m"
	nc     = "\033[0m"
)

func main() {
	m := &ServerMaintenance{
		logFile: "/var/log/server-maintenance.log",
		date:    time.Now().Format("2006-01-02 15:04:05"),
		host:    getHostname(),
	}

	m.logToFile(fmt.Sprintf("[%s] === Server Maintenance Check ===", m.date))

	// 1. APT Update Check
	m.checkUpdates()

	// 2. RAM Check (8GB total)
	m.checkRAM()

	// 3. Disk Space Check
	m.checkDiskSpace()

	// 4. NTP Check
	m.checkNTP()

	// 5. OpenClaw Gateway Status
	m.checkOpenClawGateway()

	// 6. Load Average
	m.checkLoadAverage()

	m.logToFile(fmt.Sprintf("[%s] === Maintenance Complete ===", m.date))
	m.logToFile("")
}

func (m *ServerMaintenance) logToFile(message string) {
	fmt.Println(message)
	file, err := os.OpenFile(m.logFile, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0644)
	if err != nil {
		log.Fatal(err)
	}
	defer file.Close()
	
	if _, err := file.WriteString(message + "\n"); err != nil {
		log.Fatal(err)
	}
}

func getHostname() string {
	hostname, err := os.Hostname()
	if err != nil {
		return "unknown"
	}
	return hostname
}

func (m *ServerMaintenance) checkUpdates() {
	m.logToFile(fmt.Sprintf("[%s] Checking for updates...", m.date))
	
	cmd := exec.Command("apt", "update", "-qq")
	output, err := cmd.CombinedOutput()
	if err != nil {
		m.logToFile(fmt.Sprintf("Error checking updates: %s", err))
		return
	}
	
	lines := strings.Split(string(output), "\n")
	start := len(lines) - 5
	if start < 0 {
		start = 0
	}
	for i := start; i < len(lines); i++ {
		if strings.TrimSpace(lines[i]) != "" {
			m.logToFile(lines[i])
		}
	}
	
	listCmd := exec.Command("apt", "list", "--upgradable")
	listOutput, err := listCmd.Output()
	if err != nil {
		m.logToFile(fmt.Sprintf("Error listing upgradable packages: %s", err))
		return
	}
	
	scanner := bufio.NewScanner(strings.NewReader(string(listOutput)))
	lineCount := 0
	for scanner.Scan() {
		lineCount++
	}
	
	if lineCount > 1 {
		m.logToFile(fmt.Sprintf("[%s] ⚠️ %d packages can be upgraded", m.date, lineCount-1))
	}
}

func (m *ServerMaintenance) checkRAM() {
	m.logToFile(fmt.Sprintf("[%s] Checking RAM usage...", m.date))
	
	cmd := exec.Command("free", "-m")
	output, err := cmd.Output()
	if err != nil {
		m.logToFile(fmt.Sprintf("Error checking RAM: %s", err))
		return
	}
	
	scanner := bufio.NewScanner(strings.NewReader(string(output)))
	var ramUsed int
	for scanner.Scan() {
		line := scanner.Text()
		if strings.HasPrefix(line, "Mem:") {
			fields := strings.Fields(line)
			if len(fields) >= 3 {
				ramUsed, _ = strconv.Atoi(fields[2])
			}
			break
		}
	}
	
	ramTotal := 8192 // 8GB in MB
	ramPercent := (ramUsed * 100) / ramTotal
	m.logToFile(fmt.Sprintf("[%s] RAM: %dMB / %dMB (%d%%)", m.date, ramUsed, ramTotal, ramPercent))
	
	if ramPercent > 90 {
		m.logToFile(fmt.Sprintf("[%s] 🔴 WARNING: RAM usage > 90%%!", m.date))
	} else if ramPercent > 80 {
		m.logToFile(fmt.Sprintf("[%s] 🟡 WARNING: RAM usage > 80%%", m.date))
	}
}

func (m *ServerMaintenance) checkDiskSpace() {
	m.logToFile(fmt.Sprintf("[%s] Checking disk space...", m.date))
	
	cmd := exec.Command("df", "-h", "/")
	output, err := cmd.Output()
	if err != nil {
		m.logToFile(fmt.Sprintf("Error checking disk space: %s", err))
		return
	}
	
	lines := strings.Split(string(output), "\n")
	if len(lines) < 2 {
		m.logToFile("Error parsing disk space output")
		return
	}
	
	fields := strings.Fields(lines[1])
	if len(fields) >= 5 {
		m.logToFile(fmt.Sprintf("Disk: %s / %s (%s used)", fields[2], fields[1], fields[4]))
		
		percentStr := strings.TrimSuffix(fields[4], "%")
		percent, err := strconv.Atoi(percentStr)
		if err != nil {
			m.logToFile(fmt.Sprintf("Error parsing disk percentage: %s", err))
			return
		}
		
		if percent > 90 {
			m.logToFile(fmt.Sprintf("[%s] 🔴 WARNING: Disk > 90%%!", m.date))
		} else if percent > 80 {
			m.logToFile(fmt.Sprintf("[%s] 🟡 WARNING: Disk > 80%%", m.date))
		}
	}
}

func (m *ServerMaintenance) checkNTP() {
	m.logToFile(fmt.Sprintf("[%s] Checking NTP sync...", m.date))
	
	cmd := exec.Command("timedatectl", "status")
	output, err := cmd.Output()
	if err != nil {
		m.logToFile(fmt.Sprintf("Error checking NTP: %s", err))
		return
	}
	
	if strings.Contains(string(output), "NTP synchronized: yes") {
		m.logToFile(fmt.Sprintf("[%s] ✅ NTP synchronized", m.date))
	} else {
		m.logToFile(fmt.Sprintf("[%s] ⚠️ NTP not synchronized", m.date))
	}
}

func (m *ServerMaintenance) checkOpenClawGateway() {
	m.logToFile(fmt.Sprintf("[%s] Checking OpenClaw Gateway...", m.date))
	
	cmd := exec.Command("systemctl", "is-active", "--quiet", "openclaw-gateway")
	err := cmd.Run()
	
	if err == nil {
		m.logToFile(fmt.Sprintf("[%s] ✅ OpenClaw Gateway running", m.date))
	} else {
		m.logToFile(fmt.Sprintf("[%s] 🔴 OpenClaw Gateway NOT running!", m.date))
		restartCmd := exec.Command("systemctl", "restart", "openclaw-gateway")
		restartCmd.Run()
	}
}

func (m *ServerMaintenance) checkLoadAverage() {
	cmd := exec.Command("uptime")
	output, err := cmd.Output()
	if err != nil {
		m.logToFile(fmt.Sprintf("Error checking load average: %s", err))
		return
	}
	
	re := regexp.MustCompile(`load average:\s*([0-9.]+)`)
	matches := re.FindStringSubmatch(string(output))
	if len(matches) > 1 {
		load := matches[1]
		m.logToFile(fmt.Sprintf("[%s] Load Average: %s", m.date, load))
	} else {
		m.logToFile(fmt.Sprintf("[%s] Could not parse load average", m.date))
	}
}
