// abstraction-provenance: {"artifact_sha256": "1164fe306568b0d46d7031cd603b1f6432f254000b7e839803956c859c1485dc", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "go"}
// system_manager.py — portiert nach go
// Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
// auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
// Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

package main

import (
	"bufio"
	"fmt"
	"os"
	"strings"
)

// SystemCommand represents commands for different operating systems
type SystemCommand struct {
	Ubuntu      string
	Centos      string
	Description string
}

// SystemManager handles system management operations
type SystemManager struct {
	Os string
}

// Command definitions
var COMMANDS = map[string]SystemCommand{
	"install": {
		Ubuntu:      "apt-get install -y {package}",
		Centos:      "dnf install -y {package}",
		Description: "Install a package",
	},
	"remove": {
		Ubuntu:      "apt-get remove -y {package}",
		Centos:      "dnf remove -y {package}",
		Description: "Remove a package",
	},
	"update": {
		Ubuntu:      "apt-get update && apt-get upgrade -y",
		Centos:      "dnf update -y",
		Description: "Update all packages",
	},
	"search": {
		Ubuntu:      "apt-cache search {package}",
		Centos:      "dnf search {package}",
		Description: "Search for package",
	},
	"service_start": {
		Ubuntu:      "systemctl start {service}",
		Centos:      "systemctl start {service}",
		Description: "Start a service",
	},
	"service_stop": {
		Ubuntu:      "systemctl stop {service}",
		Centos:      "systemctl stop {service}",
		Description: "Stop a service",
	},
	"service_enable": {
		Ubuntu:      "systemctl enable {service}",
		Centos:      "systemctl enable {service}",
		Description: "Enable service at boot",
	},
	"service_status": {
		Ubuntu:      "systemctl status {service}",
		Centos:      "systemctl status {service}",
		Description: "Check service status",
	},
	"firewall_allow": {
		Ubuntu:      "ufw allow {port}/{proto}",
		Centos:      "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload",
		Description: "Open firewall port",
	},
	"firewall_status": {
		Ubuntu:      "ufw status",
		Centos:      "firewall-cmd --list-all",
		Description: "Check firewall status",
	},
	"add_user": {
		Ubuntu:      "adduser --disabled-password --gecos '' {username}",
		Centos:      "adduser {username}",
		Description: "Add system user",
	},
	"add_to_sudo": {
		Ubuntu:      "usermod -aG sudo {username}",
		Centos:      "usermod -aG wheel {username}",
		Description: "Add user to sudoers",
	},
}

// Package name mappings (same software, different package names)
var PACKAGE_MAP = map[string]map[string]string{
	"apache": {"ubuntu": "apache2", "centos": "httpd"},
	"mysql":  {"ubuntu": "mysql-server", "centos": "mysql-server"},
	"php":    {"ubuntu": "php", "centos": "php"},
	"nodejs": {"ubuntu": "nodejs", "centos": "nodejs"},
	"nginx":  {"ubuntu": "nginx", "centos": "nginx"},
}

// NewSystemManager creates a new SystemManager instance
func NewSystemManager(osType string) (*SystemManager, error) {
	osLower := strings.ToLower(osType)
	if osLower != "ubuntu" && osLower != "centos" {
		return nil, fmt.Errorf("unsupported OS: %s", osType)
	}
	return &SystemManager{Os: osLower}, nil
}

// GetCommand returns the command for an action
func (sm *SystemManager) GetCommand(action string, kwargs map[string]string) (string, error) {
	cmdTemplate, exists := COMMANDS[action]
	if !exists {
		return "", fmt.Errorf("unknown action: %s", action)
	}

	var cmd string
	if sm.Os == "ubuntu" {
		cmd = cmdTemplate.Ubuntu
	} else {
		cmd = cmdTemplate.Centos
	}

	// Format with arguments
	for key, value := range kwargs {
		cmd = strings.ReplaceAll(cmd, "{"+key+"}", value)
	}

	return cmd, nil
}

// GetPackageName returns correct package name for OS
func (sm *SystemManager) GetPackageName(software string) string {
	mapping, exists := PACKAGE_MAP[strings.ToLower(software)]
	if !exists {
		return software
	}
	
	if pkgName, exists := mapping[sm.Os]; exists {
		return pkgName
	}
	
	return software
}

// DetectOS auto-detects OS type
func (sm *SystemManager) DetectOS() string {
	file, err := os.Open("/etc/os-release")
	if err != nil {
		return ""
	}
	defer file.Close()

	scanner := bufio.NewScanner(file)
	content := ""
	for scanner.Scan() {
		content += strings.ToLower(scanner.Text()) + "\n"
	}

	if strings.Contains(content, "ubuntu") || strings.Contains(content, "debian") {
		return "ubuntu"
	} else if strings.Contains(content, "centos") || strings.Contains(content, "rhel") || strings.Contains(content, "fedora") {
		return "centos"
	}

	return ""
}

// GenerateScript generates a shell script for multiple actions
func (sm *SystemManager) GenerateScript(actions []map[string]interface{}) (string, error) {
	lines := []string{"#!/bin/bash", "set -e", ""}

	for _, action := range actions {
		cmdName := action["action"].(string)
		delete(action, "action")

		// Convert action parameters to string map
		kwargs := make(map[string]string)
		for k, v := range action {
			if str, ok := v.(string); ok {
				kwargs[k] = str
			}
		}

		lines = append(lines, "# "+COMMANDS[cmdName].Description)
		cmd, err := sm.GetCommand(cmdName, kwargs)
		if err != nil {
			return "", err
		}
		lines = append(lines, cmd)
		lines = append(lines, "")
	}

	return strings.Join(lines, "\n"), nil
}

func main() {
	if len(os.Args) < 2 {
		fmt.Println("Usage: system_manager [options]")
		os.Exit(1)
	}

	// Simple argument parsing
	args := parseArgs()

	if _, exists := args["--help"]; exists {
		fmt.Println("System management for Ubuntu/CentOS")
		fmt.Println("Options:")
		fmt.Println("  --os [ubuntu|centos]     Operating system")
		fmt.Println("  --action ACTION           Action to perform")
		fmt.Println("  --package PACKAGE         Package name")
		fmt.Println("  --service SERVICE         Service name")
		fmt.Println("  --port PORT               Port number")
		fmt.Println("  --proto PROTO             Protocol (tcp/udp)")
		fmt.Println("  --username USERNAME       Username")
		fmt.Println("  --generate                Generate script instead of execute")
		os.Exit(0)
	}

	osType := args["--os"]
	action := args["--action"]

	manager, err := NewSystemManager(osType)
	if err != nil {
		fmt.Printf("Error: %v\n", err)
		os.Exit(1)
	}

	// Build kwargs from args
	kwargs := make(map[string]string)
	if pkg, exists := args["--package"]; exists {
		kwargs["package"] = manager.GetPackageName(pkg)
	}
	if svc, exists := args["--service"]; exists {
		kwargs["service"] = svc
	}
	if port, exists := args["--port"]; exists {
		kwargs["port"] = port
		if proto, exists := args["--proto"]; exists {
			kwargs["proto"] = proto
		} else {
			kwargs["proto"] = "tcp"
		}
	}
	if username, exists := args["--username"]; exists {
		kwargs["username"] = username
	}

	cmd, err := manager.GetCommand(action, kwargs)
	if err != nil {
		fmt.Printf("Error: %v\n", err)
		os.Exit(1)
	}

	if _, exists := args["--generate"]; exists {
		fmt.Println(cmd)
	} else {
		fmt.Printf("Executing: %s\n", cmd)
		// exec.Command("sh", "-c", cmd).Run() // Uncomment to actually execute
	}
}

// parseArgs parses command line arguments
func parseArgs() map[string]string {
	args := make(map[string]string)
	for i := 1; i < len(os.Args); i++ {
		arg := os.Args[i]
		if strings.HasPrefix(arg, "--") {
			if i+1 < len(os.Args) && !strings.HasPrefix(os.Args[i+1], "--") {
				args[arg] = os.Args[i+1]
				i++
			} else {
				args[arg] = ""
			}
		}
	}
	return args
}
