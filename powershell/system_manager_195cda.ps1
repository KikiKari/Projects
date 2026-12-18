#!/usr/bin/env pwsh
# abstraction-provenance: {"artifact_sha256": "6b6eedb9a858886dd6d650b34d6e468d33b85ab888cf408b9fd7b7d94ce8dc09", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "powershell"}
# system_manager.py — portiert nach powershell
# Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
# auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
# Erzeugt: 2026-12-18 durch ABSTRACTIONS_MANAGER.py

# System management abstraction for Ubuntu and CentOS 8.
# Provides command matrix for packages, services, networking.

using namespace System.Collections.Generic

class SystemCommand {
    [string]$Ubuntu
    [string]$CentOS
    [string]$Description

    SystemCommand([string]$ubuntu, [string]$centos, [string]$description) {
        $this.Ubuntu = $ubuntu
        $this.CentOS = $centos
        $this.Description = $description
    }
}

class SystemManager {
    # Ubuntu vs CentOS 8 command matrix.
    static [Dictionary[string, SystemCommand]]$COMMANDS = @{
        "install" = [SystemCommand]::new(
            "apt-get install -y {package}",
            "dnf install -y {package}",
            "Install a package"
        )
        "remove" = [SystemCommand]::new(
            "apt-get remove -y {package}",
            "dnf remove -y {package}",
            "Remove a package"
        )
        "update" = [SystemCommand]::new(
            "apt-get update && apt-get upgrade -y",
            "dnf update -y",
            "Update all packages"
        )
        "search" = [SystemCommand]::new(
            "apt-cache search {package}",
            "dnf search {package}",
            "Search for package"
        )
        "service_start" = [SystemCommand]::new(
            "systemctl start {service}",
            "systemctl start {service}",
            "Start a service"
        )
        "service_stop" = [SystemCommand]::new(
            "systemctl stop {service}",
            "systemctl stop {service}",
            "Stop a service"
        )
        "service_enable" = [SystemCommand]::new(
            "systemctl enable {service}",
            "systemctl enable {service}",
            "Enable service at boot"
        )
        "service_status" = [SystemCommand]::new(
            "systemctl status {service}",
            "systemctl status {service}",
            "Check service status"
        )
        "firewall_allow" = [SystemCommand]::new(
            "ufw allow {port}/{proto}",
            "firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload",
            "Open firewall port"
        )
        "firewall_status" = [SystemCommand]::new(
            "ufw status",
            "firewall-cmd --list-all",
            "Check firewall status"
        )
        "add_user" = [SystemCommand]::new(
            "adduser --disabled-password --gecos '' {username}",
            "adduser {username}",
            "Add system user"
        )
        "add_to_sudo" = [SystemCommand]::new(
            "usermod -aG sudo {username}",
            "usermod -aG wheel {username}",
            "Add user to sudoers"
        )
    }

    # Package name mappings (same software, different package names)
    static [Dictionary[string, Dictionary[string, string]]]$PACKAGE_MAP = @{
        "apache" = @{ "ubuntu" = "apache2"; "centos" = "httpd" }
        "mysql"  = @{ "ubuntu" = "mysql-server"; "centos" = "mysql-server" }
        "php"    = @{ "ubuntu" = "php"; "centos" = "php" }
        "nodejs" = @{ "ubuntu" = "nodejs"; "centos" = "nodejs" }
        "nginx"  = @{ "ubuntu" = "nginx"; "centos" = "nginx" }
    }

    [string]$OS

    SystemManager([string]$osType) {
        $this.OS = $osType.ToLower()
        if ($this.OS -notin @("ubuntu", "centos")) {
            throw "Unsupported OS: $osType"
        }
    }

    [string]GetCommand([string]$action, [hashtable]$kwargs = @{}) {
        # Get the command for an action.
        if (-not [SystemManager]::COMMANDS.ContainsKey($action)) {
            throw "Unknown action: $action"
        }

        $cmdTemplate = [SystemManager]::COMMANDS[$action]
        # Get OS-specific command
        if ($this.OS -eq "ubuntu") {
            $cmd = $cmdTemplate.Ubuntu
        } else {
            $cmd = $cmdTemplate.CentOS
        }

        # Format with arguments
        foreach ($key in $kwargs.Keys) {
            $cmd = $cmd -replace "\{$key\}", $kwargs[$key]
        }
        return $cmd
    }

    [string]GetPackageName([string]$software) {
        # Get correct package name for OS.
        $mapping = $null
        if ([SystemManager]::PACKAGE_MAP.ContainsKey($software.ToLower())) {
            $mapping = [SystemManager]::PACKAGE_MAP[$software.ToLower()]
        }
        if ($null -ne $mapping -and $mapping.ContainsKey($this.OS)) {
            return $mapping[$this.OS]
        }
        return $software
    }

    [string]DetectOS() {
        # Auto-detect OS type.
        $osReleasePath = "/etc/os-release"
        if (Test-Path $osReleasePath) {
            $content = Get-Content $osReleasePath -Raw | Out-String | ForEach-Object { $_.ToLower() }
            if ($content -match "ubuntu" -or $content -match "debian") {
                return "ubuntu"
            } elseif ($content -match "centos" -or $content -match "rhel" -or $content -match "fedora") {
                return "centos"
            }
        }
        return $null
    }

    [string]GenerateScript([array]$actions) {
        # Generate a shell script for multiple actions.
        $lines = @("#!/bin/bash", "set -e", "")

        foreach ($action in $actions) {
            $cmdName = $action["action"]
            $lines += "# $([SystemManager]::COMMANDS[$cmdName].Description)"
            $lines += $this.GetCommand($cmdName, $action)
            $lines += ""
        }

        return $lines -join "`n"
    }
}

function Main {
    param(
        [Parameter(Mandatory=$true)]
        [ValidateSet("ubuntu", "centos")]
        [string]$OS,

        [Parameter(Mandatory=$true)]
        [string]$Action,

        [string]$Package,

        [string]$Service,

        [string]$Port,

        [string]$Proto = "tcp",

        [string]$Username,

        [switch]$Generate
    )

    $manager = New-Object SystemManager($OS)

    # Build kwargs from args
    $kwargs = @{}
    if ($Package) {
        $kwargs["package"] = $manager.GetPackageName($Package)
    }
    if ($Service) {
        $kwargs["service"] = $Service
    }
    if ($Port) {
        $kwargs["port"] = $Port
        $kwargs["proto"] = $Proto
    }
    if ($Username) {
        $kwargs["username"] = $Username
    }

    $cmd = $manager.GetCommand($Action, $kwargs)

    if ($Generate) {
        Write-Output $cmd
    } else {
        Write-Output "Executing: $cmd"
        # Uncomment to actually execute:
        # Invoke-Expression $cmd
    }
}

# Parse arguments if script is executed directly
if ($MyInvocation.InvocationName -ne '.') {
    # Handle script arguments
    $argsDict = @{}
    for ($i = 0; $i -lt $args.Count; $i++) {
        $arg = $args[$i]
        if ($arg -match '^--(.+)$') {
            $key = $matches[1]
            $i++
            if ($i -lt $args.Count -and -not $args[$i].StartsWith('--')) {
                $value = $args[$i]
            } else {
                $value = $true
            }
            $argsDict[$key] = $value
        }
    }

    # Map arguments to parameters
    $params = @{
        OS = $argsDict["os"]
        Action = $argsDict["action"]
        Package = $argsDict["package"]
        Service = $argsDict["service"]
        Port = $argsDict["port"]
        Proto = $argsDict["proto"]
        Username = $argsDict["username"]
        Generate = $argsDict["generate"]
    }

    Main @params
}
