#!/usr/bin/env bash
# abstraction-provenance: {"artifact_sha256": "0d34682f6e0747970bf95b1c0e107cc4e0b3f79e6ed8bfaad49f812b46007bad", "source_sha256": "195cda6929663d9049e84b5a94d9261e0632f316438d3dd21c0f4282262a559b", "target_language": "shell"}
# system_manager.py — portiert nach shell
# Quelle: python, OpenClaw@gateway1:skills/scripting-utils/scripts/system_manager.py
# auch in: OpenClaw@gateway2:skills/scripting-utils/scripts/system_manager.py
# Erzeugt: 2026-11-28 durch ABSTRACTIONS_MANAGER.py

set -euo pipefail

# System management abstraction for Ubuntu and CentOS 8.
# Provides command matrix for packages, services, networking.

# Associative arrays for commands (bash 4+)
declare -A UBUNTU_COMMANDS
declare -A CENTOS_COMMANDS
declare -A UBUNTU_PACKAGES
declare -A CENTOS_PACKAGES

# Initialize command mappings
UBUNTU_COMMANDS=(
    ["install"]="apt-get install -y {package}"
    ["remove"]="apt-get remove -y {package}"
    ["update"]="apt-get update && apt-get upgrade -y"
    ["search"]="apt-cache search {package}"
    ["service_start"]="systemctl start {service}"
    ["service_stop"]="systemctl stop {service}"
    ["service_enable"]="systemctl enable {service}"
    ["service_status"]="systemctl status {service}"
    ["firewall_allow"]="ufw allow {port}/{proto}"
    ["firewall_status"]="ufw status"
    ["add_user"]="adduser --disabled-password --gecos '' {username}"
    ["add_to_sudo"]="usermod -aG sudo {username}"
)

CENTOS_COMMANDS=(
    ["install"]="dnf install -y {package}"
    ["remove"]="dnf remove -y {package}"
    ["update"]="dnf update -y"
    ["search"]="dnf search {package}"
    ["service_start"]="systemctl start {service}"
    ["service_stop"]="systemctl stop {service}"
    ["service_enable"]="systemctl enable {service}"
    ["service_status"]="systemctl status {service}"
    ["firewall_allow"]="firewall-cmd --add-port={port}/{proto} --permanent && firewall-cmd --reload"
    ["firewall_status"]="firewall-cmd --list-all"
    ["add_user"]="adduser {username}"
    ["add_to_sudo"]="usermod -aG wheel {username}"
)

# Package mappings
UBUNTU_PACKAGES=(
    ["apache"]="apache2"
    ["mysql"]="mysql-server"
    ["php"]="php"
    ["nodejs"]="nodejs"
    ["nginx"]="nginx"
)

CENTOS_PACKAGES=(
    ["apache"]="httpd"
    ["mysql"]="mysql-server"
    ["php"]="php"
    ["nodejs"]="nodejs"
    ["nginx"]="nginx"
)

# Function to detect OS
detect_os() {
    if [[ -f /etc/os-release ]]; then
        local content
        content=$(cat /etc/os-release | tr '[:upper:]' '[:lower:]')
        if [[ $content == *"ubuntu"* ]] || [[ $content == *"debian"* ]]; then
            echo "ubuntu"
            return
        elif [[ $content == *"centos"* ]] || [[ $content == *"rhel"* ]] || [[ $content == *"fedora"* ]]; then
            echo "centos"
            return
        fi
    fi
    echo ""
}

# Get command for action
get_command() {
    local os_type="$1"
    local action="$2"
    shift 2
    local args=("$@")

    local cmd_template=""
    if [[ "$os_type" == "ubuntu" ]]; then
        if [[ -n "${UBUNTU_COMMANDS[$action]:-}" ]]; then
            cmd_template="${UBUNTU_COMMANDS[$action]}"
        fi
    elif [[ "$os_type" == "centos" ]]; then
        if [[ -n "${CENTOS_COMMANDS[$action]:-}" ]]; then
            cmd_template="${CENTOS_COMMANDS[$action]}"
        fi
    else
        echo "Error: Unsupported OS: $os_type" >&2
        exit 1
    fi

    if [[ -z "$cmd_template" ]]; then
        echo "Error: Unknown action: $action" >&2
        exit 1
    fi

    # Format command with arguments
    local formatted_cmd="$cmd_template"
    for ((i=0; i<${#args[@]}; i+=2)); do
        local key="${args[i]}"
        local value="${args[i+1]}"
        formatted_cmd="${formatted_cmd//\{$key\}/$value}"
    done

    echo "$formatted_cmd"
}

# Get package name for OS
get_package_name() {
    local os_type="$1"
    local software="$2"

    if [[ "$os_type" == "ubuntu" ]]; then
        if [[ -n "${UBUNTU_PACKAGES[$software]:-}" ]]; then
            echo "${UBUNTU_PACKAGES[$software]}"
        else
            echo "$software"
        fi
    elif [[ "$os_type" == "centos" ]]; then
        if [[ -n "${CENTOS_PACKAGES[$software]:-}" ]]; then
            echo "${CENTOS_PACKAGES[$software]}"
        else
            echo "$software"
        fi
    fi
}

# Generate script for multiple actions
generate_script() {
    local os_type="$1"
    shift
    local actions=("$@")

    echo "#!/bin/bash"
    echo "set -e"
    echo ""

    # Process each action
    local i=0
    while [[ $i -lt ${#actions[@]} ]]; do
        local action="${actions[i]}"
        local args=()
        ((i++))

        # Collect arguments for this action
        while [[ $i -lt ${#actions[@]} ]] && [[ "${actions[i]}" != "--action"* ]]; do
            args+=("${actions[i]}")
            ((i++))
        done

        # Output comment with action description
        case "$action" in
            "install") echo "# Install a package" ;;
            "remove") echo "# Remove a package" ;;
            "update") echo "# Update all packages" ;;
            "search") echo "# Search for package" ;;
            "service_start") echo "# Start a service" ;;
            "service_stop") echo "# Stop a service" ;;
            "service_enable") echo "# Enable service at boot" ;;
            "service_status") echo "# Check service status" ;;
            "firewall_allow") echo "# Open firewall port" ;;
            "firewall_status") echo "# Check firewall status" ;;
            "add_user") echo "# Add system user" ;;
            "add_to_sudo") echo "# Add user to sudoers" ;;
        esac

        # Get and output command
        local cmd
        cmd=$(get_command "$os_type" "$action" "${args[@]}")
        echo "$cmd"
        echo ""
    done
}

# Main function
main() {
    local os_type=""
    local action=""
    local package=""
    local service=""
    local port=""
    local proto="tcp"
    local username=""
    local generate=false

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --os)
                os_type="$2"
                shift 2
                ;;
            --action)
                action="$2"
                shift 2
                ;;
            --package)
                package="$2"
                shift 2
                ;;
            --service)
                service="$2"
                shift 2
                ;;
            --port)
                port="$2"
                shift 2
                ;;
            --proto)
                proto="$2"
                shift 2
                ;;
            --username)
                username="$2"
                shift 2
                ;;
            --generate)
                generate=true
                shift
                ;;
            *)
                echo "Unknown option: $1" >&2
                exit 1
                ;;
        esac
    done

    # Validate OS
    if [[ -z "$os_type" ]]; then
        echo "Error: --os is required" >&2
        exit 1
    fi

    if [[ "$os_type" != "ubuntu" ]] && [[ "$os_type" != "centos" ]]; then
        echo "Error: Unsupported OS: $os_type" >&2
        exit 1
    fi

    # Validate action
    if [[ -z "$action" ]]; then
        echo "Error: --action is required" >&2
        exit 1
    fi

    # Prepare arguments for command
    local args=()
    if [[ -n "$package" ]]; then
        local real_package
        real_package=$(get_package_name "$os_type" "$package")
        args+=("package" "$real_package")
    fi
    if [[ -n "$service" ]]; then
        args+=("service" "$service")
    fi
    if [[ -n "$port" ]]; then
        args+=("port" "$port" "proto" "$proto")
    fi
    if [[ -n "$username" ]]; then
        args+=("username" "$username")
    fi

    # Get command
    local cmd
    cmd=$(get_command "$os_type" "$action" "${args[@]}")

    # Execute or generate
    if [[ "$generate" == true ]]; then
        echo "$cmd"
    else
        echo "Executing: $cmd"
        # eval "$cmd"  # Uncomment to actually execute
    fi
}

# Call main with all arguments
main "$@"
